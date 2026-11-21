use std::fs::File;
use std::io::{self, BufRead, Read, Write};

const DIRS: [&str; 8] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
const PROTO_IDX: [usize; 8] = [0, 4, 1, 5, 2, 6, 3, 7];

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

    fn next_u64(&mut self) -> u64 {
        if let Some(ref mut f) = self.file {
            let mut buf = [0u8; 8];
            if f.read_exact(&mut buf).is_ok() {
                return u64::from_ne_bytes(buf);
            }
        }
        let mut x = self.fallback;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.fallback = x;
        x
    }

    fn gen_range(&mut self, upper: usize) -> usize {
        if upper <= 1 {
            return 0;
        }
        (self.next_u64() as usize) % upper
    }
}

fn main() {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());
    let mut rng = OsRng::new();
    let mut heading = rng.gen_range(8);

    for line in stdin.lock().lines().map_while(Result::ok) {
        let parts: Vec<&str> = line.split_whitespace().collect();
        if parts.len() < 11 {
            let _ = writeln!(out, "STAY");
            let _ = out.flush();
            continue;
        }

        let mut raw = [3u8; 8];
        for i in 0..4 {
            raw[i] = parts[6 + i].parse().unwrap_or(3);
        }
        if parts.len() >= 16 {
            for i in 0..4 {
                raw[4 + i] = parts[12 + i].parse().unwrap_or(3);
            }
        }
        let energy: u8 = parts.get(11).and_then(|s| s.parse().ok()).unwrap_or(0);

        let open_card = (0..4).filter(|&i| raw[i] == 0 || raw[i] == 2).count();
        if energy >= 8 && open_card >= 2 && rng.gen_range(100) < 42 {
            let _ = writeln!(out, "BURST");
            let _ = out.flush();
            continue;
        }

        let mut weights = [0usize; 8];
        let mut total = 0usize;
        for d in 0..8 {
            let cell = raw[PROTO_IDX[d]];
            if cell == 3 {
                continue;
            }
            let mut wt = match cell {
                2 => 34,
                0 => 24,
                _ => 9,
            };
            let diff = (d + 8 - heading) % 8;
            if diff == 0 {
                wt += 30;
            } else if diff == 1 || diff == 7 {
                wt += 15;
            }
            weights[d] = wt;
            total += wt;
        }

        if total == 0 {
            let _ = writeln!(out, "STAY");
            let _ = out.flush();
            continue;
        }

        let mut pick = rng.gen_range(total);
        let mut chosen = 0;
        for d in 0..8 {
            if pick < weights[d] {
                chosen = d;
                break;
            }
            pick -= weights[d];
        }

        heading = chosen;
        let cell = raw[PROTO_IDX[chosen]];
        if energy >= 4 && ((cell == 2 && rng.gen_range(100) < 50) || rng.gen_range(100) < 22) {
            let _ = writeln!(out, "DASH {}", DIRS[chosen]);
        } else {
            let _ = writeln!(out, "{}", DIRS[chosen]);
        }
        let _ = out.flush();
    }
}
