fconfigure stdout -buffering line

set DIRS {N E S W NE SE SW NW}
set DX   {0 1 0 -1 1 1 -1 -1}
set DY   {-1 0 1 0 -1 1 1 -1}

set heading 3
set tx -1
set ty -1
set last_retarget -100

while {[gets stdin line] >= 0} {
    set p [regexp -all -inline {\S+} $line]
    if {[llength $p] < 11} {
        puts "STAY"
        flush stdout
        continue
    }

    set tick   [lindex $p 1]
    set x      [lindex $p 2]
    set y      [lindex $p 3]
    set w      [lindex $p 4]
    set h      [lindex $p 5]
    set nb     [list [lindex $p 6] [lindex $p 7] [lindex $p 8] [lindex $p 9]]
    set seed   [lindex $p 10]
    set energy [expr {[llength $p] >= 12 ? [lindex $p 11] : 0}]
    if {[llength $p] >= 16} {
        lappend nb [lindex $p 12] [lindex $p 13] [lindex $p 14] [lindex $p 15]
    } else {
        lappend nb 3 3 3 3
    }

    set mx [expr {$w / 5 > 3 ? $w / 5 : 3}]
    set my [expr {$h / 5 > 3 ? $h / 5 : 3}]
    if {$tx < 0 || ($tick - $last_retarget) >= 32 || (abs($x - $tx) + abs($y - $ty)) <= 3} {
        set sx [expr {$w - 2 * $mx > 1 ? $w - 2 * $mx : 1}]
        set sy [expr {$h - 2 * $my > 1 ? $h - 2 * $my : 1}]
        set tx [expr {$mx + (($seed * 53 + $tick * 17) % $sx)}]
        set ty [expr {$my + (($seed * 37 + $tick * 29) % $sy)}]
        set last_retarget $tick
    }

    set open_card 0
    for {set i 0} {$i < 4} {incr i} {
        set v [lindex $nb $i]
        if {$v == 0 || $v == 2} { incr open_card }
    }
    if {$energy >= 8 && $open_card >= 2} {
        puts "BURST"
        flush stdout
        continue
    }

    set near_edge [expr {$x <= 2 || $x >= $w - 3 || $y <= 2 || $y >= $h - 3}]
    set cur_dist  [expr {abs($tx - $x) + abs($ty - $y)}]
    set best_d -1
    set best_sc -1000000

    for {set d 0} {$d < 8} {incr d} {
        set v [lindex $nb $d]
        if {$v == 3} continue
        set nx [expr {$x + [lindex $DX $d]}]
        set ny [expr {$y + [lindex $DY $d]}]
        if {$nx < 0 || $ny < 0 || $nx >= $w || $ny >= $h} continue

        set sc [expr {$v == 2 ? 62 : ($v == 0 ? 48 : 6)}]
        set prog [expr {$cur_dist - (abs($tx - $nx) + abs($ty - $ny))}]
        set sc [expr {$sc + $prog * ($near_edge ? 44 : 25)}]
        if {$nx <= 2 || $nx >= $w - 3 || $ny <= 2 || $ny >= $h - 3} {
            set sc [expr {$sc - 55}]
        }
        if {$d == $heading} { set sc [expr {$sc + 10}] }
        set sc [expr {$sc + (($seed + $d * 23) % 7)}]

        if {$sc > $best_sc} {
            set best_sc $sc
            set best_d $d
        }
    }

    if {$best_d >= 0} {
        set heading $best_d
        if {$energy >= 4 && ([lindex $nb $best_d] == 2 || $near_edge)} {
            puts "DASH [lindex $DIRS $best_d]"
        } else {
            puts [lindex $DIRS $best_d]
        }
    } else {
        puts "STAY"
    }
    flush stdout
}
