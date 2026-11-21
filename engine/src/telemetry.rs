use crate::grid::World;
use std::fs;
use std::io::Write;
use std::path::Path;
use std::process::{Child, ChildStdin, Command, Stdio};

pub struct TelemetryDb {
    child: Child,
    stdin: Option<ChildStdin>,
    pub pid: u32,
}

impl TelemetryDb {
    pub fn open(path: &Path) -> Option<Self> {
        if let Some(parent) = path.parent() {
            let _ = fs::create_dir_all(parent);
        }
        let mut child = Command::new("sqlite3")
            .arg(path)
            .stdin(Stdio::piped())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .ok()?;

        let pid = child.id();
        let mut stdin = child.stdin.take()?;
        let init_sql = "PRAGMA journal_mode=WAL;\n\
            PRAGMA synchronous=NORMAL;\n\
            CREATE TABLE IF NOT EXISTS snapshots (\n\
                tick INTEGER NOT NULL,\n\
                code TEXT NOT NULL,\n\
                name TEXT NOT NULL,\n\
                cells INTEGER NOT NULL,\n\
                captures INTEGER NOT NULL,\n\
                latency_us INTEGER NOT NULL\n\
            );\n";
        if stdin.write_all(init_sql.as_bytes()).is_err() || stdin.flush().is_err() {
            let _ = child.kill();
            let _ = child.wait();
            return None;
        }

        Some(Self {
            child,
            stdin: Some(stdin),
            pid,
        })
    }

    pub fn record(&mut self, world: &World) {
        let Some(stdin) = self.stdin.as_mut() else {
            return;
        };
        let mut sql = String::with_capacity(world.fighters.len() * 96 + 32);
        sql.push_str("BEGIN;\n");
        for f in &world.fighters {
            let safe_name = f.spec.name.replace('\'', "''");
            sql.push_str(&format!(
                "INSERT INTO snapshots (tick, code, name, cells, captures, latency_us) VALUES ({}, '{}', '{}', {}, {}, {});\n",
                world.tick, f.spec.code, safe_name, f.cells, f.captures, f.latency_us
            ));
        }
        sql.push_str("COMMIT;\n");
        if stdin.write_all(sql.as_bytes()).is_err() || stdin.flush().is_err() {
            self.stdin = None;
        }
    }
}

impl Drop for TelemetryDb {
    fn drop(&mut self) {
        if let Some(mut stdin) = self.stdin.take() {
            let _ = stdin.write_all(b".quit\n");
            let _ = stdin.flush();
        }
        let _ = self.child.wait();
    }
}
