#!/usr/bin/env bash
set -u

dirs=(N NE E SE S SW W NW)
proto_idx=(0 4 1 5 2 6 3 7)
heading=$(( SRANDOM % 8 ))

while read -r _ tick x y w h n e s wd seed energy ne se sw nw _rest; do
    [[ -z "${seed:-}" ]] && { printf 'STAY\n'; continue; }
    raw=("$n" "$e" "$s" "$wd" "${ne:-3}" "${se:-3}" "${sw:-3}" "${nw:-3}")
    en=${energy:-0}

    open_card=0
    for i in 0 1 2 3; do
        (( raw[i] == 0 || raw[i] == 2 )) && (( open_card++ ))
    done
    if (( en >= 8 && open_card >= 2 && (SRANDOM % 100) < 40 )); then
        printf 'BURST\n'
        continue
    fi

    weights=(0 0 0 0 0 0 0 0)
    total=0
    for d in 0 1 2 3 4 5 6 7; do
        cell=${raw[proto_idx[d]]}
        (( cell == 3 )) && continue
        if (( cell == 2 )); then wt=32
        elif (( cell == 0 )); then wt=24
        else wt=9
        fi
        diff=$(( (d - heading + 8) % 8 ))
        if (( diff == 0 )); then (( wt += 30 ))
        elif (( diff == 1 || diff == 7 )); then (( wt += 14 ))
        fi
        weights[d]=$wt
        (( total += wt ))
    done

    if (( total <= 0 )); then
        printf 'STAY\n'
        continue
    fi

    pick=$(( SRANDOM % total ))
    chosen=0
    for d in 0 1 2 3 4 5 6 7; do
        if (( pick < weights[d] )); then
            chosen=$d
            break
        fi
        (( pick -= weights[d] ))
    done

    heading=$chosen
    cell=${raw[proto_idx[chosen]]}
    if (( en >= 4 && ((cell == 2 && (SRANDOM % 100) < 50) || (SRANDOM % 100) < 22) )); then
        printf 'DASH %s\n' "${dirs[chosen]}"
    else
        printf '%s\n' "${dirs[chosen]}"
    fi
done
