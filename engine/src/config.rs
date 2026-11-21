use std::fs;
use std::path::Path;

#[derive(Clone, Debug)]
pub struct FighterSpec {
    pub code: char,
    pub name: String,
    pub badge: String,
    pub color: String,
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
        if parts.len() != 5 {
            return Err(format!(
                "{}:{}: expected 5 fields (code|name|badge|color|command)",
                path.display(),
                line_no + 1
            ));
        }
        let mut chars = parts[0].chars();
        let code = chars
            .next()
            .filter(|_| chars.next().is_none())
            .ok_or_else(|| format!("{}:{}: code must be a single character", path.display(), line_no + 1))?;
        let command: Vec<String> = parts[4].split_whitespace().map(str::to_string).collect();
        if command.is_empty() {
            return Err(format!("{}:{}: empty command", path.display(), line_no + 1));
        }
        specs.push(FighterSpec {
            code,
            name: parts[1].to_string(),
            badge: parts[2].to_string(),
            color: parts[3].to_string(),
            command,
        });
    }

    if specs.is_empty() {
        return Err(format!("{}: no fighters configured", path.display()));
    }
    Ok(specs)
}
