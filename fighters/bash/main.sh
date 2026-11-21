#!/usr/bin/env bash
# Drunkard Walker: pure chaotic 4-way random walk using Bash $SRANDOM
set -u

dirs=(N E S W)

while read -r _ tick x y w h n e s wd seed energy _rest; do
    [[ -z "${seed:-}" ]] && { printf 'STAY\n'; continue; }
    nb=("$n" "$e" "$s" "$wd")
    en=${energy:-0}

    if (( en >= 8 && (SRANDOM % 100) < 35 )); then
        printf 'BURST\n'
        continue
    fi

    valid=()
    for d in 0 1 2 3; do
        (( nb[d] != 3 )) && valid+=("$d")
    done

    if (( ${#valid[@]} == 0 )); then
        printf 'STAY\n'
        continue
    fi

    chosen=${valid[SRANDOM % ${#valid[@]}]}
    printf '%s\n' "${dirs[chosen]}"
done
