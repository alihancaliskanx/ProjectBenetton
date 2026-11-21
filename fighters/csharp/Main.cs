using System;

class Program {
    static readonly string[] Dirs = { "N", "E", "S", "W", "NE", "SE", "SW", "NW" };
    static readonly int[] Dx = { 0, 1, 0, -1, 1, 1, -1, -1 };
    static readonly int[] Dy = { -1, 0, 1, 0, -1, 1, 1, -1 };

    static void Main() {
        int heading = 5;
        int tx = -1, ty = -1;
        long lastRetarget = -100;
        string line;

        while ((line = Console.ReadLine()) != null) {
            string[] p = line.Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (p.Length < 11) {
                Console.WriteLine("STAY");
                Console.Out.Flush();
                continue;
            }

            long tick = long.Parse(p[1]);
            int x = int.Parse(p[2]);
            int y = int.Parse(p[3]);
            int w = int.Parse(p[4]);
            int h = int.Parse(p[5]);
            int[] nb = { 3, 3, 3, 3, 3, 3, 3, 3 };
            for (int i = 0; i < 4; i++) nb[i] = int.Parse(p[6 + i]);
            int seed = int.Parse(p[10]);
            int energy = p.Length >= 12 ? int.Parse(p[11]) : 0;
            if (p.Length >= 16) {
                for (int i = 0; i < 4; i++) nb[4 + i] = int.Parse(p[12 + i]);
            }

            int mx = Math.Max(3, w / 5);
            int my = Math.Max(3, h / 5);
            if (tx < 0 || tick - lastRetarget >= 30 || Math.Abs(x - tx) + Math.Abs(y - ty) <= 3) {
                tx = mx + (int)((seed * 47L + tick * 23L) % Math.Max(1, w - 2 * mx));
                ty = my + (int)((seed * 73L + tick * 13L) % Math.Max(1, h - 2 * my));
                lastRetarget = tick;
            }

            int openCard = 0;
            for (int i = 0; i < 4; i++) if (nb[i] == 0 || nb[i] == 2) openCard++;
            if (energy >= 8 && openCard >= 2) {
                Console.WriteLine("BURST");
                Console.Out.Flush();
                continue;
            }

            bool nearEdge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3;
            int curDist = Math.Abs(tx - x) + Math.Abs(ty - y);
            int bestD = -1;
            int bestScore = int.MinValue;

            for (int d = 0; d < 8; d++) {
                if (nb[d] == 3) continue;
                int nx = x + Dx[d];
                int ny = y + Dy[d];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

                int score = (d >= 4 ? 16 : 0);
                if (nb[d] == 2) score += 58;
                else if (nb[d] == 0) score += 50;
                else score += 5;

                int progress = curDist - (Math.Abs(tx - nx) + Math.Abs(ty - ny));
                score += progress * (nearEdge ? 44 : 24);
                if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) score -= 55;
                if (d == heading) score += 14;
                score += (seed + d * 29) % 7;

                if (score > bestScore) {
                    bestScore = score;
                    bestD = d;
                }
            }

            if (bestD >= 0) {
                heading = bestD;
                if (energy >= 4 && (nb[bestD] == 0 || nb[bestD] == 2 || nearEdge)) {
                    Console.WriteLine("DASH " + Dirs[bestD]);
                } else {
                    Console.WriteLine(Dirs[bestD]);
                }
            } else {
                Console.WriteLine("STAY");
            }
            Console.Out.Flush();
        }
    }
}
