use crate::config::{Ability, Behavior, FighterSpec};
use crate::protocol::{Action, Direction};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MatchPhase {
    Lobby,
    Warmup,
    Running,
    Finished,
}

impl MatchPhase {
    pub fn as_str(self) -> &'static str {
        match self {
            MatchPhase::Lobby => "lobby",
            MatchPhase::Warmup => "warmup",
            MatchPhase::Running => "running",
            MatchPhase::Finished => "finished",
        }
    }
}

#[derive(Clone, Debug)]
pub struct FighterState {
    pub spec: FighterSpec,
    pub x: usize,
    pub y: usize,
    pub pid: u32,
    pub alive: bool,
    pub ready: bool,
    pub eliminated: bool,
    pub eliminated_at: u64,
    pub rank: usize,
    pub status: &'static str,
    pub cells: usize,
    pub captures: u64,
    pub energy: u8,
    pub moves: u64,
    pub latency_us: u64,
    pub frozen_ticks: u8,
    pub freeze_immune: u8,
    pub shield_ticks: u8,
    pub wide_ticks: u8,
    pub ability_cd: u8,
    pub heading: u8,
    pub step_leg: u8,
}

pub struct World {
    pub phase: MatchPhase,
    pub warmup_left_ms: u64,
    pub width: usize,
    pub height: usize,
    pub tick: u64,
    pub elim_interval: u64,
    pub next_elim_tick: u64,
    pub winner_idx: Option<usize>,
    pub last_event: String,
    pub cells: Vec<u8>,
    pub fighters: Vec<FighterState>,
    rng_state: u64,
}

impl World {
    pub fn new_lobby(width: usize, height: usize, elim_interval: u64) -> Self {
        Self {
            phase: MatchPhase::Lobby,
            warmup_left_ms: 0,
            width,
            height,
            tick: 0,
            elim_interval,
            next_elim_tick: elim_interval,
            winner_idx: None,
            last_event: String::new(),
            cells: vec![0; width * height],
            fighters: Vec::new(),
            rng_state: 0x9E37_79B9_7F4A_7C15,
        }
    }

    pub fn configure_match(
        &mut self,
        width: usize,
        height: usize,
        elim_interval: u64,
        specs: &[FighterSpec],
    ) {
        self.width = width;
        self.height = height;
        self.elim_interval = elim_interval;
        self.next_elim_tick = elim_interval;
        self.winner_idx = None;
        self.phase = MatchPhase::Warmup;
        self.warmup_left_ms = 3000;
        self.last_event = "Warming up runtimes...".to_string();
        self.cells = vec![0; width * height];
        self.init_fighters(specs);
    }

    pub fn enter_lobby(&mut self) {
        self.phase = MatchPhase::Lobby;
        self.warmup_left_ms = 0;
        self.tick = 0;
        self.winner_idx = None;
        self.last_event.clear();
        self.cells.fill(0);
        self.fighters.clear();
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
                ready: false,
                eliminated: false,
                eliminated_at: 0,
                rank: 0,
                status: "WARMING",
                cells: 0,
                captures: 0,
                energy: 0,
                moves: 0,
                latency_us: 0,
                frozen_ticks: 0,
                freeze_immune: 0,
                shield_ticks: 0,
                wide_ticks: 0,
                ability_cd: 0,
                heading: (idx % 4) as u8,
                step_leg: 0,
            });
            self.paint_patch(idx, x, y);
        }
        self.recount_cells();
    }

    pub fn reset_positions(&mut self) {
        self.cells.fill(0);
        self.tick = 0;
        self.next_elim_tick = self.elim_interval;
        self.winner_idx = None;
        self.phase = MatchPhase::Warmup;
        self.warmup_left_ms = 3000;
        self.last_event = "Warming up runtimes...".to_string();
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
            self.fighters[idx].ready = false;
            self.fighters[idx].eliminated = false;
            self.fighters[idx].eliminated_at = 0;
            self.fighters[idx].rank = 0;
            self.fighters[idx].status = "WARMING";
            self.fighters[idx].captures = 0;
            self.fighters[idx].energy = 0;
            self.fighters[idx].moves = 0;
            self.fighters[idx].frozen_ticks = 0;
            self.fighters[idx].freeze_immune = 0;
            self.fighters[idx].shield_ticks = 0;
            self.fighters[idx].wide_ticks = 0;
            self.fighters[idx].ability_cd = 0;
            self.fighters[idx].heading = (idx % 4) as u8;
            self.fighters[idx].step_leg = 0;
            self.paint_patch(idx, x, y);
        }
        self.recount_cells();
    }

    pub fn ready_counts(&self) -> (usize, usize) {
        let mut ready = 0;
        let mut total = 0;
        for f in &self.fighters {
            if f.alive && !f.eliminated {
                total += 1;
                if f.ready {
                    ready += 1;
                }
            }
        }
        (ready, total)
    }

    pub fn begin_tick_timers(&mut self) {
        for f in &mut self.fighters {
            if f.eliminated || !f.alive {
                continue;
            }
            if f.ability_cd > 0 {
                f.ability_cd -= 1;
            }
            if f.shield_ticks > 0 {
                f.shield_ticks -= 1;
            }
            if f.wide_ticks > 0 {
                f.wide_ticks -= 1;
            }
            if f.freeze_immune > 0 {
                f.freeze_immune -= 1;
            }
            if f.frozen_ticks > 0 {
                f.frozen_ticks -= 1;
                if f.frozen_ticks == 0 {
                    f.freeze_immune = 20;
                    f.status = "ALIVE";
                } else {
                    f.status = "FROZEN";
                }
            }
        }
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

    fn is_shielded_by_enemy(&self, fighter_idx: usize, x: usize, y: usize) -> bool {
        let ix = x as isize;
        let iy = y as isize;
        for (j, f) in self.fighters.iter().enumerate() {
            if j == fighter_idx || f.eliminated || !f.alive || f.shield_ticks == 0 {
                continue;
            }
            if (f.x as isize - ix).abs() <= 1 && (f.y as isize - iy).abs() <= 1 {
                return true;
            }
        }
        false
    }

    fn paint_cell(&mut self, fighter_idx: usize, x: usize, y: usize) {
        let owner = (fighter_idx + 1) as u8;
        let slot = y * self.width + x;
        let prev = self.cells[slot];
        if prev != 0 && prev != owner && self.is_shielded_by_enemy(fighter_idx, x, y) {
            return;
        }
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
        if self.fighters[fighter_idx].wide_ticks > 0 {
            let x1 = (nx + 1).min(self.width - 1);
            let y1 = (ny + 1).min(self.height - 1);
            self.paint_cell(fighter_idx, x1, ny);
            self.paint_cell(fighter_idx, nx, y1);
            self.paint_cell(fighter_idx, x1, y1);
        }
        self.check_collision(fighter_idx, nx, ny);
    }

    fn check_collision(&mut self, fighter_idx: usize, nx: usize, ny: usize) {
        let mut clashed = None;
        for (j, other) in self.fighters.iter().enumerate() {
            if j != fighter_idx && other.alive && !other.eliminated && other.x == nx && other.y == ny {
                if other.shield_ticks == 0 {
                    clashed = Some(other.spec.name.clone());
                }
                break;
            }
        }
        if let Some(target_name) = clashed {
            for dy in -1..=1isize {
                for dx in -1..=1isize {
                    let cx = (nx as isize + dx).clamp(0, self.width as isize - 1) as usize;
                    let cy = (ny as isize + dy).clamp(0, self.height as isize - 1) as usize;
                    self.paint_cell(fighter_idx, cx, cy);
                }
            }
            let e = self.fighters[fighter_idx].energy;
            self.fighters[fighter_idx].energy = (e + 2).min(10);
            self.last_event = format!(
                "{} clashed with {} (+2 energy)!",
                self.fighters[fighter_idx].spec.name, target_name
            );
        }
    }

    fn adapt_action(&mut self, fighter_idx: usize, action: Action) -> Action {
        let behavior = self.fighters[fighter_idx].spec.behavior;
        if behavior == Behavior::Native || matches!(action, Action::Special) {
            return action;
        }
        let nb = self.all_neighbor_codes(fighter_idx);
        let seed = self.next_seed() as usize;
        let energy = self.fighters[fighter_idx].energy;
        let base_dir = match action {
            Action::Move(d) | Action::Dash(d) if d != Direction::Stay => d,
            _ => Direction::from_index(self.fighters[fighter_idx].heading as usize),
        };

        match behavior {
            Behavior::Native => action,
            Behavior::Rook => {
                let mut h = (self.fighters[fighter_idx].heading as usize) % 4;
                if nb[h] == 3 || seed % 6 == 0 {
                    for step in 1..=4 {
                        let cand = (h + step) % 4;
                        if nb[cand] != 3 {
                            h = cand;
                            break;
                        }
                    }
                }
                self.fighters[fighter_idx].heading = h as u8;
                let dir = Direction::from_index(h);
                if energy >= 4 && seed % 4 == 0 {
                    Action::Dash(dir)
                } else {
                    Action::Move(dir)
                }
            }
            Behavior::Bishop => {
                let mut h = 4 + ((self.fighters[fighter_idx].heading as usize) % 4);
                if nb[h] == 3 || seed % 6 == 0 {
                    for step in 1..=4 {
                        let cand = 4 + ((h - 4 + step) % 4);
                        if nb[cand] != 3 {
                            h = cand;
                            break;
                        }
                    }
                }
                self.fighters[fighter_idx].heading = (h - 4) as u8;
                let dir = Direction::from_index(h);
                if energy >= 4 && seed % 4 == 0 {
                    Action::Dash(dir)
                } else {
                    Action::Move(dir)
                }
            }
            Behavior::Knight => {
                const JUMPS: [(isize, isize); 8] = [
                    (1, -2), (2, -1), (2, 1), (1, 2),
                    (-1, 2), (-2, 1), (-2, -1), (-1, -2),
                ];
                let fx = self.fighters[fighter_idx].x as isize;
                let fy = self.fighters[fighter_idx].y as isize;
                let w = self.width as isize;
                let h = self.height as isize;
                let start = seed % 8;
                for i in 0..8 {
                    let (dx, dy) = JUMPS[(start + i) % 8];
                    if fx + dx >= 0 && fx + dx < w && fy + dy >= 0 && fy + dy < h {
                        return Action::Jump(dx, dy);
                    }
                }
                Action::Move(base_dir)
            }
            Behavior::Teleporter => {
                if energy >= 2 && seed % 3 == 0 {
                    let wx = (seed * 37 + self.tick as usize * 13) % self.width.max(1);
                    let wy = (seed * 53 + self.tick as usize * 29) % self.height.max(1);
                    Action::Warp(wx, wy)
                } else {
                    Action::Move(base_dir)
                }
            }
            Behavior::Spiral => {
                let mut leg = self.fighters[fighter_idx].step_leg + 1;
                let mut h = (self.fighters[fighter_idx].heading as usize) % 4;
                let limit = 2 + ((self.fighters[fighter_idx].moves as u8 / 8) % 5);
                if leg >= limit || nb[h] == 3 {
                    leg = 0;
                    h = (h + 1) % 4;
                }
                self.fighters[fighter_idx].step_leg = leg;
                self.fighters[fighter_idx].heading = h as u8;
                Action::Move(Direction::from_index(h))
            }
            Behavior::Hunter => {
                let mut best = 0usize;
                let mut best_score = -100i32;
                for (i, &code) in nb.iter().enumerate() {
                    let score = match code {
                        2 => 40,
                        0 => 25,
                        1 => 5,
                        _ => -50,
                    } + ((seed + i * 7) % 11) as i32;
                    if score > best_score {
                        best_score = score;
                        best = i;
                    }
                }
                let dir = Direction::from_index(best);
                if energy >= 4 && nb[best] == 2 {
                    Action::Dash(dir)
                } else {
                    Action::Move(dir)
                }
            }
            Behavior::Drunkard => {
                let pick = (seed + (base_dir as usize)) % 8;
                let dir = if nb[pick] != 3 {
                    Direction::from_index(pick)
                } else {
                    base_dir
                };
                Action::Move(dir)
            }
            Behavior::Sprinter => {
                if energy >= 4 {
                    Action::Dash(base_dir)
                } else {
                    Action::Move(base_dir)
                }
            }
            Behavior::Bomber => {
                if energy >= 8 {
                    Action::Burst
                } else {
                    Action::Move(base_dir)
                }
            }
        }
    }

    pub fn apply_action(&mut self, fighter_idx: usize, raw_action: Action) {
        if self.fighters[fighter_idx].eliminated || !self.fighters[fighter_idx].alive {
            return;
        }
        if self.fighters[fighter_idx].frozen_ticks > 0 {
            self.fighters[fighter_idx].status = "FROZEN";
            return;
        }
        let action = self.adapt_action(fighter_idx, raw_action);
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
            Action::Jump(dx, dy) => {
                let nx = (self.fighters[fighter_idx].x as isize + dx)
                    .clamp(0, self.width as isize - 1) as usize;
                let ny = (self.fighters[fighter_idx].y as isize + dy)
                    .clamp(0, self.height as isize - 1) as usize;
                self.fighters[fighter_idx].x = nx;
                self.fighters[fighter_idx].y = ny;
                self.paint_cell(fighter_idx, nx, ny);
                self.check_collision(fighter_idx, nx, ny);
                let e = self.fighters[fighter_idx].energy;
                self.fighters[fighter_idx].energy = (e + 1).min(10);
            }
            Action::Warp(wx, wy) => {
                if self.fighters[fighter_idx].energy >= 2 {
                    self.fighters[fighter_idx].energy -= 2;
                    let nx = wx.min(self.width - 1);
                    let ny = wy.min(self.height - 1);
                    self.fighters[fighter_idx].x = nx;
                    self.fighters[fighter_idx].y = ny;
                    self.paint_cell(fighter_idx, nx, ny);
                    self.check_collision(fighter_idx, nx, ny);
                } else {
                    let dx = (wx as isize - self.fighters[fighter_idx].x as isize).signum();
                    let dy = (wy as isize - self.fighters[fighter_idx].y as isize).signum();
                    let nx = (self.fighters[fighter_idx].x as isize + dx)
                        .clamp(0, self.width as isize - 1) as usize;
                    let ny = (self.fighters[fighter_idx].y as isize + dy)
                        .clamp(0, self.height as isize - 1) as usize;
                    self.fighters[fighter_idx].x = nx;
                    self.fighters[fighter_idx].y = ny;
                    self.paint_cell(fighter_idx, nx, ny);
                    let e = self.fighters[fighter_idx].energy;
                    self.fighters[fighter_idx].energy = (e + 1).min(10);
                }
            }
            Action::Special => {
                if !self.try_activate_ability(fighter_idx, true) {
                    let dir = Direction::from_index((self.next_seed() as usize) % 8);
                    self.step_once(fighter_idx, dir);
                    let e = self.fighters[fighter_idx].energy;
                    self.fighters[fighter_idx].energy = (e + 1).min(10);
                }
            }
        }
        self.try_activate_ability(fighter_idx, false);
    }

    fn nearest_unshielded_enemy(
        &self,
        fighter_idx: usize,
        max_dist: isize,
        require_unfrozen: bool,
    ) -> Option<usize> {
        let fx = self.fighters[fighter_idx].x as isize;
        let fy = self.fighters[fighter_idx].y as isize;
        let mut best: Option<(isize, usize)> = None;
        for (j, other) in self.fighters.iter().enumerate() {
            if j == fighter_idx || other.eliminated || !other.alive || other.shield_ticks > 0 {
                continue;
            }
            if require_unfrozen && (other.frozen_ticks > 0 || other.freeze_immune > 0) {
                continue;
            }
            let dist = (other.x as isize - fx).abs().max((other.y as isize - fy).abs());
            if dist <= max_dist && best.map_or(true, |(d, _)| dist < d) {
                best = Some((dist, j));
            }
        }
        best.map(|(_, j)| j)
    }

    fn try_activate_ability(&mut self, fighter_idx: usize, explicit: bool) -> bool {
        if self.fighters[fighter_idx].ability_cd > 0 {
            return false;
        }
        let ability = self.fighters[fighter_idx].spec.ability;
        let energy = self.fighters[fighter_idx].energy;
        let fx = self.fighters[fighter_idx].x as isize;
        let fy = self.fighters[fighter_idx].y as isize;

        match ability {
            Ability::None => false,
            Ability::Frost => {
                let range = if explicit && energy >= 4 { 4 } else { 2 };
                let Some(target) = self.nearest_unshielded_enemy(fighter_idx, range, true) else {
                    return false;
                };
                if explicit && energy >= 4 {
                    self.fighters[fighter_idx].energy -= 4;
                }
                self.fighters[fighter_idx].ability_cd = 15;
                self.fighters[target].frozen_ticks = 10;
                self.fighters[target].status = "FROZEN";
                self.last_event = format!(
                    "{} FROST-locked {} (10 ticks)!",
                    self.fighters[fighter_idx].spec.name, self.fighters[target].spec.name
                );
                true
            }
            Ability::Bomb => {
                if !((explicit && energy >= 6) || energy >= 9) {
                    return false;
                }
                self.fighters[fighter_idx].energy = energy.saturating_sub(6);
                self.fighters[fighter_idx].ability_cd = 25;
                for dy in -2..=2isize {
                    for dx in -2..=2isize {
                        if dx.abs() + dy.abs() <= 2 {
                            let nx = fx + dx;
                            let ny = fy + dy;
                            if nx >= 0 && ny >= 0 && nx < self.width as isize && ny < self.height as isize {
                                self.paint_cell(fighter_idx, nx as usize, ny as usize);
                            }
                        }
                    }
                }
                self.last_event = format!("{} detonated BOMB!", self.fighters[fighter_idx].spec.name);
                true
            }
            Ability::Shield => {
                if self.fighters[fighter_idx].shield_ticks > 0 {
                    return false;
                }
                let near_enemy = self.nearest_unshielded_enemy(fighter_idx, 3, false).is_some();
                if !((explicit && energy >= 5) || (energy >= 7 && near_enemy) || energy >= 9) {
                    return false;
                }
                self.fighters[fighter_idx].energy = energy.saturating_sub(5);
                self.fighters[fighter_idx].shield_ticks = 16;
                self.fighters[fighter_idx].ability_cd = 35;
                self.last_event = format!("{} raised SHIELD (16 ticks)!", self.fighters[fighter_idx].spec.name);
                true
            }
            Ability::Siphon => {
                if !((explicit && energy >= 4) || energy >= 5) {
                    return false;
                }
                let range = if explicit { 5 } else { 3 };
                let Some(target) = self.nearest_unshielded_enemy(fighter_idx, range, false) else {
                    return false;
                };
                self.fighters[fighter_idx].energy = energy.saturating_sub(2).min(10);
                self.fighters[target].energy = self.fighters[target].energy.saturating_sub(4);
                self.fighters[fighter_idx].ability_cd = 22;
                let tx = self.fighters[target].x as isize;
                let ty = self.fighters[target].y as isize;
                for dy in -1..=1isize {
                    for dx in -1..=1isize {
                        let nx = (tx + dx).clamp(0, self.width as isize - 1) as usize;
                        let ny = (ty + dy).clamp(0, self.height as isize - 1) as usize;
                        self.paint_cell(fighter_idx, nx, ny);
                    }
                }
                self.last_event = format!(
                    "{} SIPHONED {}!",
                    self.fighters[fighter_idx].spec.name, self.fighters[target].spec.name
                );
                true
            }
            Ability::Wide => {
                if self.fighters[fighter_idx].wide_ticks > 0 {
                    return false;
                }
                if !((explicit && energy >= 5) || energy >= 8) {
                    return false;
                }
                self.fighters[fighter_idx].energy = energy.saturating_sub(5);
                self.fighters[fighter_idx].wide_ticks = 12;
                self.fighters[fighter_idx].ability_cd = 30;
                self.last_event = format!("{} enabled WIDE brush!", self.fighters[fighter_idx].spec.name);
                true
            }
            Ability::Shock => {
                if !((explicit && energy >= 5) || energy >= 6) {
                    return false;
                }
                let Some(target) = self.nearest_unshielded_enemy(fighter_idx, 4, false) else {
                    return false;
                };
                self.fighters[fighter_idx].energy = energy.saturating_sub(5);
                self.fighters[fighter_idx].ability_cd = 24;
                let tx = self.fighters[target].x as isize;
                let ty = self.fighters[target].y as isize;
                let dx = (tx - fx).signum();
                let dy = (ty - fy).signum();
                for step in 1..=4 {
                    let lx = (fx + dx * step).clamp(0, self.width as isize - 1) as usize;
                    let ly = (fy + dy * step).clamp(0, self.height as isize - 1) as usize;
                    self.paint_cell(fighter_idx, lx, ly);
                }
                let px = (tx + dx * 4).clamp(0, self.width as isize - 1) as usize;
                let py = (ty + dy * 4).clamp(0, self.height as isize - 1) as usize;
                self.fighters[target].x = px;
                self.fighters[target].y = py;
                self.fighters[target].frozen_ticks = self.fighters[target].frozen_ticks.max(4);
                self.fighters[target].status = "FROZEN";
                self.last_event = format!(
                    "{} SHOCKED {}!",
                    self.fighters[fighter_idx].spec.name, self.fighters[target].spec.name
                );
                true
            }
        }
    }

    pub fn active_count(&self) -> usize {
        self.fighters.iter().filter(|f| !f.eliminated && f.alive).count()
    }

    pub fn pick_last_place(&self) -> Option<usize> {
        let count = self.fighters.len().max(1);
        let rot = (self.tick as usize) % count;
        self.fighters
            .iter()
            .enumerate()
            .filter(|(_, f)| !f.eliminated && f.alive)
            .min_by_key(|(idx, f)| (f.cells, f.captures, f.moves, (*idx + count - rot) % count))
            .map(|(idx, _)| idx)
    }

    pub fn mark_eliminated(&mut self, idx: usize, reason: &'static str) {
        let remaining = self.active_count();
        let f = &mut self.fighters[idx];
        if f.eliminated {
            return;
        }
        f.eliminated = true;
        f.alive = false;
        f.eliminated_at = self.tick;
        f.rank = remaining.max(1);
        f.status = reason;
        self.last_event = format!("{} eliminated (#{} at tick {})", f.spec.name, f.rank, self.tick);
    }

    pub fn check_winner(&mut self) -> Option<usize> {
        if self.winner_idx.is_some() {
            return self.winner_idx;
        }
        let active: Vec<usize> = self
            .fighters
            .iter()
            .enumerate()
            .filter(|(_, f)| !f.eliminated && f.alive)
            .map(|(idx, _)| idx)
            .collect();
        if active.len() == 1 {
            let w = active[0];
            self.winner_idx = Some(w);
            self.phase = MatchPhase::Finished;
            self.fighters[w].rank = 1;
            self.fighters[w].status = "WINNER";
            self.last_event = format!("{} WINS at tick {}!", self.fighters[w].spec.name, self.tick);
            return Some(w);
        }
        None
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

    pub fn to_json(&self, paused: bool, tick_ms: u64, roster: &[FighterSpec]) -> String {
        let total = (self.width * self.height).max(1);
        let painted: usize = self.fighters.iter().map(|f| f.cells).sum();
        let grid_str = self.encode_grid();
        let (warmup_ready, warmup_total) = self.ready_counts();
        let elim_in = if self.elim_interval > 0 && self.winner_idx.is_none() {
            self.next_elim_tick.saturating_sub(self.tick)
        } else {
            0
        };
        let danger_code = if self.elim_interval > 0 && self.winner_idx.is_none() && self.active_count() > 1 {
            self.pick_last_place()
                .map(|i| self.fighters[i].spec.code.to_string())
                .unwrap_or_default()
        } else {
            String::new()
        };
        let winner_json = match self.winner_idx {
            Some(idx) => {
                let w = &self.fighters[idx];
                format!(
                    "{{\"code\":\"{}\",\"name\":\"{}\",\"badge\":\"{}\",\"color\":\"{}\",\"role\":\"{}\",\"ability\":\"{}\",\"behavior\":\"{}\",\"cells\":{},\"captures\":{}}}",
                    w.spec.code,
                    escape_json(&w.spec.name),
                    escape_json(&w.spec.badge),
                    escape_json(&w.spec.color),
                    escape_json(&w.spec.role),
                    w.spec.ability.as_str(),
                    w.spec.behavior.as_str(),
                    w.cells,
                    w.captures
                )
            }
            None => "null".to_string(),
        };

        let mut json = String::with_capacity(grid_str.len() + 6144);
        json.push_str(&format!(
            "{{\"phase\":\"{}\",\"warmup_ready\":{},\"warmup_total\":{},\"warmup_left_ms\":{},\"tick\":{},\"paused\":{},\"tick_ms\":{},\"width\":{},\"height\":{},\"total_cells\":{},\"painted_cells\":{},\"elim_interval\":{},\"elim_in\":{},\"danger_code\":\"{}\",\"last_event\":\"{}\",\"winner\":{},\"grid\":\"{}\",\"fighters\":[",
            self.phase.as_str(),
            warmup_ready,
            warmup_total,
            self.warmup_left_ms,
            self.tick,
            paused,
            tick_ms,
            self.width,
            self.height,
            total,
            painted,
            self.elim_interval,
            elim_in,
            escape_json(&danger_code),
            escape_json(&self.last_event),
            winner_json,
            grid_str
        ));

        for (i, f) in self.fighters.iter().enumerate() {
            if i > 0 {
                json.push(',');
            }
            let share = (f.cells as f64) * 100.0 / (total as f64);
            json.push_str(&format!(
                "{{\"code\":\"{}\",\"name\":\"{}\",\"badge\":\"{}\",\"color\":\"{}\",\"role\":\"{}\",\"ability\":\"{}\",\"behavior\":\"{}\",\"pid\":{},\"alive\":{},\"ready\":{},\"eliminated\":{},\"rank\":{},\"status\":\"{}\",\"x\":{},\"y\":{},\"cells\":{},\"captures\":{},\"energy\":{},\"frozen_ticks\":{},\"shield_ticks\":{},\"wide_ticks\":{},\"share\":{:.2},\"moves\":{},\"latency_us\":{}}}",
                f.spec.code,
                escape_json(&f.spec.name),
                escape_json(&f.spec.badge),
                escape_json(&f.spec.color),
                escape_json(&f.spec.role),
                f.spec.ability.as_str(),
                f.spec.behavior.as_str(),
                f.pid,
                f.alive,
                f.ready,
                f.eliminated,
                f.rank,
                f.status,
                f.x,
                f.y,
                f.cells,
                f.captures,
                f.energy,
                f.frozen_ticks,
                f.shield_ticks,
                f.wide_ticks,
                share,
                f.moves,
                f.latency_us
            ));
        }

        json.push_str("],\"roster\":[");
        for (i, r) in roster.iter().enumerate() {
            if i > 0 {
                json.push(',');
            }
            json.push_str(&format!(
                "{{\"code\":\"{}\",\"name\":\"{}\",\"badge\":\"{}\",\"color\":\"{}\",\"role\":\"{}\",\"ability\":\"{}\",\"wire\":\"{}\"}}",
                r.code,
                escape_json(&r.name),
                escape_json(&r.badge),
                escape_json(&r.color),
                escape_json(&r.role),
                r.ability.as_str(),
                r.wire.as_str()
            ));
        }

        json.push_str("],\"abilities\":[");
        for (i, a) in Ability::ALL.iter().enumerate() {
            if i > 0 {
                json.push(',');
            }
            json.push_str(&format!("\"{}\"", a.as_str()));
        }

        json.push_str("],\"behaviors\":[");
        for (i, b) in Behavior::ALL.iter().enumerate() {
            if i > 0 {
                json.push(',');
            }
            json.push_str(&format!("\"{}\"", b.as_str()));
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
