#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

/* Clockwise compass order: N, NE, E, SE, S, SW, W, NW */
static const char *DIRS[8] = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"};
static const int PROTO_IDX[8] = {0, 4, 1, 5, 2, 6, 3, 7};

int main(void) {
    srand((unsigned int)(time(NULL) ^ ((unsigned int)getpid() * 2654435761u)));

    char line[256];
    int heading = rand() % 8;

    while (fgets(line, sizeof(line), stdin) != NULL) {
        unsigned long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int raw[8] = {3, 3, 3, 3, 3, 3, 3, 3};
        unsigned int seed = 0;
        int energy = 0;

        int parsed = sscanf(line,
            "T %lu %d %d %d %d %d %d %d %d %u %d %d %d %d %d",
            &tick, &x, &y, &w, &h,
            &raw[0], &raw[1], &raw[2], &raw[3], &seed,
            &energy, &raw[4], &raw[5], &raw[6], &raw[7]);
        if (parsed < 10) {
            puts("STAY");
            fflush(stdout);
            continue;
        }

        int open_card = 0;
        for (int i = 0; i < 4; i++) {
            if (raw[i] == 0 || raw[i] == 2) open_card++;
        }
        if (energy >= 8 && open_card >= 2 && (rand() % 100) < 40) {
            puts("BURST");
            fflush(stdout);
            continue;
        }

        int weights[8];
        int total = 0;
        for (int d = 0; d < 8; d++) {
            int cell = raw[PROTO_IDX[d]];
            if (cell == 3) {
                weights[d] = 0;
                continue;
            }
            int wt = (cell == 2) ? 30 : ((cell == 0) ? 24 : 9);
            int diff = (d - heading + 8) % 8;
            if (diff == 0) wt += 32;
            else if (diff == 1 || diff == 7) wt += 14;
            weights[d] = wt;
            total += wt;
        }

        if (total <= 0) {
            puts("STAY");
            fflush(stdout);
            continue;
        }

        int pick = rand() % total;
        int chosen = 0;
        for (int d = 0; d < 8; d++) {
            if (pick < weights[d]) {
                chosen = d;
                break;
            }
            pick -= weights[d];
        }

        heading = chosen;
        int cell = raw[PROTO_IDX[chosen]];
        if (energy >= 4 && ((cell == 2 && (rand() % 100) < 50) || (rand() % 100) < 20)) {
            printf("DASH %s\n", DIRS[chosen]);
        } else {
            puts(DIRS[chosen]);
        }
        fflush(stdout);
    }

    return 0;
}
