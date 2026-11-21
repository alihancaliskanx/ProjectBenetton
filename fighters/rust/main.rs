use std::io::{self, BufRead, Write};

const DIRS: [&str; 4] = ["N", "E", "S", "W"];

fn main() {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());

    let mut heading: usize = 0;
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

        let x: isize = parts[2].parse().unwrap_or(0);
        let y: isize = parts[3].parse().unwrap_or(0);
        let w: isize = parts[4].parse().unwrap_or(96);
        let h: isize = parts[5].parse().unwrap_or(64);
        let nb: [u8; 4] = [
            parts[6].parse().unwrap_or(3),
            parts[7].parse().unwrap_or(3),
            parts[8].parse().unwrap_or(3),
            parts[9].parse().unwrap_or(3),
        ];
        let seed: usize = parts[10].parse().unwrap_or(0);
        let energy: u8 = parts.get(11).and_then(|s| s.parse().ok()).unwrap_or(0);

        let open_count = nb.iter().filter(|&&v| v == 0 || v == 2).count();
        if energy >= 8 && open_count >= 2 {
            let _ = writeln!(out, "BURST");
            let _ = out.flush();
            continue;
        }

        // Pull back toward the arena center when approaching any border.
        if x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3 {
            let dx = (w / 2) - x;
            let dy = (h / 2) - y;
            let inward = if dx.abs() >= dy.abs() {
                if dx > 0 { 1 } else { 3 }
            } else if dy > 0 {
                2
            } else {
                0
            };
            heading = inward;
            leg_len = 2 + (seed % 4);
            leg_step = 0;
            if energy >= 4 {
                let _ = writeln!(out, "DASH {}", DIRS[heading]);
            } else {
                let _ = writeln!(out, "{}", DIRS[heading]);
            }
            let _ = out.flush();
            continue;
        }

        // Opportunistically capture adjacent enemy border cells.
        let mut chosen: Option<usize> = None;
        for offset in 0..4 {
            let d = (heading + offset) % 4;
            if nb[d] == 2 {
                chosen = Some(d);
                break;
            }
        }

        if chosen.is_none() {
            if leg_step >= leg_len {
                heading = (heading + 1) % 4;
                leg_step = 0;
                legs_done += 1;
                if legs_done % 2 == 0 {
                    leg_len = (leg_len + 1).min(14);
                }
            }

            if nb[heading] != 3 {
                chosen = Some(heading);
                leg_step += 1;
            } else {
                // Bounce off wall and restart a tighter spiral.
                leg_len = 2 + (seed % 4);
                leg_step = 0;
                for offset in 1..=4 {
                    let d = (heading + offset) % 4;
                    if nb[d] != 3 {
                        heading = d;
                        chosen = Some(d);
                        break;
                    }
                }
            }
        }

        let token = chosen.map(|d| DIRS[d]).unwrap_or("STAY");
        let _ = writeln!(out, "{}", token);
        let _ = out.flush();
    }
}
