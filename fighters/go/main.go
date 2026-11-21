package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
)

var dirs = [8]string{"N", "E", "S", "W", "NE", "SE", "SW", "NW"}
var dx = [8]int{0, 1, 0, -1, 1, 1, -1, -1}
var dy = [8]int{-1, 0, 1, 0, -1, 1, 1, -1}

func absInt(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

func steerToward(x, y, tx, ty, w, h int, nb [8]int) int {
	best := 0
	bestScore := -100000
	curDist := absInt(tx-x) + absInt(ty-y)
	for d := 0; d < 8; d++ {
		if nb[d] == 3 {
			continue
		}
		nx, ny := x+dx[d], y+dy[d]
		if nx < 0 || ny < 0 || nx >= w || ny >= h {
			continue
		}
		score := (curDist - (absInt(tx-nx) + absInt(ty-ny))) * 35
		if nb[d] == 2 {
			score += 30
		} else if nb[d] == 0 {
			score += 20
		}
		if nx <= 2 || nx >= w-3 || ny <= 2 || ny >= h-3 {
			score -= 50
		}
		if score > bestScore {
			bestScore = score
			best = d
		}
	}
	return best
}

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	writer := bufio.NewWriter(os.Stdout)
	heading := 3 // Cardinal heading (0..3)
	stuckOwn := 0
	tx, ty := -1, -1
	lastRetarget := -100

	for scanner.Scan() {
		fields := strings.Fields(scanner.Text())
		if len(fields) < 11 {
			fmt.Fprintln(writer, "STAY")
			writer.Flush()
			continue
		}

		tick, _ := strconv.Atoi(fields[1])
		x, _ := strconv.Atoi(fields[2])
		y, _ := strconv.Atoi(fields[3])
		w, _ := strconv.Atoi(fields[4])
		h, _ := strconv.Atoi(fields[5])
		seed, _ := strconv.Atoi(fields[10])
		energy := 0
		if len(fields) >= 12 {
			energy, _ = strconv.Atoi(fields[11])
		}

		var nb [8]int
		for i := 0; i < 8; i++ {
			nb[i] = 3
		}
		for i := 0; i < 4; i++ {
			if v, err := strconv.Atoi(fields[6+i]); err == nil {
				nb[i] = v
			}
		}
		if len(fields) >= 16 {
			for i := 0; i < 4; i++ {
				if v, err := strconv.Atoi(fields[12+i]); err == nil {
					nb[4+i] = v
				}
			}
		}

		if tx < 0 || tick-lastRetarget >= 36 || absInt(x-tx)+absInt(y-ty) <= 4 {
			mx, my := w/5, h/5
			if mx < 3 {
				mx = 3
			}
			if my < 3 {
				my = 3
			}
			tx = mx + ((seed*29 + tick*17) % max(1, w-2*mx))
			ty = my + ((seed*53 + tick*11) % max(1, h-2*my))
			lastRetarget = tick
		}

		openCardinals := 0
		for i := 0; i < 4; i++ {
			if nb[i] == 0 || nb[i] == 2 {
				openCardinals++
			}
		}
		if energy >= 8 && openCardinals >= 2 {
			fmt.Fprintln(writer, "BURST")
			writer.Flush()
			continue
		}

		nearEdge := x <= 2 || x >= w-3 || y <= 2 || y >= h-3
		if nearEdge || stuckOwn >= 6 {
			d := steerToward(x, y, tx, ty, w, h, nb)
			heading = d % 4
			stuckOwn = 0
			if energy >= 4 {
				fmt.Fprintf(writer, "DASH %s\n", dirs[d])
			} else {
				fmt.Fprintln(writer, dirs[d])
			}
			writer.Flush()
			continue
		}

		// Modified Langton's ant highway rule inside the arena interior.
		ahead := nb[heading]
		switch ahead {
		case 0:
			stuckOwn = 0
			if seed%6 == 0 {
				heading = (heading + 3) % 4
			}
		case 1:
			stuckOwn++
			if seed%2 == 0 {
				heading = (heading + 1) % 4
			} else {
				heading = (heading + 3) % 4
			}
		case 2:
			stuckOwn = 0
		default:
			heading = steerToward(x, y, tx, ty, w, h, nb) % 4
		}

		if nb[heading] == 3 {
			heading = steerToward(x, y, tx, ty, w, h, nb) % 4
		}

		if energy >= 4 && nb[heading] == 2 {
			fmt.Fprintf(writer, "DASH %s\n", dirs[heading])
		} else {
			fmt.Fprintln(writer, dirs[heading])
		}
		writer.Flush()
	}
}
