import sys

DIRS = ("N", "E", "S", "W", "NE", "SE", "SW", "NW")
DELTAS = ((0, -1), (1, 0), (0, 1), (-1, 0), (1, -1), (1, 1), (-1, 1), (-1, -1))


def main() -> None:
    heading = 0
    tx, ty = -1, -1
    last_retarget = -100

    for line in sys.stdin:
        parts = line.split()
        if len(parts) < 11:
            print("STAY", flush=True)
            continue

        tick = int(parts[1])
        x, y, w, h = int(parts[2]), int(parts[3]), int(parts[4]), int(parts[5])
        nb = [int(parts[6]), int(parts[7]), int(parts[8]), int(parts[9])]
        seed = int(parts[10])
        energy = int(parts[11]) if len(parts) >= 12 else 0
        if len(parts) >= 16:
            nb.extend(int(parts[i]) for i in range(12, 16))
        else:
            nb.extend((3, 3, 3, 3))

        # Keep a moving hunt waypoint strictly inside the central arena.
        mx, my = max(3, w // 5), max(3, h // 5)
        if tx < 0 or (tick - last_retarget) >= 28 or (abs(x - tx) + abs(y - ty)) <= 3:
            tx = mx + ((seed * 41 + tick * 19) % max(1, w - 2 * mx))
            ty = my + ((seed * 67 + tick * 23) % max(1, h - 2 * my))
            last_retarget = tick

        open_cardinals = sum(1 for i in range(4) if nb[i] in (0, 2))
        if energy >= 8 and open_cardinals >= 2:
            print("BURST", flush=True)
            continue

        near_edge = x <= 2 or x >= w - 3 or y <= 2 or y >= h - 3
        cur_dist = abs(tx - x) + abs(ty - y)
        best_dir = None
        best_score = -100_000

        for d, (dx, dy) in enumerate(DELTAS):
            if nb[d] == 3:
                continue
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h:
                continue

            score = 0
            if nb[d] == 2:
                score += 68
            elif nb[d] == 0:
                score += 42
            else:
                score += 4

            progress = cur_dist - (abs(tx - nx) + abs(ty - ny))
            score += progress * (44 if near_edge else 26)

            if nx <= 2 or nx >= w - 3 or ny <= 2 or ny >= h - 3:
                score -= 55
            if d == heading:
                score += 8
            score += (seed + d * 13) % 7

            if score > best_score:
                best_score = score
                best_dir = d

        if best_dir is not None:
            heading = best_dir
            if energy >= 4 and (nb[best_dir] == 2 or near_edge or nb[best_dir] == 1):
                print(f"DASH {DIRS[best_dir]}", flush=True)
            else:
                print(DIRS[best_dir], flush=True)
        else:
            print("STAY", flush=True)


if __name__ == "__main__":
    main()
