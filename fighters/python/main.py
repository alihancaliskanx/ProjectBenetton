import random
import sys

DIRS = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
PROTO_IDX = (0, 4, 1, 5, 2, 6, 3, 7)


def main() -> None:
    rng = random.Random()
    heading = rng.randrange(8)

    for line in sys.stdin:
        parts = line.split()
        if len(parts) < 11:
            print("STAY", flush=True)
            continue

        raw = [int(parts[6]), int(parts[7]), int(parts[8]), int(parts[9])]
        if len(parts) >= 16:
            raw.extend(int(parts[i]) for i in range(12, 16))
        else:
            raw.extend((3, 3, 3, 3))
        energy = int(parts[11]) if len(parts) >= 12 else 0

        open_card = sum(1 for i in range(4) if raw[i] in (0, 2))
        if energy >= 8 and open_card >= 2 and rng.random() < 0.42:
            print("BURST", flush=True)
            continue

        candidates = []
        weights = []
        for d in range(8):
            cell = raw[PROTO_IDX[d]]
            if cell == 3:
                continue
            wt = 34 if cell == 2 else (24 if cell == 0 else 9)
            diff = (d - heading) % 8
            if diff == 0:
                wt += 30
            elif diff in (1, 7):
                wt += 14
            candidates.append(d)
            weights.append(wt)

        if not candidates:
            print("STAY", flush=True)
            continue

        chosen = rng.choices(candidates, weights=weights, k=1)[0]
        heading = chosen
        cell = raw[PROTO_IDX[chosen]]
        if energy >= 4 and ((cell == 2 and rng.random() < 0.52) or rng.random() < 0.22):
            print(f"DASH {DIRS[chosen]}", flush=True)
        else:
            print(DIRS[chosen], flush=True)


if __name__ == "__main__":
    main()
