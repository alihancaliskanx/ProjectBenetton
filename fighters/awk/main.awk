BEGIN {
    srand()
    split("N NE E SE S SW W NW", DIRS, " ")
    split("1 5 2 6 3 7 4 8", PROTO_IDX, " ")
    heading = int(rand() * 8) + 1
}

{
    if (NF < 11) {
        print "STAY"
        fflush()
        next
    }

    raw[1] = $7 + 0; raw[2] = $8 + 0; raw[3] = $9 + 0; raw[4] = $10 + 0
    energy = (NF >= 12) ? ($12 + 0) : 0
    if (NF >= 16) {
        raw[5] = $13 + 0; raw[6] = $14 + 0; raw[7] = $15 + 0; raw[8] = $16 + 0
    } else {
        raw[5] = 3; raw[6] = 3; raw[7] = 3; raw[8] = 3
    }

    open_card = 0
    for (i = 1; i <= 4; i++) {
        if (raw[i] == 0 || raw[i] == 2) open_card++
    }
    if (energy >= 8 && open_card >= 2 && rand() < 0.40) {
        print "BURST"
        fflush()
        next
    }

    total = 0
    for (d = 1; d <= 8; d++) {
        cell = raw[PROTO_IDX[d]]
        if (cell == 3) {
            weights[d] = 0
            continue
        }
        wt = (cell == 2) ? 32 : ((cell == 0) ? 24 : 9)
        diff = (d - heading + 8) % 8
        if (diff == 0) wt += 30
        else if (diff == 1 || diff == 7) wt += 14
        weights[d] = wt
        total += wt
    }

    if (total <= 0) {
        print "STAY"
        fflush()
        next
    }

    pick = int(rand() * total)
    chosen = 1
    for (d = 1; d <= 8; d++) {
        if (pick < weights[d]) {
            chosen = d
            break
        }
        pick -= weights[d]
    }

    heading = chosen
    cell = raw[PROTO_IDX[chosen]]
    if (energy >= 4 && ((cell == 2 && rand() < 0.50) || rand() < 0.22)) {
        print "DASH " DIRS[chosen]
    } else {
        print DIRS[chosen]
    }
    fflush()
}
