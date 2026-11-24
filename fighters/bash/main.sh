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

    fresh=()
    valid=()
    for d in 0 1 2 3; do
        if (( nb[d] != 3 )); then
            valid+=("$d")
            (( nb[d] == 0 || nb[d] == 2 )) && fresh+=("$d")
        fi
    done

    if (( ${#valid[@]} == 0 )); then
        printf 'STAY\n'
        continue
    fi

    if (( ${#fresh[@]} > 0 && (SRANDOM % 100) < 70 )); then
        chosen=${fresh[SRANDOM % ${#fresh[@]}]}
    else
        chosen=${valid[SRANDOM % ${#valid[@]}]}
    fi
    if (( en >= 4 && (SRANDOM % 100) < 30 )); then
        printf 'DASH %s\n' "${dirs[chosen]}"
    else
        printf '%s\n' "${dirs[chosen]}"
    fi
done
