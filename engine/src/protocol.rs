use crate::config::{FighterSpec, WireMode};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::{self, Sender};
use std::thread::{self, JoinHandle};
use std::time::Instant;

extern "C" {
    fn kill(pid: i32, sig: i32) -> i32;
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Direction {
    N,
    E,
    S,
    W,
    NE,
    NW,
    SE,
    SW,
    Stay,
}

impl Direction {
    pub fn from_index(idx: usize) -> Self {
        match idx % 8 {
            0 => Direction::N,
            1 => Direction::E,
            2 => Direction::S,
            3 => Direction::W,
            4 => Direction::NE,
            5 => Direction::SE,
            6 => Direction::SW,
            _ => Direction::NW,
        }
    }

    pub fn parse(line: &str) -> Self {
        let token = line.split_whitespace().next().unwrap_or("");
        match token.to_ascii_uppercase().as_str() {
            "N" => Direction::N,
            "E" => Direction::E,
            "S" => Direction::S,
            "W" => Direction::W,
            "NE" => Direction::NE,
            "NW" => Direction::NW,
            "SE" => Direction::SE,
            "SW" => Direction::SW,
            _ => Direction::Stay,
        }
    }

    pub fn delta(self) -> (isize, isize) {
        match self {
            Direction::N => (0, -1),
            Direction::E => (1, 0),
            Direction::S => (0, 1),
            Direction::W => (-1, 0),
            Direction::NE => (1, -1),
            Direction::NW => (-1, -1),
            Direction::SE => (1, 1),
            Direction::SW => (-1, 1),
            Direction::Stay => (0, 0),
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub enum Action {
    Move(Direction),
    Dash(Direction),
    Burst,
    Jump(isize, isize),
    Warp(usize, usize),
    Special,
}

impl Action {
    pub fn parse_for_wire(wire: WireMode, line: &str) -> Self {
        match wire {
            WireMode::Bc | WireMode::Dc => Self::parse_numeric(line),
            WireMode::Std | WireMode::M4 | WireMode::Sql => Self::parse(line),
        }
    }

    fn parse_numeric(line: &str) -> Self {
        let tok = line.split_whitespace().next().unwrap_or("9");
        match tok.parse::<i32>() {
            Ok(n) if (0..=7).contains(&n) => Action::Move(Direction::from_index(n as usize)),
            Ok(8) => Action::Burst,
            Ok(n) if (10..=17).contains(&n) => Action::Dash(Direction::from_index((n - 10) as usize)),
            Ok(18) => Action::Special,
            _ => Action::Move(Direction::Stay),
        }
    }

    pub fn parse(line: &str) -> Self {
        let mut parts = line.split_whitespace();
        let first = parts.next().unwrap_or("").to_ascii_uppercase();
        match first.as_str() {
            "BURST" => Action::Burst,
            "SPECIAL" => Action::Special,
            "DASH" => {
                let dir_tok = parts.next().unwrap_or("");
                Action::Dash(Direction::parse(dir_tok))
            }
            "JUMP" => {
                let dx = parts.next().and_then(|s| s.parse::<isize>().ok()).unwrap_or(0).clamp(-3, 3);
                let dy = parts.next().and_then(|s| s.parse::<isize>().ok()).unwrap_or(0).clamp(-3, 3);
                Action::Jump(dx, dy)
            }
            "WARP" => {
                let wx = parts.next().and_then(|s| s.parse::<usize>().ok()).unwrap_or(0);
                let wy = parts.next().and_then(|s| s.parse::<usize>().ok()).unwrap_or(0);
                Action::Warp(wx, wy)
            }
            _ => Action::Move(Direction::parse(&first)),
        }
    }
}

pub fn format_tick_message(
    wire: WireMode,
    tick: u64,
    x: usize,
    y: usize,
    width: usize,
    height: usize,
    nb: [u8; 8],
    seed: u32,
    energy: u8,
) -> String {
    match wire {
        WireMode::Std => format!(
            "T {} {} {} {} {} {} {} {} {} {} {} {} {} {} {}\n",
            tick, x, y, width, height, nb[0], nb[1], nb[2], nb[3], seed, energy, nb[4], nb[5], nb[6], nb[7]
        ),
        WireMode::Bc => format!(
            "f({},{},{},{},{},{},{},{},{},{},{},{},{},{},{})\n",
            tick, x, y, width, height, nb[0], nb[1], nb[2], nb[3], seed, energy, nb[4], nb[5], nb[6], nb[7]
        ),
        WireMode::Dc => format!(
            "{} {} {} {} {} {} {} lfx\n",
            tick, nb[0], nb[1], nb[2], nb[3], seed, energy
        ),
        WireMode::M4 => format!(
            "T({},{},{},{},{},{},{},{},{},{},{},{},{},{},{})\n",
            tick, x, y, width, height, nb[0], nb[1], nb[2], nb[3], seed, energy, nb[4], nb[5], nb[6], nb[7]
        ),
        WireMode::Sql => format!(
            "UPDATE inp SET tick={},x={},y={},w={},h={},n={},e={},s={},wd={},seed={},energy={},ne={},se={},sw={},nw={} WHERE id=1; SELECT move FROM next_move;\n",
            tick, x, y, width, height, nb[0], nb[1], nb[2], nb[3], seed, energy, nb[4], nb[5], nb[6], nb[7]
        ),
    }
}

pub enum WorkerEvent {
    Move {
        idx: usize,
        action: Action,
        latency_us: u64,
    },
    Exited {
        idx: usize,
        reason: &'static str,
    },
}

pub struct FighterHandle {
    pub pid: u32,
    pub alive: bool,
    pub in_flight: bool,
    req_tx: Option<Sender<String>>,
    join: Option<JoinHandle<()>>,
}

impl FighterHandle {
    pub fn spawn(
        idx: usize,
        spec: &FighterSpec,
        event_tx: Sender<WorkerEvent>,
    ) -> Self {
        let mut cmd = Command::new(&spec.command[0]);
        if spec.command.len() > 1 {
            cmd.args(&spec.command[1..]);
        }
        cmd.stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .process_group(0);

        let mut child = match cmd.spawn() {
            Ok(c) => c,
            Err(e) => {
                eprintln!("[engine] failed to spawn {}: {}", spec.name, e);
                return Self {
                    pid: 0,
                    alive: false,
                    in_flight: false,
                    req_tx: None,
                    join: None,
                };
            }
        };

        let pid = child.id();
        let (req_tx, req_rx) = mpsc::channel::<String>();
        let name = spec.name.clone();
        let wire = spec.wire;

        let join = thread::spawn(move || {
            run_worker_loop(idx, &name, wire, &mut child, req_rx, event_tx);
            let _ = child.kill();
            let _ = child.wait();
        });

        Self {
            pid,
            alive: true,
            in_flight: false,
            req_tx: Some(req_tx),
            join: Some(join),
        }
    }

    pub fn send_tick(&mut self, line: String) -> bool {
        if !self.alive || self.in_flight {
            return false;
        }
        if let Some(tx) = &self.req_tx {
            if tx.send(line).is_ok() {
                self.in_flight = true;
                return true;
            }
        }
        self.alive = false;
        false
    }

    pub fn shutdown(&mut self) {
        self.req_tx.take();
        if self.pid > 0 {
            // Kill the entire fighter process group so any grandchild inheriting stdout closes immediately.
            unsafe {
                kill(-(self.pid as i32), 9);
                kill(self.pid as i32, 9);
            }
        }
        if let Some(handle) = self.join.take() {
            let _ = handle.join();
        }
        self.pid = 0;
        self.alive = false;
        self.in_flight = false;
    }
}

impl Drop for FighterHandle {
    fn drop(&mut self) {
        self.shutdown();
    }
}

fn run_worker_loop(
    idx: usize,
    name: &str,
    wire: WireMode,
    child: &mut Child,
    req_rx: mpsc::Receiver<String>,
    event_tx: Sender<WorkerEvent>,
) {
    let mut stdin = match child.stdin.take() {
        Some(s) => s,
        None => {
            let _ = event_tx.send(WorkerEvent::Exited { idx, reason: "NO_STDIN" });
            return;
        }
    };
    let stdout = match child.stdout.take() {
        Some(s) => s,
        None => {
            let _ = event_tx.send(WorkerEvent::Exited { idx, reason: "NO_STDOUT" });
            return;
        }
    };
    let mut reader = BufReader::new(stdout);
    let mut response = String::new();

    while let Ok(line) = req_rx.recv() {
        let start = Instant::now();
        if stdin.write_all(line.as_bytes()).is_err() || stdin.flush().is_err() {
            let _ = event_tx.send(WorkerEvent::Exited { idx, reason: "PIPE_CLOSED" });
            return;
        }
        loop {
            response.clear();
            match reader.read_line(&mut response) {
                Ok(0) => {
                    let _ = event_tx.send(WorkerEvent::Exited { idx, reason: "EOF" });
                    return;
                }
                Ok(_) => {
                    if response.trim().is_empty() {
                        continue;
                    }
                    let latency_us = start.elapsed().as_micros() as u64;
                    let action = Action::parse_for_wire(wire, &response);
                    if event_tx
                        .send(WorkerEvent::Move {
                            idx,
                            action,
                            latency_us,
                        })
                        .is_err()
                    {
                        return;
                    }
                    break;
                }
                Err(e) => {
                    eprintln!("[engine] read error from {}: {}", name, e);
                    let _ = event_tx.send(WorkerEvent::Exited { idx, reason: "READ_ERR" });
                    return;
                }
            }
        }
    }
}
