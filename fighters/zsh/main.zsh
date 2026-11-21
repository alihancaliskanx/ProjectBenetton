#!/usr/bin/env zsh
setopt NO_UNSET

typeset -a DIRS DX DY
DIRS=(N E S W NE SE SW NW)
DX=(0 1 0 -1 1 1 -1 -1)
DY=(-1 0 1 0 -1 1 1 -1)

integer heading=1 tx=-1 ty=-1 last_retarget=-100

while read -r _ tick x y w h n e s wd seed energy ne se sw nw _rest; do
    [[ -z "${seed:-}" ]] && { print -r -- "STAY"; continue; }
    typeset -a nb
    nb=($n $e $s $wd ${ne:-3} ${se:-3} ${sw:-3} ${nw:-3})
    integer en=${energy:-0}

    integer mx=$(( w / 5 > 3 ? w / 5 : 3 ))
    integer my=$(( h / 5 > 3 ? h / 5 : 3 ))
    integer dist=$(( (x > tx ? x - tx : tx - x) + (y > ty ? y - ty : ty - y) ))
    if (( tx < 0 || tick - last_retarget >= 28 || dist <= 3 )); then
        integer sx=$(( w - 2 * mx > 1 ? w - 2 * mx : 1 ))
        integer sy=$(( h - 2 * my > 1 ? h - 2 * my : 1 ))
        tx=$(( mx + (seed * 37 + tick * 29) % sx ))
        ty=$(( my + (seed * 61 + tick * 17) % sy ))
        last_retarget=$tick
    fi

    integer open_card=0 i
    for i in 1 2 3 4; do
        (( nb[i] == 0 || nb[i] == 2 )) && (( open_card++ ))
    done
    if (( en >= 8 && open_card >= 2 )); then
        print -r -- "BURST"
        continue
    fi

    integer near_edge=$(( x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3 ? 1 : 0 ))
    integer cur_dist=$(( (tx > x ? tx - x : x - tx) + (ty > y ? ty - y : y - ty) ))
    integer best_d=0 best_sc=-1000000 d nx ny sc nd prog

    for d in 1 2 3 4 5 6 7 8; do
        (( nb[d] == 3 )) && continue
        nx=$(( x + DX[d] ))
        ny=$(( y + DY[d] ))
        (( nx < 0 || ny < 0 || nx >= w || ny >= h )) && continue

        sc=$(( nb[d] == 2 ? 64 : (nb[d] == 0 ? 46 : 6) ))
        nd=$(( (tx > nx ? tx - nx : nx - tx) + (ty > ny ? ty - ny : ny - ty) ))
        prog=$(( cur_dist - nd ))
        sc=$(( sc + prog * (near_edge ? 44 : 25) ))
        (( nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3 )) && (( sc -= 55 ))
        (( d == heading )) && (( sc += 10 ))
        (( sc += (seed + d * 19) % 7 ))

        if (( sc > best_sc )); then
            best_sc=$sc
            best_d=$d
        fi
    done

    if (( best_d > 0 )); then
        heading=$best_d
        if (( en >= 4 && (nb[best_d] == 2 || near_edge) )); then
            print -r -- "DASH ${DIRS[best_d]}"
        else
            print -r -- "${DIRS[best_d]}"
        fi
    else
        print -r -- "STAY"
    fi
done
