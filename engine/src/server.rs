use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::Sender;
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;

#[derive(Debug)]
pub enum ControlCmd {
    Pause,
    Resume,
    Toggle,
    Reset,
    Faster,
    Slower,
    Shutdown,
}

pub fn start_http_server(
    bind_addr: String,
    snapshot: Arc<Mutex<String>>,
    cmd_tx: Sender<ControlCmd>,
    shutdown: Arc<AtomicBool>,
) -> Result<thread::JoinHandle<()>, String> {
    let listener = TcpListener::bind(&bind_addr)
        .map_err(|e| format!("failed to bind {}: {}", bind_addr, e))?;
    listener
        .set_nonblocking(true)
        .map_err(|e| format!("failed to set nonblocking listener: {}", e))?;

    Ok(thread::spawn(move || {
        while !shutdown.load(Ordering::Relaxed) {
            match listener.accept() {
                Ok((stream, _)) => {
                    handle_connection(stream, &snapshot, &cmd_tx);
                }
                Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => {
                    thread::sleep(Duration::from_millis(10));
                }
                Err(_) => {
                    thread::sleep(Duration::from_millis(25));
                }
            }
        }
    }))
}

fn handle_connection(
    mut stream: TcpStream,
    snapshot: &Arc<Mutex<String>>,
    cmd_tx: &Sender<ControlCmd>,
) {
    let _ = stream.set_read_timeout(Some(Duration::from_millis(200)));
    let mut buf = [0u8; 1024];
    let n = match stream.read(&mut buf) {
        Ok(n) if n > 0 => n,
        _ => return,
    };

    let req = String::from_utf8_lossy(&buf[..n]);
    let first_line = req.lines().next().unwrap_or("");
    let path = first_line.split_whitespace().nth(1).unwrap_or("/");

    let (status, body) = if path == "/health" {
        ("200 OK", "{\"ok\":true}".to_string())
    } else if path == "/state" {
        let json = snapshot.lock().map(|g| g.clone()).unwrap_or_else(|_| "{}".to_string());
        ("200 OK", json)
    } else if let Some(query) = path.strip_prefix("/control?") {
        let cmd = match query {
            "action=pause" => Some(ControlCmd::Pause),
            "action=resume" => Some(ControlCmd::Resume),
            "action=toggle" => Some(ControlCmd::Toggle),
            "action=reset" => Some(ControlCmd::Reset),
            "action=faster" => Some(ControlCmd::Faster),
            "action=slower" => Some(ControlCmd::Slower),
            "action=shutdown" => Some(ControlCmd::Shutdown),
            _ => None,
        };
        if let Some(c) = cmd {
            let _ = cmd_tx.send(c);
            ("200 OK", "{\"ok\":true}".to_string())
        } else {
            ("400 Bad Request", "{\"error\":\"unknown action\"}".to_string())
        }
    } else {
        ("404 Not Found", "{\"error\":\"not found\"}".to_string())
    };

    let response = format!(
        "HTTP/1.1 {}\r\nContent-Type: application/json\r\nAccess-Control-Allow-Origin: *\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}",
        status,
        body.len(),
        body
    );
    let _ = stream.write_all(response.as_bytes());
    let _ = stream.flush();
}
