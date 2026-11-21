use std::fs::File;
use std::io::{self, BufRead, Read, Write};

// Spiral Fortress: expanding clockwise/counter-clockwise square spirals + corner BURSTs
const DIRS: [&str; 4] = ["N", "E", "S", "W"];

struct OsRng {
    file: Option<File>,
    fallback: u64,
}

impl OsRng {
    fn new() -> Self {
        let file = File::open("/dev/urandom").ok();
        let pid = std::process::id() as u64;
        Self {
            file,
            fallback: pid.wrapping_mul(0x9E37_79B9_7F4A_7C15) ^ 0xA076_1D64_78BD_642F,
        }
    }

    fn gen_range(&mut self, upper: usize) -> usize {
        let val = if let Some(ref mut f) = self.file {
            let mut buf = [0u8; 8];
            if f.read_exact(&mut buf).is_ok() {
                u64::from_ne_bytes(buf)
            } else {
                self.fallback = self.fallback.wrapping_mul(6364136223846793005).wrapping_add(1);
                self.fallback
            }
        } else {
            self.fallback = self.fallback.wrapping_mul(6364136223846793005).wrapping_add(1);
            self.fallback
        };
        (val as usize) % upper.max(1)
    }
}

fn main() {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());
    let mut rng = OsRng::new();

    let mut heading = rng.gen_range(4);
    let mut turn_step: usize = if rng.gen_range(2) == 0 { 1 } else { 3 };
    let mut leg_len: usize = 2;
    let mut leg_step: usize = 0;
    let mut legs_done: usize = 0;

    for line in stdin.lock().lines().map_while(Result::ok) {
        let parts: Vec<&str> = line.split_whitespace().collect();
        if parts.len() < 11 {
            let _ = writeln!(out, "STAY");
            let _ = out.flush();
            continue;
        }

        let nb: [u8; 4] = [
            parts[6].parse().unwrap_or(3),
            parts[7].parse().unwrap_or(3),
            parts[8].parse().unwrap_or(3),
            parts[9].parse().unwrap_or(3),
        ];
        let energy: u8 = parts.get(11).and_then(|s| s.parse().ok()).unwrap_or(0);

        if leg_step >= leg_len {
            heading = (heading + turn_step) % 4;
            leg_step = 0;
            legs_done += 1;
            if legs_done % 2 == 0 {
                leg_len += 1;
                if leg_len > 10 {
                    // Start a fresh spiral with randomized spin
                    leg_len = 2;
                    turn_step = if rng.gen_range(2) == 0 { 1 } else { 3 };
                }
            }
            if energy >= 8 {
                let _ = writeln!(out, "BURST");
                let _ = out.flush();
                continue;
            }
        }

        if nb[heading] == 3 {
            // Reset spiral cleanly away from wall
            leg_len = 2 + rng.gen_range(3);
            leg_step = 0;
            turn_step = if rng.gen_range(2) == 0 { 1 } else { 3 };
            let start = rng.gen_range(4);
            for i in 0..4 {
                let cand = (start + i) % 4;
                if nb[cand] != 3 {
                    heading = cand;
                    break;
                }
            }
        }

        leg_step += 1;
        let _ = writeln!(out, "{}", DIRS[heading]);
        let _ = out.flush();
    }
}
