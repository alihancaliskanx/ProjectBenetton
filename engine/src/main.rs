mod config;
mod grid;
mod protocol;
mod server;
mod telemetry;

use config::{load_roster, FighterSpec};
use grid::{MatchPhase, World};
use protocol::{format_tick_message, Action, FighterHandle, WorkerEvent};
use server::{start_http_server, ControlCmd, MatchConfig};
use std::env;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc;
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::{Duration, Instant};
use telemetry::TelemetryDb;

static SIGNAL_STOP: AtomicBool = AtomicBool::new(false);

extern "C" {
    fn signal(sig: i32, handler: extern "C" fn(i32)) -> usize;
}

extern "C" fn handle_signal(_sig: i32) {
    SIGNAL_STOP.store(true, Ordering::SeqCst);
}

struct Options {
    roster_path: PathBuf,
    bind_addr: String,
    db_path: Option<PathBuf>,
    width: usize,
    height: usize,
    tick_ms: u64,
    elim_interval: u64,
    max_ticks: Option<u64>,
    auto_start: bool,
}

fn parse_args() -> Options {
    let mut opts = Options {
        roster_path: PathBuf::from("fighters.conf"),
        bind_addr: "127.0.0.1:7878".to_string(),
        db_path: Some(PathBuf::from("build/telemetry.db")),
        width: 96,
        height: 64,
        tick_ms: 80,
        elim_interval: 100,
        max_ticks: None,
        auto_start: false,
    };

    let args: Vec<String> = env::args().collect();
    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--roster" if i + 1 < args.len() => {
                opts.roster_path = PathBuf::from(&args[i + 1]);
                i += 2;
            }
            "--bind" if i + 1 < args.len() => {
                opts.bind_addr = args[i + 1].clone();
                i += 2;
            }
            "--db" if i + 1 < args.len() => {
                opts.db_path = Some(PathBuf::from(&args[i + 1]));
                i += 2;
            }
            "--no-db" => {
                opts.db_path = None;
                i += 1;
            }
            "--width" if i + 1 < args.len() => {
                if let Ok(v) = args[i + 1].parse() {
                    opts.width = v;
                }
                i += 2;
            }
            "--height" if i + 1 < args.len() => {
                if let Ok(v) = args[i + 1].parse() {
                    opts.height = v;
                }
                i += 2;
            }
            "--tick-ms" if i + 1 < args.len() => {
                if let Ok(v) = args[i + 1].parse() {
                    opts.tick_ms = v;
                }
                i += 2;
            }
            "--elim-interval" if i + 1 < args.len() => {
                if let Ok(v) = args[i + 1].parse() {
                    opts.elim_interval = v;
                }
                i += 2;
            }
            "--max-ticks" if i + 1 < args.len() => {
                if let Ok(v) = args[i + 1].parse() {
                    opts.max_ticks = Some(v);
                    opts.auto_start = true;
                }
                i += 2;
            }
            "--auto-start" => {
                opts.auto_start = true;
                i += 1;
            }
            _ => i += 1,
        }
    }
    opts
}

fn select_specs(catalog: &[FighterSpec], cfg: &MatchConfig) -> Vec<FighterSpec> {
    if cfg.selections.is_empty() {
        return catalog.to_vec();
    }
    let mut out = Vec::with_capacity(cfg.selections.len());
    for sel in &cfg.selections {
        if let Some(base) = catalog.iter().find(|s| s.code == sel.code) {
            let mut spec = base.clone();
            spec.behavior = sel.behavior;
            spec.ability = sel.ability;
            out.push(spec);
        }
    }
    if out.len() < 2 {
        catalog.to_vec()
    } else {
        out
    }
}

fn main() {
    unsafe {
        signal(2, handle_signal);
        signal(15, handle_signal);
    }

    let opts = parse_args();
    let catalog_specs = match load_roster(&opts.roster_path) {
        Ok(s) => s,
        Err(e) => {
            eprintln!("[engine] {}", e);
            std::process::exit(1);
        }
    };

    let mut world = World::new_lobby(opts.width, opts.height, opts.elim_interval);
    let mut active_specs: Vec<FighterSpec> = catalog_specs.clone();
    let (event_tx, event_rx) = mpsc::channel::<WorkerEvent>();
    let (cmd_tx, cmd_rx) = mpsc::channel::<ControlCmd>();
    let shutdown = Arc::new(AtomicBool::new(false));

    let spawn_all = |specs: &[FighterSpec],
                     event_tx: &mpsc::Sender<WorkerEvent>,
                     world: &mut World|
     -> Vec<FighterHandle> {
        let handles: Vec<FighterHandle> = specs
            .iter()
            .enumerate()
            .map(|(idx, spec)| FighterHandle::spawn(idx, spec, event_tx.clone()))
            .collect();
        for (idx, h) in handles.iter().enumerate() {
            world.fighters[idx].pid = h.pid;
            world.fighters[idx].alive = h.alive;
            world.fighters[idx].status = if h.alive { "WARMING" } else { "SPAWN_ERR" };
        }
        handles
    };

    let mut handles: Vec<FighterHandle> = Vec::new();
    let mut warmup_started = Instant::now();
    if opts.auto_start {
        world.configure_match(opts.width, opts.height, opts.elim_interval, &active_specs);
        handles = spawn_all(&active_specs, &event_tx, &mut world);
        warmup_started = Instant::now();
    }

    let mut paused = false;
    let mut tick_ms = opts.tick_ms.clamp(20, 500);
    let snapshot = Arc::new(Mutex::new(world.to_json(paused, tick_ms, &catalog_specs)));

    let server_handle = match start_http_server(
        opts.bind_addr.clone(),
        Arc::clone(&snapshot),
        cmd_tx,
        Arc::clone(&shutdown),
    ) {
        Ok(h) => h,
        Err(e) => {
            eprintln!("[engine] {}", e);
            for h in &mut handles {
                h.shutdown();
            }
            std::process::exit(1);
        }
    };

    let mut telemetry_db = opts.db_path.as_deref().and_then(TelemetryDb::open);
    if let Some(ref db) = telemetry_db {
        eprintln!("[engine] sqlite3 telemetry active (pid {})", db.pid);
    }

    eprintln!(
        "[engine] running on http://{} ({}x{}, {} roster languages, phase={})",
        opts.bind_addr,
        opts.width,
        opts.height,
        catalog_specs.len(),
        world.phase.as_str()
    );

    while !SIGNAL_STOP.load(Ordering::Relaxed) && !shutdown.load(Ordering::Relaxed) {
        while let Ok(cmd) = cmd_rx.try_recv() {
            match cmd {
                ControlCmd::Pause => paused = true,
                ControlCmd::Resume => paused = false,
                ControlCmd::Toggle => paused = !paused,
                ControlCmd::Lobby => {
                    for h in &mut handles {
                        h.shutdown();
                    }
                    handles.clear();
                    while event_rx.try_recv().is_ok() {}
                    world.enter_lobby();
                    paused = false;
                }
                ControlCmd::StartMatch(cfg) => {
                    for h in &mut handles {
                        h.shutdown();
                    }
                    handles.clear();
                    while event_rx.try_recv().is_ok() {}
                    if let Some(t) = cfg.tick_ms {
                        tick_ms = t.clamp(20, 500);
                    }
                    let w = cfg.width.unwrap_or(world.width);
                    let h = cfg.height.unwrap_or(world.height);
                    let elim = cfg.elim_interval.unwrap_or(world.elim_interval);
                    active_specs = select_specs(&catalog_specs, &cfg);
                    world.configure_match(w, h, elim, &active_specs);
                    handles = spawn_all(&active_specs, &event_tx, &mut world);
                    warmup_started = Instant::now();
                    paused = false;
                }
                ControlCmd::Reset => {
                    for h in &mut handles {
                        h.shutdown();
                    }
                    handles.clear();
                    while event_rx.try_recv().is_ok() {}
                    if active_specs.is_empty() {
                        active_specs = catalog_specs.clone();
                    }
                    world.reset_positions();
                    handles = spawn_all(&active_specs, &event_tx, &mut world);
                    warmup_started = Instant::now();
                    paused = false;
                }
                ControlCmd::Faster => tick_ms = tick_ms.saturating_sub(15).max(20),
                ControlCmd::Slower => tick_ms = (tick_ms + 15).min(500),
                ControlCmd::Shutdown => shutdown.store(true, Ordering::SeqCst),
            }
        }

        if shutdown.load(Ordering::Relaxed) || SIGNAL_STOP.load(Ordering::Relaxed) {
            break;
        }

        if world.phase == MatchPhase::Lobby || paused || world.phase == MatchPhase::Finished {
            if let Ok(mut guard) = snapshot.lock() {
                *guard = world.to_json(paused, tick_ms, &catalog_specs);
            }
            thread::sleep(Duration::from_millis(25));
            continue;
        }

        if world.phase == MatchPhase::Warmup {
            for idx in 0..handles.len() {
                if !handles[idx].alive || world.fighters[idx].eliminated || world.fighters[idx].ready {
                    continue;
                }
                if !handles[idx].in_flight {
                    let nb = world.all_neighbor_codes(idx);
                    let seed = world.next_seed();
                    let f = &world.fighters[idx];
                    let msg = format_tick_message(
                        f.spec.wire,
                        0,
                        f.x,
                        f.y,
                        world.width,
                        world.height,
                        nb,
                        seed,
                        f.energy,
                    );
                    if !handles[idx].send_tick(msg) {
                        world.fighters[idx].alive = false;
                        world.fighters[idx].status = "DEAD";
                    }
                }
            }

            let warmup_deadline = Instant::now() + Duration::from_millis(40);
            while let Ok(ev) = event_rx.recv_timeout(warmup_deadline.saturating_duration_since(Instant::now())) {
                match ev {
                    WorkerEvent::Move { idx, latency_us, .. } => {
                        if idx < handles.len() {
                            handles[idx].in_flight = false;
                            world.fighters[idx].ready = true;
                            world.fighters[idx].latency_us = latency_us;
                            world.fighters[idx].status = "READY";
                        }
                    }
                    WorkerEvent::Exited { idx, reason } => {
                        if idx < handles.len() {
                            handles[idx].in_flight = false;
                            handles[idx].alive = false;
                            world.fighters[idx].alive = false;
                            world.fighters[idx].status = reason;
                        }
                    }
                }
                if Instant::now() >= warmup_deadline {
                    break;
                }
            }

            let elapsed_ms = warmup_started.elapsed().as_millis() as u64;
            world.warmup_left_ms = 3000u64.saturating_sub(elapsed_ms);
            let (ready, total) = world.ready_counts();
            if (total > 0 && ready >= total) || world.warmup_left_ms == 0 {
                world.phase = MatchPhase::Running;
                world.warmup_left_ms = 0;
                for f in &mut world.fighters {
                    if f.alive && !f.eliminated {
                        f.status = "ALIVE";
                    }
                }
                world.last_event = format!("Match started ({} languages ready)", total);
            }

            if let Ok(mut guard) = snapshot.lock() {
                *guard = world.to_json(paused, tick_ms, &catalog_specs);
            }
            continue;
        }

        let tick_start = Instant::now();
        let tick_budget = Duration::from_millis(tick_ms);
        world.tick += 1;
        world.begin_tick_timers();

        let mut expected = 0usize;
        for idx in 0..handles.len() {
            if !handles[idx].alive || world.fighters[idx].eliminated {
                continue;
            }
            if world.fighters[idx].frozen_ticks > 0 {
                continue;
            }
            if !handles[idx].in_flight {
                let nb = world.all_neighbor_codes(idx);
                let seed = world.next_seed();
                let f = &world.fighters[idx];
                let msg = format_tick_message(
                    f.spec.wire,
                    world.tick,
                    f.x,
                    f.y,
                    world.width,
                    world.height,
                    nb,
                    seed,
                    f.energy,
                );
                if handles[idx].send_tick(msg) {
                    expected += 1;
                } else {
                    world.fighters[idx].alive = false;
                    world.fighters[idx].status = "DEAD";
                }
            } else {
                expected += 1;
            }
        }

        let collect_deadline = tick_start + tick_budget;
        let mut pending_actions: Vec<(usize, Action)> = Vec::with_capacity(handles.len());

        while expected > 0 {
            let now = Instant::now();
            if now >= collect_deadline {
                break;
            }
            match event_rx.recv_timeout(collect_deadline - now) {
                Ok(WorkerEvent::Move {
                    idx,
                    action,
                    latency_us,
                }) => {
                    handles[idx].in_flight = false;
                    world.fighters[idx].latency_us = latency_us;
                    if world.fighters[idx].frozen_ticks == 0 {
                        world.fighters[idx].status = "ALIVE";
                    }
                    pending_actions.push((idx, action));
                    expected = expected.saturating_sub(1);
                }
                Ok(WorkerEvent::Exited { idx, reason }) => {
                    handles[idx].in_flight = false;
                    handles[idx].alive = false;
                    world.fighters[idx].alive = false;
                    world.fighters[idx].status = reason;
                    expected = expected.saturating_sub(1);
                }
                Err(_) => break,
            }
        }

        // Apply actions in a tick-rotated order to avoid permanent tie-break bias.
        let count = handles.len().max(1);
        let offset = (world.tick as usize) % count;
        pending_actions.sort_by_key(|(idx, _)| (*idx + count - offset) % count);
        for (idx, action) in pending_actions {
            world.apply_action(idx, action);
        }

        world.recount_cells();

        // Eliminate any fighter wiped down to 0 cells after the opening grace period.
        if world.tick >= 25 && world.active_count() > 1 {
            let zeroed: Vec<usize> = world
                .fighters
                .iter()
                .enumerate()
                .filter(|(_, f)| !f.eliminated && f.alive && f.cells == 0)
                .map(|(i, _)| i)
                .collect();
            for idx in zeroed {
                if world.active_count() <= 1 {
                    break;
                }
                handles[idx].shutdown();
                world.mark_eliminated(idx, "WIPED_OUT");
                eprintln!("[engine] {}", world.last_event);
            }
        }

        // Timed elimination: remove the active fighter currently in last place.
        if world.elim_interval > 0 && world.tick >= world.next_elim_tick {
            if world.active_count() > 1 {
                if let Some(loser) = world.pick_last_place() {
                    handles[loser].shutdown();
                    world.mark_eliminated(loser, "ELIMINATED");
                    eprintln!("[engine] {}", world.last_event);
                }
            }
            world.next_elim_tick = world.tick + world.elim_interval;
        }

        if let Some(w) = world.check_winner() {
            eprintln!("[engine] {}", world.last_event);
            let _ = w;
        }

        if world.tick % 20 == 0 || world.winner_idx.is_some() {
            if let Some(ref mut db) = telemetry_db {
                db.record(&world);
            }
        }
        if let Ok(mut guard) = snapshot.lock() {
            *guard = world.to_json(paused, tick_ms, &catalog_specs);
        }

        if world.winner_idx.is_some() && opts.max_ticks.is_some() {
            break;
        }

        if let Some(max_t) = opts.max_ticks {
            if world.tick >= max_t {
                break;
            }
        }

        while Instant::now() < collect_deadline {
            if SIGNAL_STOP.load(Ordering::Relaxed) || shutdown.load(Ordering::Relaxed) {
                break;
            }
            let remaining = collect_deadline.saturating_duration_since(Instant::now());
            thread::sleep(remaining.min(Duration::from_millis(15)));
        }
    }

    shutdown.store(true, Ordering::SeqCst);
    for h in &mut handles {
        h.shutdown();
    }
    let _ = server_handle.join();
    eprintln!("[engine] shutdown complete at tick {}", world.tick);
}
