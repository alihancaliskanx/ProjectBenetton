fconfigure stdout -buffering line
expr {srand([clock microseconds] ^ ([pid] * 2654435761))}

set DIRS      {N NE E SE S SW W NW}
set PROTO_IDX {0 4 1 5 2 6 3 7}

set heading [expr {int(rand() * 8)}]

while {[gets stdin line] >= 0} {
    set p [regexp -all -inline {\S+} $line]
    if {[llength $p] < 11} {
        puts "STAY"
        flush stdout
        continue
    }

    set raw [list [lindex $p 6] [lindex $p 7] [lindex $p 8] [lindex $p 9]]
    if {[llength $p] >= 16} {
        lappend raw [lindex $p 12] [lindex $p 13] [lindex $p 14] [lindex $p 15]
    } else {
        lappend raw 3 3 3 3
    }
    set energy [expr {[llength $p] >= 12 ? [lindex $p 11] : 0}]

    set open_card 0
    for {set i 0} {$i < 4} {incr i} {
        set v [lindex $raw $i]
        if {$v == 0 || $v == 2} { incr open_card }
    }
    if {$energy >= 8 && $open_card >= 2 && rand() < 0.40} {
        puts "BURST"
        flush stdout
        continue
    }

    set weights {}
    set total 0
    for {set d 0} {$d < 8} {incr d} {
        set cell [lindex $raw [lindex $PROTO_IDX $d]]
        if {$cell == 3} {
            lappend weights 0
            continue
        }
        set wt [expr {$cell == 2 ? 32 : ($cell == 0 ? 24 : 9)}]
        set diff [expr {($d - $heading + 8) % 8}]
        if {$diff == 0} {
            incr wt 30
        } elseif {$diff == 1 || $diff == 7} {
            incr wt 14
        }
        lappend weights $wt
        incr total $wt
    }

    if {$total <= 0} {
        puts "STAY"
        flush stdout
        continue
    }

    set pick [expr {int(rand() * $total)}]
    set chosen 0
    for {set d 0} {$d < 8} {incr d} {
        set wt [lindex $weights $d]
        if {$pick < $wt} {
            set chosen $d
            break
        }
        incr pick -$wt
    }

    set heading $chosen
    set cell [lindex $raw [lindex $PROTO_IDX $chosen]]
    if {$energy >= 4 && (($cell == 2 && rand() < 0.50) || rand() < 0.22)} {
        puts "DASH [lindex $DIRS $chosen]"
    } else {
        puts [lindex $DIRS $chosen]
    }
    flush stdout
}
