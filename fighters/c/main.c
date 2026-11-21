#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

/* Chess Rook: strictly cardinal (N, E, S, W) with crisp 90-degree left/right turns */
static const char *DIRS[4] = {"N", "E", "S", "W"};

int main(void) {
    srand((unsigned int)(time(NULL) ^ ((unsigned int)getpid() * 2654435761u)));

    char line[256];
    int heading = rand() % 4;
    int run_left = 4 + (rand() % 7);

    while (fgets(line, sizeof(line), stdin) != NULL) {
        unsigned long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int nb[4] = {3, 3, 3, 3};
        unsigned int seed = 0;
        int energy = 0;

        if (sscanf(line, "T %lu %d %d %d %d %d %d %d %d %u %d",
                   &tick, &x, &y, &w, &h,
                   &nb[0], &nb[1], &nb[2], &nb[3], &seed, &energy) < 10) {
            puts("STAY");
            fflush(stdout);
            continue;
        }

        /* Turn 90 degrees left or right on wall hit or when straight corridor finishes */
        if (nb[heading] == 3 || run_left <= 0) {
            int right = (heading + 1) % 4;
            int left = (heading + 3) % 4;
            int first = (rand() % 2 == 0) ? right : left;
            int second = (first == right) ? left : right;

            if (nb[first] != 3 && (nb[first] == 2 || nb[second] == 3 || rand() % 100 < 65)) {
                heading = first;
            } else if (nb[second] != 3) {
                heading = second;
            } else if (nb[heading] == 3) {
                heading = (heading + 2) % 4;
            }
            run_left = 4 + (rand() % 7);
        }

        run_left--;
        if (energy >= 4 && nb[heading] != 3 && (rand() % 100) < 35) {
            printf("DASH %s\n", DIRS[heading]);
        } else {
            puts(DIRS[heading]);
        }
        fflush(stdout);
    }

    return 0;
}
