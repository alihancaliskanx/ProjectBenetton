#include <cmath>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>

int main() {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);

    static constexpr const char *DIRS[8] = {"N", "E", "S", "W", "NE", "SE", "SW", "NW"};
    static constexpr int DX[8] = {0, 1, 0, -1, 1, 1, -1, -1};
    static constexpr int DY[8] = {-1, 0, 1, 0, -1, 1, 1, -1};

    int heading = 4; // NE diagonal striker
    int tx = -1, ty = -1;
    long last_retarget = -100;
    std::string line;

    while (std::getline(std::cin, line)) {
        std::istringstream iss(line);
        std::string tag;
        long tick = 0;
        int x = 0, y = 0, w = 96, h = 64;
        int nb[8] = {3, 3, 3, 3, 3, 3, 3, 3};
        unsigned int seed = 0;
        int energy = 0;

        if (!(iss >> tag >> tick >> x >> y >> w >> h >> nb[0] >> nb[1] >> nb[2] >> nb[3] >> seed)) {
            std::cout << "STAY\n" << std::flush;
            continue;
        }
        iss >> energy >> nb[4] >> nb[5] >> nb[6] >> nb[7];

        int mx = std::max(3, w / 5);
        int my = std::max(3, h / 5);
        if (tx < 0 || tick - last_retarget >= 26 || std::abs(x - tx) + std::abs(y - ty) <= 3) {
            tx = mx + static_cast<int>((seed * 31u + static_cast<unsigned int>(tick) * 19u) % std::max(1, w - 2 * mx));
            ty = my + static_cast<int>((seed * 59u + static_cast<unsigned int>(tick) * 23u) % std::max(1, h - 2 * my));
            last_retarget = tick;
        }

        int open_card = 0;
        for (int i = 0; i < 4; ++i) {
            if (nb[i] == 0 || nb[i] == 2) ++open_card;
        }
        if (energy >= 8 && open_card >= 2) {
            std::cout << "BURST\n" << std::flush;
            continue;
        }

        bool near_edge = (x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3);
        int cur_dist = std::abs(tx - x) + std::abs(ty - y);
        int best_d = -1;
        int best_score = -100000;

        for (int d = 0; d < 8; ++d) {
            if (nb[d] == 3) continue;
            int nx = x + DX[d];
            int ny = y + DY[d];
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

            int score = (d >= 4 ? 18 : 0); // Prefer bold diagonal strikes
            if (nb[d] == 2) score += 62;
            else if (nb[d] == 0) score += 44;
            else score += 6;

            int progress = cur_dist - (std::abs(tx - nx) + std::abs(ty - ny));
            score += progress * (near_edge ? 42 : 24);
            if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) score -= 55;
            if (d == heading) score += 12;
            score += static_cast<int>((seed + d * 11u) % 7u);

            if (score > best_score) {
                best_score = score;
                best_d = d;
            }
        }

        if (best_d >= 0) {
            heading = best_d;
            if (energy >= 4 && (nb[best_d] == 2 || near_edge)) {
                std::cout << "DASH " << DIRS[best_d] << '\n' << std::flush;
            } else {
                std::cout << DIRS[best_d] << '\n' << std::flush;
            }
        } else {
            std::cout << "STAY\n" << std::flush;
        }
    }
    return 0;
}
