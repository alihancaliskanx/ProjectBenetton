#!/usr/bin/env sh

while read -r _ tick x y w h n e s wd seed energy _rest; do
    [ -z "$seed" ] && { printf 'STAY\n'; continue; }
    en=${energy:-0}

    open=0
    [ "$n" = 0 ] || [ "$n" = 2 ] && open=$((open + 1))
    [ "$e" = 0 ] || [ "$e" = 2 ] && open=$((open + 1))
    [ "$s" = 0 ] || [ "$s" = 2 ] && open=$((open + 1))
    [ "$wd" = 0 ] || [ "$wd" = 2 ] && open=$((open + 1))

    if [ "$en" -ge 8 ] && [ "$open" -ge 2 ]; then
        printf 'BURST\n'
        continue
    fi

    # Keep inside the arena away from borders.
    dir=""
    near=0
    if [ "$x" -le 2 ]; then
        dir="E"; near=1
    elif [ "$x" -ge $((w - 3)) ]; then
        dir="W"; near=1
    elif [ "$y" -le 2 ]; then
        dir="S"; near=1
    elif [ "$y" -ge $((h - 3)) ]; then
        dir="N"; near=1
    fi

    if [ -z "$dir" ]; then
        rot=$(( (tick + seed) % 4 ))
        for target in 2 0 1; do
            i=0
            while [ "$i" -lt 4 ]; do
                idx=$(( (rot + i) % 4 ))
                case "$idx" in
                    0) val=$n;  cand="N" ;;
                    1) val=$e;  cand="E" ;;
                    2) val=$s;  cand="S" ;;
                    *) val=$wd; cand="W" ;;
                esac
                if [ "$val" = "$target" ]; then
                    dir=$cand
                    break 2
                fi
                i=$((i + 1))
            done
        done
    fi

    if [ -z "$dir" ]; then
        printf 'STAY\n'
    elif [ "$en" -ge 4 ] && [ "$near" -eq 1 ]; then
        printf 'DASH %s\n' "$dir"
    else
        printf '%s\n' "$dir"
    fi
done
