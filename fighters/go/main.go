package main

import (
	"bufio"
	"fmt"
	"math/rand/v2"
	"os"
	"strconv"
	"strings"
)

// Chess Bishop: strictly diagonal (NE, SE, SW, NW) with billiard wall reflections
func diagName(dx, dy int) string {
	if dx > 0 && dy < 0 {
		return "NE"
	}
	if dx > 0 && dy > 0 {
		return "SE"
	}
	if dx < 0 && dy > 0 {
		return "SW"
	}
	return "NW"
}

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	writer := bufio.NewWriter(os.Stdout)

	dx := 1
	if rand.IntN(2) == 0 {
		dx = -1
	}
	dy := 1
	if rand.IntN(2) == 0 {
		dy = -1
	}

	for scanner.Scan() {
		fields := strings.Fields(scanner.Text())
		if len(fields) < 11 {
			fmt.Fprintln(writer, "STAY")
			writer.Flush()
			continue
		}

		x, _ := strconv.Atoi(fields[2])
		y, _ := strconv.Atoi(fields[3])
		w, _ := strconv.Atoi(fields[4])
		h, _ := strconv.Atoi(fields[5])
		energy := 0
		if len(fields) >= 12 {
			energy, _ = strconv.Atoi(fields[11])
		}

		// Reflect cleanly off canvas walls like a diagonal billiard ball
		if x+dx < 0 || x+dx >= w {
			dx = -dx
		}
		if y+dy < 0 || y+dy >= h {
			dy = -dy
		}

		// Occasional random 90-degree diagonal pivot so it covers both parities and regions
		if rand.IntN(100) < 12 {
			if rand.IntN(2) == 0 && x-dx >= 0 && x-dx < w {
				dx = -dx
			} else if y-dy >= 0 && y-dy < h {
				dy = -dy
			}
		}

		dir := diagName(dx, dy)
		if energy >= 4 && rand.IntN(100) < 35 {
			fmt.Fprintf(writer, "DASH %s\n", dir)
		} else {
			fmt.Fprintln(writer, dir)
		}
		writer.Flush()
	}
}
