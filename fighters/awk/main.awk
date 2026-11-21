# Vertical Scanner: sweeps tall vertical columns (N/S), shifting 2 columns sideways at walls
BEGIN {
    srand()
    vert = (rand() < 0.5) ? "N" : "S"
    side = (rand() < 0.5) ? "E" : "W"
    col_left = 10 + int(rand() * 14)
    shift_left = 0
}

{
    if (NF < 11) {
        print "STAY"
        fflush()
        next
    }

    nbN = $7 + 0; nbE = $8 + 0; nbS = $9 + 0; nbW = $10 + 0

    if (shift_left > 0) {
        if ((side == "E" && nbE == 3) || (side == "W" && nbW == 3)) {
            side = (side == "E") ? "W" : "E"
        }
        shift_left--
        print side
        fflush()
        next
    }

    hit = (vert == "N" && nbN == 3) || (vert == "S" && nbS == 3)
    if (hit || col_left <= 0) {
        vert = (vert == "N") ? "S" : "N"
        col_left = 10 + int(rand() * 14)
        shift_left = 2
        if ((side == "E" && nbE == 3) || (side == "W" && nbW == 3)) {
            side = (side == "E") ? "W" : "E"
        }
        shift_left--
        print side
        fflush()
        next
    }

    col_left--
    print vert
    fflush()
}
