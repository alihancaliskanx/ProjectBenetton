#include <iostream>
#include <random>
#include <sstream>
#include <string>

int main() {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);

    static constexpr const char *DIRS[8] = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"};
    static constexpr int PROTO_IDX[8] = {0, 4, 1, 5, 2, 6, 3, 7};

    std::random_device rd;
    std::mt19937 rng(rd());
    std::uniform_int_distribution<int> pct(0, 99);

    int heading = std::uniform_int_distribution<int>(0, 7)(rng);
    std::string line;

    while (std::getline(std::cin, line)) {
        std::istringstream iss(line);
        std::string tag;
        long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int raw[8] = {3, 3, 3, 3, 3, 3, 3, 3};
        unsigned int seed = 0;
        int energy = 0;

        if (!(iss >> tag >> tick >> x >> y >> w >> h >> raw[0] >> raw[1] >> raw[2] >> raw[3] >> seed)) {
            std::cout << "STAY\n" << std::flush;
            continue;
        }
        iss >> energy >> raw[4] >> raw[5] >> raw[6] >> raw[7];

        int open_card = 0;
        for (int i = 0; i < 4; ++i) {
            if (raw[i] == 0 || raw[i] == 2) ++open_card;
        }
        if (energy >= 8 && open_card >= 2 && pct(rng) < 42) {
            std::cout << "BURST\n" << std::flush;
            continue;
        }

        int weights[8];
        int total = 0;
        for (int d = 0; d < 8; ++d) {
            int cell = raw[PROTO_IDX[d]];
            if (cell == 3) {
                weights[d] = 0;
                continue;
            }
            int wt = (cell == 2) ? 32 : ((cell == 0) ? 24 : 9);
            if (d % 2 == 1) wt += 10; // Slight diagonal flair
            int diff = (d - heading + 8) % 8;
            if (diff == 0) wt += 30;
            else if (diff == 1 || diff == 7) wt += 14;
            weights[d] = wt;
            total += wt;
        }

        if (total <= 0) {
            std::cout << "STAY\n" << std::flush;
            continue;
        }

        int pick = std::uniform_int_distribution<int>(0, total - 1)(rng);
        int chosen = 0;
        for (int d = 0; d < 8; ++d) {
            if (pick < weights[d]) {
                chosen = d;
                break;
            }
            pick -= weights[d];
        }

        heading = chosen;
        int cell = raw[PROTO_IDX[chosen]];
        if (energy >= 4 && ((cell == 2 && pct(rng) < 55) || pct(rng) < 22)) {
            std::cout << "DASH " << DIRS[chosen] << '\n' << std::flush;
        } else {
            std::cout << DIRS[chosen] << '\n' << std::flush;
        }
    }
    return 0;
}
