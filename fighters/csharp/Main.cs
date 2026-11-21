using System;

// Sawtooth Zigzag: alternates paired diagonals in sharp waves across the board
class Program {
    static string Diag(int dx, int dy) {
        if (dx > 0 && dy < 0) return "NE";
        if (dx > 0 && dy > 0) return "SE";
        if (dx < 0 && dy > 0) return "SW";
        return "NW";
    }

    static void Main() {
        Random rng = new Random(Guid.NewGuid().GetHashCode());
        int mainX = rng.Next(2) == 0 ? 1 : -1;
        int zigY = rng.Next(2) == 0 ? 1 : -1;
        int toothLen = 2 + rng.Next(3);
        int stepInTooth = 0;
        string line;

        while ((line = Console.ReadLine()) != null) {
            string[] p = line.Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (p.Length < 11) {
                Console.WriteLine("STAY");
                Console.Out.Flush();
                continue;
            }

            int x = int.Parse(p[2]);
            int y = int.Parse(p[3]);
            int w = int.Parse(p[4]);
            int h = int.Parse(p[5]);
            int energy = p.Length >= 12 ? int.Parse(p[11]) : 0;

            if (stepInTooth >= toothLen) {
                zigY = -zigY;
                stepInTooth = 0;
                toothLen = 2 + rng.Next(3);
                if (rng.Next(100) < 10) mainX = -mainX;
            }

            if (x + mainX < 0 || x + mainX >= w) mainX = -mainX;
            if (y + zigY < 0 || y + zigY >= h) zigY = -zigY;

            stepInTooth++;
            string dir = Diag(mainX, zigY);
            if (energy >= 4 && rng.Next(100) < 25) {
                Console.WriteLine("DASH " + dir);
            } else {
                Console.WriteLine(dir);
            }
            Console.Out.Flush();
        }
    }
}
