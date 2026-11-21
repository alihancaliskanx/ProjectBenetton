#!/usr/bin/env bash
set -u

dirs=(N E S W)
heading=1

while read -r _ tick x y w h n e s wd seed energy _rest; do
    [[ -z "${seed:-}" ]] && { printf 'STAY\n'; continue; }
    nb=("$n" "$e" "$s" "$wd")
    start=$(( (tick + seed) % 4 ))
    chosen=-1

    # Steer inward whenever close to any canvas border.
    if (( x <= 2 )); then
        chosen=1
    elif (( x >= w - 3 )); then
        chosen=3
    elif (( y <= 2 )); then
        chosen=2
    elif (( y >= h - 3 )); then
        chosen=0
    fi

    if (( chosen < 0 )); then
        for target in 0 2 1; do
            for i in 0 1 2 3; do
                d=$(( (start + i) % 4 ))
                if (( nb[d] == target )); then
                    chosen=$d
                    break 2
                fi
            done
        done
    fi

    if (( chosen >= 0 )); then
        heading=$chosen
        if (( ${energy:-0} >= 4 && nb[chosen] == 2 )); then
            printf 'DASH %s\n' "${dirs[chosen]}"
        else
            printf '%s\n' "${dirs[chosen]}"
        fi
    else
        printf 'STAY\n'
    fi
done
