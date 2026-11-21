# Polyglot Territory Canvas

A concurrent polyglot territory simulation where multiple programming languages execute simultaneously as separate OS processes, each owning a distinct color and movement strategy on a shared 2D canvas.

## Architecture

- **Orchestrator (`engine/`)**: Pure standard-library Rust binary managing the 2D grid, process lifecycle, tick-budget pacing, latency measurement, optional live SQLite telemetry, and a local HTTP state/control API (`127.0.0.1:7878`).
- **UI (`ui/Main.qml`)**: Qt Quick (`qml6`) desktop window displaying the live territory canvas, active language cursors, proportional domination strip, and sorted roster cards with PID, capture count, and microsecond latency telemetry.
- **Fighters (`fighters/`)**: Persistent child processes communicating with the engine over a line-based `stdin`/`stdout` protocol.

### Wire Protocol

Each tick, the engine sends one line to each fighter's `stdin`:

```text
T <tick> <x> <y> <width> <height> <n> <e> <s> <w> <seed> <energy> <ne> <se> <sw> <nw>
```

Neighbor values: `0` empty, `1` own color, `2` enemy color, `3` canvas border.

Each fighter responds on `stdout` with a direction (`N`, `E`, `S`, `W`, `NE`, `NW`, `SE`, `SW`, `STAY`), `DASH <dir>` (costs 4 energy, moves 2 cells), or `BURST` (costs 8 energy, paints a 5-cell cross).

## Phase 1 Roster

| Code | Language | Strategy |
| :--- | :--- | :--- |
| `A` | x86_64 Assembly (NASM) | Beam Sweeper (raw Linux syscalls) |
| `B` | C | Wave / Frontier Expander |
| `C` | Rust | Spiral Fortress |
| `D` | Go | Langton's Ant Carver |
| `E` | Python | Enemy Hunter |
| `F` | Bash | Rotating Opportunist |

## Build and Run

```bash
make all
./run.sh
```

## Keyboard Shortcuts

| Key | Action |
| :--- | :--- |
| `Space` | Pause / Resume |
| `R` | Reset canvas |
| `+` / `=` | Faster tick rate |
| `-` | Slower tick rate |
| `Q` | Quit |
