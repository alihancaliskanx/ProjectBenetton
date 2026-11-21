BEGIN {
    split("N E S W NE SE SW NW", DIRS, " ")
    split("0 1 0 -1 1 1 -1 -1", DX, " ")
    split("-1 0 1 0 -1 1 1 -1", DY, " ")
    heading = 1
    tx = -1
    ty = -1
    last_retarget = -100
}

function iabs(v) { return v < 0 ? -v : v }

{
    if (NF < 11) {
        print "STAY"
        fflush()
        next
    }

    tick = $2 + 0
    x = $3 + 0
    y = $4 + 0
    w = $5 + 0
    h = $6 + 0
    nb[1] = $7 + 0; nb[2] = $8 + 0; nb[3] = $9 + 0; nb[4] = $10 + 0
    seed = $11 + 0
    energy = (NF >= 12) ? ($12 + 0) : 0
    if (NF >= 16) {
        nb[5] = $13 + 0; nb[6] = $14 + 0; nb[7] = $15 + 0; nb[8] = $16 + 0
    } else {
        nb[5] = 3; nb[6] = 3; nb[7] = 3; nb[8] = 3
    }

    mx = int(w / 5); if (mx < 3) mx = 3
    my = int(h / 5); if (my < 3) my = 3
    if (tx < 0 || (tick - last_retarget) >= 30 || (iabs(x - tx) + iabs(y - ty)) <= 3) {
        sx = w - 2 * mx; if (sx < 1) sx = 1
        sy = h - 2 * my; if (sy < 1) sy = 1
        tx = mx + ((seed * 41 + tick * 23) % sx)
        ty = my + ((seed * 67 + tick * 19) % sy)
        last_retarget = tick
    }

    open_card = 0
    for (i = 1; i <= 4; i++) {
        if (nb[i] == 0 || nb[i] == 2) open_card++
    }
    if (energy >= 8 && open_card >= 2) {
        print "BURST"
        fflush()
        next
    }

    near_edge = (x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3)
    cur_dist = iabs(tx - x) + iabs(ty - y)
    best_d = 0
    best_sc = -1000000

    for (d = 1; d <= 8; d++) {
        if (nb[d] == 3) continue
        nx = x + DX[d]
        ny = y + DY[d]
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue

        sc = (nb[d] == 2) ? 62 : ((nb[d] == 0) ? 48 : 6)
        prog = cur_dist - (iabs(tx - nx) + iabs(ty - ny))
        sc += prog * (near_edge ? 44 : 25)
        if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) sc -= 55
        if (d == heading) sc += 10
        sc += (seed + d * 17) % 7

        if (sc > best_sc) {
            best_sc = sc
            best_d = d
        }
    }

    if (best_d > 0) {
        heading = best_d
        if (energy >= 4 && (nb[best_d] == 2 || near_edge)) {
            print "DASH " DIRS[best_d]
        } else {
            print DIRS[best_d]
        }
    } else {
        print "STAY"
    }
    fflush()
}
