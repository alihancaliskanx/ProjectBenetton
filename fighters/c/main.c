#include <stdio.h>
#include <stdlib.h>

static const char *DIRS[8] = {"N", "E", "S", "W", "NE", "SE", "SW", "NW"};
static const int DX[8] = {0, 1, 0, -1, 1, 1, -1, -1};
static const int DY[8] = {-1, 0, 1, 0, -1, 1, 1, -1};

int main(void) {
    char line[256];
    int heading = 2;
    int tx = -1, ty = -1;
    unsigned long last_retarget = 0;

    while (fgets(line, sizeof(line), stdin) != NULL) {
        unsigned long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int nb[8] = {3, 3, 3, 3, 3, 3, 3, 3};
        unsigned int seed = 0;
        int energy = 0;

        int parsed = sscanf(line,
            "T %lu %d %d %d %d %d %d %d %d %u %d %d %d %d %d",
            &tick, &x, &y, &w, &h,
            &nb[0], &nb[1], &nb[2], &nb[3], &seed,
            &energy, &nb[4], &nb[5], &nb[6], &nb[7]);
        if (parsed < 10) {
            puts("STAY");
            fflush(stdout);
            continue;
        }

        int margin_x = w / 6;
        int margin_y = h / 6;
        if (margin_x < 3) margin_x = 3;
        if (margin_y < 3) margin_y = 3;

        if (tx < 0 || tick - last_retarget >= 32 || (abs(x - tx) + abs(y - ty) <= 3)) {
            int span_x = w - 2 * margin_x;
            int span_y = h - 2 * margin_y;
            if (span_x < 1) span_x = 1;
            if (span_y < 1) span_y = 1;
            tx = margin_x + (int)((seed * 37u + (unsigned int)tick * 13u) % (unsigned int)span_x);
            ty = margin_y + (int)((seed * 71u + (unsigned int)tick * 29u) % (unsigned int)span_y);
            last_retarget = tick;
        }

        /* Trigger BURST when charged and surrounded by enemy or empty cells */
        int open_cardinals = 0;
        for (int i = 0; i < 4; i++) {
            if (nb[i] == 0 || nb[i] == 2) open_cardinals++;
        }
        if (energy >= 8 && open_cardinals >= 2) {
            puts("BURST");
            fflush(stdout);
            continue;
        }

        int near_edge = (x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3);
        int cur_dist = abs(tx - x) + abs(ty - y);
        int best_dir = -1;
        int best_score = -100000;

        for (int d = 0; d < 8; d++) {
            if (nb[d] == 3) continue;
            int nx = x + DX[d];
            int ny = y + DY[d];
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

            int score = 0;
            if (nb[d] == 2) score += 58;
            else if (nb[d] == 0) score += 46;
            else score += 8;

            int next_dist = abs(tx - nx) + abs(ty - ny);
            int progress = cur_dist - next_dist;
            score += progress * (near_edge ? 40 : 22);

            if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) {
                score -= 55;
            }
            if (d == heading) score += 10;
            score += (int)((seed + (unsigned int)d * 17u) % 7u);

            if (score > best_score) {
                best_score = score;
                best_dir = d;
            }
        }

        if (best_dir >= 0) {
            heading = best_dir;
            if (energy >= 4 && (nb[best_dir] == 2 || near_edge || nb[best_dir] == 1)) {
                printf("DASH %s\n", DIRS[best_dir]);
            } else {
                puts(DIRS[best_dir]);
            }
        } else {
            puts("STAY");
        }
        fflush(stdout);
    }

    return 0;
}
