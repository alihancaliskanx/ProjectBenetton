use std::fs;
use std::path::Path;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum WireMode {
    Std,
    Bc,
    Dc,
    M4,
    Sql,
}

impl WireMode {
    pub fn parse(s: &str) -> Self {
        match s.trim().to_ascii_lowercase().as_str() {
            "bc" => WireMode::Bc,
            "dc" => WireMode::Dc,
            "m4" => WireMode::M4,
            "sql" => WireMode::Sql,
            _ => WireMode::Std,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            WireMode::Std => "std",
            WireMode::Bc => "bc",
            WireMode::Dc => "dc",
            WireMode::M4 => "m4",
            WireMode::Sql => "sql",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Ability {
    None,
    Frost,
    Bomb,
    Shield,
    Siphon,
    Wide,
    Shock,
}

impl Ability {
    pub const ALL: &'static [Ability] = &[
        Ability::None,
        Ability::Frost,
        Ability::Bomb,
        Ability::Shield,
        Ability::Siphon,
        Ability::Wide,
        Ability::Shock,
    ];

    pub fn parse(s: &str) -> Self {
        match s.trim().to_ascii_uppercase().as_str() {
            "FROST" => Ability::Frost,
            "BOMB" => Ability::Bomb,
            "SHIELD" => Ability::Shield,
            "SIPHON" => Ability::Siphon,
            "WIDE" => Ability::Wide,
            "SHOCK" => Ability::Shock,
            _ => Ability::None,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Ability::None => "NONE",
            Ability::Frost => "FROST",
            Ability::Bomb => "BOMB",
            Ability::Shield => "SHIELD",
            Ability::Siphon => "SIPHON",
            Ability::Wide => "WIDE",
            Ability::Shock => "SHOCK",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Behavior {
    Native,
    Rook,
    Bishop,
    Knight,
    Teleporter,
    Spiral,
    Hunter,
    Drunkard,
    Sprinter,
    Bomber,
}

impl Behavior {
    pub const ALL: &'static [Behavior] = &[
        Behavior::Native,
        Behavior::Rook,
        Behavior::Bishop,
        Behavior::Knight,
        Behavior::Teleporter,
        Behavior::Spiral,
        Behavior::Hunter,
        Behavior::Drunkard,
        Behavior::Sprinter,
        Behavior::Bomber,
    ];

    pub fn parse(s: &str) -> Self {
        match s.trim().to_ascii_uppercase().as_str() {
            "ROOK" => Behavior::Rook,
            "BISHOP" => Behavior::Bishop,
            "KNIGHT" => Behavior::Knight,
            "TELEPORTER" => Behavior::Teleporter,
            "SPIRAL" => Behavior::Spiral,
            "HUNTER" => Behavior::Hunter,
            "DRUNKARD" => Behavior::Drunkard,
            "SPRINTER" => Behavior::Sprinter,
            "BOMBER" => Behavior::Bomber,
            _ => Behavior::Native,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Behavior::Native => "NATIVE",
            Behavior::Rook => "ROOK",
            Behavior::Bishop => "BISHOP",
            Behavior::Knight => "KNIGHT",
            Behavior::Teleporter => "TELEPORTER",
            Behavior::Spiral => "SPIRAL",
            Behavior::Hunter => "HUNTER",
            Behavior::Drunkard => "DRUNKARD",
            Behavior::Sprinter => "SPRINTER",
            Behavior::Bomber => "BOMBER",
        }
    }
}

#[derive(Clone, Debug)]
pub struct FighterSpec {
    pub code: char,
    pub name: String,
    pub badge: String,
    pub color: String,
    pub role: String,
    pub ability: Ability,
    pub behavior: Behavior,
    pub wire: WireMode,
    pub command: Vec<String>,
}

pub fn load_roster(path: &Path) -> Result<Vec<FighterSpec>, String> {
    let raw = fs::read_to_string(path)
        .map_err(|e| format!("failed to read {}: {}", path.display(), e))?;
    let mut specs = Vec::new();

    for (line_no, line) in raw.lines().enumerate() {
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') {
            continue;
        }
        let parts: Vec<&str> = trimmed.split('|').map(|s| s.trim()).collect();
        if parts.len() != 5 && parts.len() != 6 && parts.len() != 8 {
            return Err(format!(
                "{}:{}: expected 5, 6, or 8 fields (code|name|badge|color|role|ability|wire|command)",
                path.display(),
                line_no + 1
            ));
        }
        let mut chars = parts[0].chars();
        let code = chars
            .next()
            .filter(|_| chars.next().is_none())
            .ok_or_else(|| format!("{}:{}: code must be a single character", path.display(), line_no + 1))?;
        let (role, ability, wire, cmd_str) = match parts.len() {
            8 => (
                parts[4].to_string(),
                Ability::parse(parts[5]),
                WireMode::parse(parts[6]),
                parts[7],
            ),
            6 => (parts[4].to_string(), Ability::None, WireMode::Std, parts[5]),
            _ => ("Roamer".to_string(), Ability::None, WireMode::Std, parts[4]),
        };
        let command: Vec<String> = cmd_str.split_whitespace().map(str::to_string).collect();
        if command.is_empty() {
            return Err(format!("{}:{}: empty command", path.display(), line_no + 1));
        }
        specs.push(FighterSpec {
            code,
            name: parts[1].to_string(),
            badge: parts[2].to_string(),
            color: parts[3].to_string(),
            role,
            ability,
            behavior: Behavior::Native,
            wire,
            command,
        });
    }

    if specs.is_empty() {
        return Err(format!("{}: no fighters configured", path.display()));
    }
    Ok(specs)
}
