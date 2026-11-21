using System;

class Program {
    static readonly string[] Dirs = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" };
    static readonly int[] ProtoIdx = { 0, 4, 1, 5, 2, 6, 3, 7 };

    static void Main() {
        Random rng = new Random(Guid.NewGuid().GetHashCode());
        int heading = rng.Next(8);
        string line;

        while ((line = Console.ReadLine()) != null) {
            string[] p = line.Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (p.Length < 11) {
                Console.WriteLine("STAY");
                Console.Out.Flush();
                continue;
            }

            int[] raw = { 3, 3, 3, 3, 3, 3, 3, 3 };
            for (int i = 0; i < 4; i++) raw[i] = int.Parse(p[6 + i]);
            if (p.Length >= 16) {
                for (int i = 0; i < 4; i++) raw[4 + i] = int.Parse(p[12 + i]);
            }
            int energy = p.Length >= 12 ? int.Parse(p[11]) : 0;

            int openCard = 0;
            for (int i = 0; i < 4; i++) if (raw[i] == 0 || raw[i] == 2) openCard++;
            if (energy >= 8 && openCard >= 2 && rng.Next(100) < 40) {
                Console.WriteLine("BURST");
                Console.Out.Flush();
                continue;
            }

            int[] weights = new int[8];
            int total = 0;
            for (int d = 0; d < 8; d++) {
                int cell = raw[ProtoIdx[d]];
                if (cell == 3) continue;
                int wt = cell == 2 ? 32 : (cell == 0 ? 25 : 9);
                if (d % 2 == 1) wt += 8;
                int diff = (d - heading + 8) % 8;
                if (diff == 0) wt += 30;
                else if (diff == 1 || diff == 7) wt += 14;
                weights[d] = wt;
                total += wt;
            }

            if (total <= 0) {
                Console.WriteLine("STAY");
                Console.Out.Flush();
                continue;
            }

            int pick = rng.Next(total);
            int chosen = 0;
            for (int d = 0; d < 8; d++) {
                if (pick < weights[d]) {
                    chosen = d;
                    break;
                }
                pick -= weights[d];
            }

            heading = chosen;
            int cellVal = raw[ProtoIdx[chosen]];
            if (energy >= 4 && ((cellVal == 2 && rng.Next(100) < 55) || rng.Next(100) < 24)) {
                Console.WriteLine("DASH " + Dirs[chosen]);
            } else {
                Console.WriteLine(Dirs[chosen]);
            }
            Console.Out.Flush();
        }
    }
}
