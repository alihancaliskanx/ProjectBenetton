import java.io.BufferedReader;
import java.io.InputStreamReader;

public class Main {
    private static final String[] DIRS = {"N", "E", "S", "W", "NE", "SE", "SW", "NW"};
    private static final int[] DX = {0, 1, 0, -1, 1, 1, -1, -1};
    private static final int[] DY = {-1, 0, 1, 0, -1, 1, 1, -1};

    public static void main(String[] args) throws Exception {
        BufferedReader br = new BufferedReader(new InputStreamReader(System.in));
        int heading = 0;
        int tx = -1, ty = -1;
        long lastRetarget = -100;
        String line;

        while ((line = br.readLine()) != null) {
            String[] p = line.trim().split("\\s+");
            if (p.length < 11) {
                System.out.println("STAY");
                System.out.flush();
                continue;
            }

            long tick = Long.parseLong(p[1]);
            int x = Integer.parseInt(p[2]);
            int y = Integer.parseInt(p[3]);
            int w = Integer.parseInt(p[4]);
            int h = Integer.parseInt(p[5]);
            int[] nb = {3, 3, 3, 3, 3, 3, 3, 3};
            for (int i = 0; i < 4; i++) nb[i] = Integer.parseInt(p[6 + i]);
            int seed = Integer.parseInt(p[10]);
            int energy = p.length >= 12 ? Integer.parseInt(p[11]) : 0;
            if (p.length >= 16) {
                for (int i = 0; i < 4; i++) nb[4 + i] = Integer.parseInt(p[12 + i]);
            }

            int mx = Math.max(3, w / 5);
            int my = Math.max(3, h / 5);
            if (tx < 0 || tick - lastRetarget >= 34 || Math.abs(x - tx) + Math.abs(y - ty) <= 3) {
                tx = mx + (int) ((seed * 43L + tick * 17L) % Math.max(1, w - 2 * mx));
                ty = my + (int) ((seed * 61L + tick * 29L) % Math.max(1, h - 2 * my));
                lastRetarget = tick;
            }

            int openCard = 0;
            for (int i = 0; i < 4; i++) {
                if (nb[i] == 0 || nb[i] == 2) openCard++;
            }
            // Fortress builder prioritizes frequent BURST stamps.
            if (energy >= 8 && openCard >= 1) {
                System.out.println("BURST");
                System.out.flush();
                continue;
            }

            boolean nearEdge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3;
            int curDist = Math.abs(tx - x) + Math.abs(ty - y);
            int bestD = -1;
            int bestScore = Integer.MIN_VALUE;

            for (int d = 0; d < 8; d++) {
                if (nb[d] == 3) continue;
                int nx = x + DX[d];
                int ny = y + DY[d];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

                int score = (d < 4 ? 12 : 0);
                if (nb[d] == 0) score += 52;
                else if (nb[d] == 2) score += 48;
                else score += 6;

                int progress = curDist - (Math.abs(tx - nx) + Math.abs(ty - ny));
                score += progress * (nearEdge ? 42 : 22);
                if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) score -= 55;
                if (d == heading) score += 8;
                score += (seed + d * 19) % 7;

                if (score > bestScore) {
                    bestScore = score;
                    bestD = d;
                }
            }

            if (bestD >= 0) {
                heading = bestD;
                if (energy >= 4 && nearEdge) {
                    System.out.println("DASH " + DIRS[bestD]);
                } else {
                    System.out.println(DIRS[bestD]);
                }
            } else {
                System.out.println("STAY");
            }
            System.out.flush();
        }
    }
}
