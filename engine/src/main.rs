mod config;
mod grid;
mod protocol;
mod server;
mod telemetry;

use config::load_roster;
use grid::World;
use protocol::{Action, FighterHandle, WorkerEvent};
use server::{start_http_server, ControlCmd};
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
                }
                i += 2;
            }
            _ => i += 1,
        }
    }
    opts
}

fn main() {
    unsafe {
        signal(2, handle_signal);
        signal(15, handle_signal);
    }

    let opts = parse_args();
    let specs = match load_roster(&opts.roster_path) {
        Ok(s) => s,
        Err(e) => {
            eprintln!("[engine] {}", e);
            std::process::exit(1);
        }
    };

    let mut world = World::new(opts.width, opts.height, opts.elim_interval, &specs);
    let (event_tx, event_rx) = mpsc::channel::<WorkerEvent>();
    let (cmd_tx, cmd_rx) = mpsc::channel::<ControlCmd>();
    let shutdown = Arc::new(AtomicBool::new(false));

    let spawn_all = |specs: &[config::FighterSpec],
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
            world.fighters[idx].status = if h.alive { "ALIVE" } else { "SPAWN_ERR" };
        }
        handles
    };

    let mut handles = spawn_all(&specs, &event_tx, &mut world);

    let mut paused = false;
    let mut tick_ms = opts.tick_ms.clamp(20, 500);
    let snapshot = Arc::new(Mutex::new(world.to_json(paused, tick_ms)));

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
        "[engine] running on http://{} ({}x{}, {} fighters)",
        opts.bind_addr,
        opts.width,
        opts.height,
        specs.len()
    );

    while !SIGNAL_STOP.load(Ordering::Relaxed) && !shutdown.load(Ordering::Relaxed) {
        while let Ok(cmd) = cmd_rx.try_recv() {
            match cmd {
                ControlCmd::Pause => paused = true,
                ControlCmd::Resume => paused = false,
                ControlCmd::Toggle => paused = !paused,
                ControlCmd::Reset => {
                    for h in &mut handles {
                        h.shutdown();
                    }
                    while event_rx.try_recv().is_ok() {}
                    world.reset_positions();
                    handles = spawn_all(&specs, &event_tx, &mut world);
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

        if paused || world.winner_idx.is_some() {
            if let Ok(mut guard) = snapshot.lock() {
                *guard = world.to_json(paused, tick_ms);
            }
            thread::sleep(Duration::from_millis(25));
            continue;
        }

        let tick_start = Instant::now();
        let tick_budget = Duration::from_millis(tick_ms);
        world.tick += 1;

        let mut expected = 0usize;
        for idx in 0..handles.len() {
            if !handles[idx].alive || world.fighters[idx].eliminated {
                continue;
            }
            if !handles[idx].in_flight {
                let nb = world.all_neighbor_codes(idx);
                let seed = world.next_seed();
                let f = &world.fighters[idx];
                let msg = format!(
                    "T {} {} {} {} {} {} {} {} {} {} {} {} {} {} {}\n",
                    world.tick,
                    f.x,
                    f.y,
                    world.width,
                    world.height,
                    nb[0],
                    nb[1],
                    nb[2],
                    nb[3],
                    seed,
                    f.energy,
                    nb[4],
                    nb[5],
                    nb[6],
                    nb[7]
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
                    world.fighters[idx].status = "ALIVE";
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
            *guard = world.to_json(paused, tick_ms);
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
