package main

import (
	"bufio"
	"fmt"
	"math/rand/v2"
	"os"
	"strconv"
	"strings"
)

var dirs = [8]string{"N", "NE", "E", "SE", "S", "SW", "W", "NW"}
var protoIdx = [8]int{0, 4, 1, 5, 2, 6, 3, 7}

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	writer := bufio.NewWriter(os.Stdout)
	heading := rand.IntN(8)

	for scanner.Scan() {
		fields := strings.Fields(scanner.Text())
		if len(fields) < 11 {
			fmt.Fprintln(writer, "STAY")
			writer.Flush()
			continue
		}

		raw := [8]int{3, 3, 3, 3, 3, 3, 3, 3}
		for i := 0; i < 4; i++ {
			if v, err := strconv.Atoi(fields[6+i]); err == nil {
				raw[i] = v
			}
		}
		if len(fields) >= 16 {
			for i := 0; i < 4; i++ {
				if v, err := strconv.Atoi(fields[12+i]); err == nil {
					raw[4+i] = v
				}
			}
		}
		energy := 0
		if len(fields) >= 12 {
			energy, _ = strconv.Atoi(fields[11])
		}

		openCard := 0
		for i := 0; i < 4; i++ {
			if raw[i] == 0 || raw[i] == 2 {
				openCard++
			}
		}
		if energy >= 8 && openCard >= 2 && rand.IntN(100) < 38 {
			fmt.Fprintln(writer, "BURST")
			writer.Flush()
			continue
		}

		var weights [8]int
		total := 0
		for d := 0; d < 8; d++ {
			cell := raw[protoIdx[d]]
			if cell == 3 {
				continue
			}
			wt := 9
			if cell == 2 {
				wt = 30
			} else if cell == 0 {
				wt = 25
			}
			diff := (d - heading + 8) % 8
			if diff == 0 {
				wt += 34
			} else if diff == 1 || diff == 7 {
				wt += 14
			}
			weights[d] = wt
			total += wt
		}

		if total <= 0 {
			fmt.Fprintln(writer, "STAY")
			writer.Flush()
			continue
		}

		pick := rand.IntN(total)
		chosen := 0
		for d := 0; d < 8; d++ {
			if pick < weights[d] {
				chosen = d
				break
			}
			pick -= weights[d]
		}

		heading = chosen
		cell := raw[protoIdx[chosen]]
		if energy >= 4 && ((cell == 2 && rand.IntN(100) < 50) || rand.IntN(100) < 22) {
			fmt.Fprintf(writer, "DASH %s\n", dirs[chosen])
		} else {
			fmt.Fprintln(writer, dirs[chosen])
		}
		writer.Flush()
	}
}
