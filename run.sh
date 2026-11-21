#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

BIND_ADDR="127.0.0.1:7878"
ENGINE_BIN="./engine/target/release/polyglot-engine"

if [[ ! -x "$ENGINE_BIN" || ! -x "./build/fighters/asm" ]]; then
    make all
fi

ENGINE_PID=""
cleanup() {
    if [[ -n "$ENGINE_PID" ]] && kill -0 "$ENGINE_PID" 2>/dev/null; then
        kill -TERM "$ENGINE_PID" 2>/dev/null || true
        wait "$ENGINE_PID" 2>/dev/null || true
    fi
}
trap cleanup EXIT INT TERM

"$ENGINE_BIN" --bind "$BIND_ADDR" "$@" &
ENGINE_PID=$!

for _ in $(seq 1 50); do
    if curl -sf "http://${BIND_ADDR}/health" >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

qml6 ./ui/Main.qml
