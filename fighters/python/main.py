import random
import sys

# Teleporter: blinks to random coordinates across the entire canvas via WARP
DIRS = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
PROTO_IDX = (0, 4, 1, 5, 2, 6, 3, 7)


def main() -> None:
    rng = random.Random()
    local_steps = 0

    for line in sys.stdin:
        parts = line.split()
        if len(parts) < 11:
            print("STAY", flush=True)
            continue

        w, h = int(parts[4]), int(parts[5])
        raw = [int(parts[6]), int(parts[7]), int(parts[8]), int(parts[9])]
        if len(parts) >= 16:
            raw.extend(int(parts[i]) for i in range(12, 16))
        else:
            raw.extend((3, 3, 3, 3))
        energy = int(parts[11]) if len(parts) >= 12 else 0

        if local_steps <= 0:
            # Teleport to a completely random coordinate anywhere on the canvas
            wx = rng.randrange(w)
            wy = rng.randrange(h)
            local_steps = rng.randint(1, 3)
            print(f"WARP {wx} {wy}", flush=True)
            continue

        local_steps -= 1
        if energy >= 8:
            print("BURST", flush=True)
            continue

        valid = [d for d in range(8) if raw[PROTO_IDX[d]] != 3]
        if valid:
            chosen = rng.choice(valid)
            print(DIRS[chosen], flush=True)
        else:
            print("STAY", flush=True)


if __name__ == "__main__":
    main()
