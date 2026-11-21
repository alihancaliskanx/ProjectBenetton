#include <iostream>
#include <random>
#include <sstream>
#include <string>
#include <vector>

// Chess Knight: strictly L-shaped jumps (JUMP +/-2 +/-1 or +/-1 +/-2)
int main() {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);

    static constexpr int KX[8] = {2, 2, -2, -2, 1, 1, -1, -1};
    static constexpr int KY[8] = {1, -1, 1, -1, 2, -2, 2, -2};

    std::random_device rd;
    std::mt19937 rng(rd());
    std::uniform_int_distribution<int> pct(0, 99);

    int last_move = std::uniform_int_distribution<int>(0, 7)(rng);
    std::string line;

    while (std::getline(std::cin, line)) {
        std::istringstream iss(line);
        std::string tag;
        long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int n = 3, e = 3, s = 3, wd = 3;
        unsigned int seed = 0;
        int energy = 0;

        if (!(iss >> tag >> tick >> x >> y >> w >> h >> n >> e >> s >> wd >> seed)) {
            std::cout << "STAY\n" << std::flush;
            continue;
        }
        iss >> energy;

        if (energy >= 8 && pct(rng) < 30) {
            std::cout << "BURST\n" << std::flush;
            continue;
        }

        std::vector<int> valid;
        valid.reserve(8);
        for (int k = 0; k < 8; ++k) {
            int nx = x + KX[k];
            int ny = y + KY[k];
            if (nx >= 0 && ny >= 0 && nx < w && ny < h) {
                // Avoid immediate exact reverse jump when alternatives exist
                if (KX[k] == -KX[last_move] && KY[k] == -KY[last_move]) continue;
                valid.push_back(k);
            }
        }
        if (valid.empty()) {
            for (int k = 0; k < 8; ++k) {
                int nx = x + KX[k];
                int ny = y + KY[k];
                if (nx >= 0 && ny >= 0 && nx < w && ny < h) valid.push_back(k);
            }
        }

        if (valid.empty()) {
            std::cout << "STAY\n" << std::flush;
            continue;
        }

        int pick = valid[std::uniform_int_distribution<int>(0, static_cast<int>(valid.size()) - 1)(rng)];
        last_move = pick;
        std::cout << "JUMP " << KX[pick] << ' ' << KY[pick] << '\n' << std::flush;
    }
    return 0;
}
