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

Each fighter responds on `stdout` with a direction (`N`, `E`, `S`, `W`, `NE`, `NW`, `SE`, `SW`, `STAY`), `DASH <dir>` (costs 4 energy, moves 2 cells), `BURST` (costs 8 energy, paints a 5-cell cross), `JUMP <dx> <dy>` (clamped to ±3), or `WARP <x> <y>` (teleport).

## Elimination and Victory

- **Timed Elimination**: Every `--elim-interval` ticks (default `100`), the active fighter currently in last place (fewest cells, tie-broken by captures then moves) is eliminated and its OS process is terminated.
- **Wipeout**: Any active fighter reduced to `0` cells after tick `25` is eliminated immediately.
- **Victory**: The last language standing wins the round. Press `R` to reset the canvas and respawn all 22 language processes.

## Active Fighter Roster (22 Concurrent Languages)

Each language implements a distinct behavioral identity using its native random source where available:

| Code | Language | Behavioral Identity |
| :--- | :--- | :--- |
| `A` | x86_64 Assembly | Laser Rook (`rdrand`, cardinal 90° beams) |
| `B` | C | Chess Rook (cardinal corridors + 90° turns) |
| `C` | Rust | Spiral Fortress (expanding square spirals + `BURST`) |
| `D` | Go | Chess Bishop (diagonal billiard reflections) |
| `E` | Python | Teleporter (random `WARP` jumps + pockets) |
| `F` | Shell (Bash) | Drunkard Walk (`$SRANDOM` chaotic 4-way) |
| `G` | C++ | Chess Knight (L-shaped `JUMP` leaps) |
| `H` | Java | Block Stamper (2×2 brick tiles + `BURST`) |
| `I` | C# | Sawtooth Wave (alternating diagonal zigzags) |
| `J` | F# | Octagon Spin (smooth 8-way compass loops) |
| `K` | JavaScript (Node) | Short Blinker (2 steps + 3-cell `JUMP`) |
| `L` | TypeScript (Deno) | Enemy Hunter (locks on enemies + `DASH`) |
| `M` | Ruby | Billiard Ball (8-way straight wall ricochets) |
| `N` | Perl | Frontier Hug (follows territory coastlines) |
| `O` | PHP | Cross Bomber (charges energy for constant `BURST`) |
| `P` | LuaJIT | Speed Sprinter (chains `DASH` streaks) |
| `Q` | Scheme (Guile) | Staircase (strict horizontal/vertical alternation) |
| `R` | R | Lévy Flight (heavy-tailed short/long flights) |
| `S` | Tcl | Lawnmower (horizontal scanline sweeps) |
| `V` | AWK (gawk) | Vertical Scan (vertical column stripes) |
| `W` | sed | Regex Compass (pure regex stream matcher) |
| `X` | jq | Diamond Weaver (hollow diagonal diamonds) |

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
