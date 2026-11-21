use crate::config::FighterSpec;
use crate::protocol::{Action, Direction};

#[derive(Clone, Debug)]
pub struct FighterState {
    pub spec: FighterSpec,
    pub x: usize,
    pub y: usize,
    pub pid: u32,
    pub alive: bool,
    pub status: &'static str,
    pub cells: usize,
    pub captures: u64,
    pub energy: u8,
    pub moves: u64,
    pub latency_us: u64,
}

pub struct World {
    pub width: usize,
    pub height: usize,
    pub tick: u64,
    pub cells: Vec<u8>,
    pub fighters: Vec<FighterState>,
    rng_state: u64,
}

impl World {
    pub fn new(width: usize, height: usize, specs: &[FighterSpec]) -> Self {
        let mut world = Self {
            width,
            height,
            tick: 0,
            cells: vec![0; width * height],
            fighters: Vec::with_capacity(specs.len()),
            rng_state: 0x9E37_79B9_7F4A_7C15,
        };
        world.init_fighters(specs);
        world
    }

    fn init_fighters(&mut self, specs: &[FighterSpec]) {
        self.cells.fill(0);
        self.tick = 0;
        self.fighters.clear();

        let n = specs.len().max(1);
        let cx = self.width as f64 / 2.0;
        let cy = self.height as f64 / 2.0;
        let rx = (self.width as f64 * 0.34).max(2.0);
        let ry = (self.height as f64 * 0.34).max(2.0);

        for (idx, spec) in specs.iter().enumerate() {
            let angle = (idx as f64) * std::f64::consts::TAU / (n as f64);
            let x = (cx + rx * angle.cos()).round().clamp(1.0, (self.width - 2) as f64) as usize;
            let y = (cy + ry * angle.sin()).round().clamp(1.0, (self.height - 2) as f64) as usize;

            self.fighters.push(FighterState {
                spec: spec.clone(),
                x,
                y,
                pid: 0,
                alive: false,
                status: "STARTING",
                cells: 0,
                captures: 0,
                energy: 0,
                moves: 0,
                latency_us: 0,
            });
            self.paint_patch(idx, x, y);
        }
        self.recount_cells();
    }

    pub fn reset_positions(&mut self) {
        self.cells.fill(0);
        self.tick = 0;
        let n = self.fighters.len().max(1);
        let cx = self.width as f64 / 2.0;
        let cy = self.height as f64 / 2.0;
        let rx = (self.width as f64 * 0.34).max(2.0);
        let ry = (self.height as f64 * 0.34).max(2.0);

        for idx in 0..self.fighters.len() {
            let angle = (idx as f64) * std::f64::consts::TAU / (n as f64);
            let x = (cx + rx * angle.cos()).round().clamp(1.0, (self.width - 2) as f64) as usize;
            let y = (cy + ry * angle.sin()).round().clamp(1.0, (self.height - 2) as f64) as usize;
            self.fighters[idx].x = x;
            self.fighters[idx].y = y;
            self.fighters[idx].captures = 0;
            self.fighters[idx].energy = 0;
            self.fighters[idx].moves = 0;
            self.paint_patch(idx, x, y);
        }
        self.recount_cells();
    }

    fn paint_patch(&mut self, fighter_idx: usize, cx: usize, cy: usize) {
        let owner = (fighter_idx + 1) as u8;
        let x0 = cx.saturating_sub(1);
        let y0 = cy.saturating_sub(1);
        let x1 = (cx + 1).min(self.width - 1);
        let y1 = (cy + 1).min(self.height - 1);
        for y in y0..=y1 {
            for x in x0..=x1 {
                self.cells[y * self.width + x] = owner;
            }
        }
    }

    pub fn next_seed(&mut self) -> u32 {
        let mut x = self.rng_state;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.rng_state = x;
        (x % 10_000) as u32
    }

    pub fn all_neighbor_codes(&self, fighter_idx: usize) -> [u8; 8] {
        let f = &self.fighters[fighter_idx];
        let owner = (fighter_idx + 1) as u8;
        let classify = |nx: isize, ny: isize| -> u8 {
            if nx < 0 || ny < 0 || nx >= self.width as isize || ny >= self.height as isize {
                return 3;
            }
            let val = self.cells[ny as usize * self.width + nx as usize];
            if val == 0 {
                0
            } else if val == owner {
                1
            } else {
                2
            }
        };
        let x = f.x as isize;
        let y = f.y as isize;
        [
            classify(x, y - 1),     // N
            classify(x + 1, y),     // E
            classify(x, y + 1),     // S
            classify(x - 1, y),     // W
            classify(x + 1, y - 1), // NE
            classify(x + 1, y + 1), // SE
            classify(x - 1, y + 1), // SW
            classify(x - 1, y - 1), // NW
        ]
    }

    fn paint_cell(&mut self, fighter_idx: usize, x: usize, y: usize) {
        let owner = (fighter_idx + 1) as u8;
        let slot = y * self.width + x;
        let prev = self.cells[slot];
        if prev != 0 && prev != owner {
            self.fighters[fighter_idx].captures += 1;
        }
        self.cells[slot] = owner;
    }

    fn step_once(&mut self, fighter_idx: usize, dir: Direction) {
        let (dx, dy) = dir.delta();
        let nx = (self.fighters[fighter_idx].x as isize + dx)
            .clamp(0, self.width as isize - 1) as usize;
        let ny = (self.fighters[fighter_idx].y as isize + dy)
            .clamp(0, self.height as isize - 1) as usize;
        self.fighters[fighter_idx].x = nx;
        self.fighters[fighter_idx].y = ny;
        self.paint_cell(fighter_idx, nx, ny);
    }

    pub fn apply_action(&mut self, fighter_idx: usize, action: Action) {
        self.fighters[fighter_idx].moves += 1;
        match action {
            Action::Move(dir) => {
                self.step_once(fighter_idx, dir);
                let e = self.fighters[fighter_idx].energy;
                self.fighters[fighter_idx].energy = (e + 1).min(10);
            }
            Action::Dash(dir) => {
                if self.fighters[fighter_idx].energy >= 4 {
                    self.fighters[fighter_idx].energy -= 4;
                    self.step_once(fighter_idx, dir);
                    self.step_once(fighter_idx, dir);
                } else {
                    self.step_once(fighter_idx, dir);
                    let e = self.fighters[fighter_idx].energy;
                    self.fighters[fighter_idx].energy = (e + 1).min(10);
                }
            }
            Action::Burst => {
                if self.fighters[fighter_idx].energy >= 8 {
                    self.fighters[fighter_idx].energy -= 8;
                    let cx = self.fighters[fighter_idx].x as isize;
                    let cy = self.fighters[fighter_idx].y as isize;
                    let offsets = [(0, 0), (0, -1), (1, 0), (0, 1), (-1, 0)];
                    for (dx, dy) in offsets {
                        let nx = cx + dx;
                        let ny = cy + dy;
                        if nx >= 0
                            && ny >= 0
                            && nx < self.width as isize
                            && ny < self.height as isize
                        {
                            self.paint_cell(fighter_idx, nx as usize, ny as usize);
                        }
                    }
                } else {
                    let e = self.fighters[fighter_idx].energy;
                    self.fighters[fighter_idx].energy = (e + 1).min(10);
                }
            }
        }
    }

    pub fn recount_cells(&mut self) {
        for f in &mut self.fighters {
            f.cells = 0;
        }
        for &owner in &self.cells {
            if owner > 0 {
                let idx = (owner - 1) as usize;
                if let Some(f) = self.fighters.get_mut(idx) {
                    f.cells += 1;
                }
            }
        }
    }

    pub fn encode_grid(&self) -> String {
        let mut out = String::with_capacity(self.cells.len());
        for &owner in &self.cells {
            if owner == 0 {
                out.push('.');
            } else {
                let ch = self
                    .fighters
                    .get((owner - 1) as usize)
                    .map(|f| f.spec.code)
                    .unwrap_or('?');
                out.push(ch);
            }
        }
        out
    }

    pub fn to_json(&self, paused: bool, tick_ms: u64) -> String {
        let total = (self.width * self.height).max(1);
        let painted: usize = self.fighters.iter().map(|f| f.cells).sum();
        let grid_str = self.encode_grid();

        let mut json = String::with_capacity(grid_str.len() + 2048);
        json.push_str(&format!(
            "{{\"tick\":{},\"paused\":{},\"tick_ms\":{},\"width\":{},\"height\":{},\"total_cells\":{},\"painted_cells\":{},\"grid\":\"{}\",\"fighters\":[",
            self.tick, paused, tick_ms, self.width, self.height, total, painted, grid_str
        ));

        for (i, f) in self.fighters.iter().enumerate() {
            if i > 0 {
                json.push(',');
            }
            let share = (f.cells as f64) * 100.0 / (total as f64);
            json.push_str(&format!(
                "{{\"code\":\"{}\",\"name\":\"{}\",\"badge\":\"{}\",\"color\":\"{}\",\"pid\":{},\"alive\":{},\"status\":\"{}\",\"x\":{},\"y\":{},\"cells\":{},\"captures\":{},\"energy\":{},\"share\":{:.2},\"moves\":{},\"latency_us\":{}}}",
                f.spec.code,
                escape_json(&f.spec.name),
                escape_json(&f.spec.badge),
                escape_json(&f.spec.color),
                f.pid,
                f.alive,
                f.status,
                f.x,
                f.y,
                f.cells,
                f.captures,
                f.energy,
                share,
                f.moves,
                f.latency_us
            ));
        }

        json.push_str("]}");
        json
    }
}

fn escape_json(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c => out.push(c),
        }
    }
    out
}
