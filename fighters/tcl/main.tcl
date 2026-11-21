# Pendulum Lawnmower: sweeps horizontally, drops 2 rows, and sweeps back like a scanline
fconfigure stdout -buffering line
expr {srand([clock microseconds] ^ ([pid] * 2654435761))}

set horiz [expr {rand() < 0.5 ? "E" : "W"}]
set vert  [expr {rand() < 0.5 ? "S" : "N"}]
set sweep_left [expr {8 + int(rand() * 10)}]
set shift_left 0

while {[gets stdin line] >= 0} {
    set p [regexp -all -inline {\S+} $line]
    if {[llength $p] < 11} {
        puts "STAY"
        flush stdout
        continue
    }

    set nbN [lindex $p 6]
    set nbE [lindex $p 7]
    set nbS [lindex $p 8]
    set nbW [lindex $p 9]

    if {$shift_left > 0} {
        if {($vert eq "S" && $nbS == 3) || ($vert eq "N" && $nbN == 3)} {
            set vert [expr {$vert eq "S" ? "N" : "S"}]
        }
        incr shift_left -1
        puts $vert
        flush stdout
        continue
    }

    set hit_wall [expr {($horiz eq "E" && $nbE == 3) || ($horiz eq "W" && $nbW == 3)}]
    if {$hit_wall || $sweep_left <= 0} {
        set horiz [expr {$horiz eq "E" ? "W" : "E"}]
        set sweep_left [expr {8 + int(rand() * 10)}]
        set shift_left 2
        if {($vert eq "S" && $nbS == 3) || ($vert eq "N" && $nbN == 3)} {
            set vert [expr {$vert eq "S" ? "N" : "S"}]
        }
        incr shift_left -1
        puts $vert
        flush stdout
        continue
    }

    incr sweep_left -1
    puts $horiz
    flush stdout
}
