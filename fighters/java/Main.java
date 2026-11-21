import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.concurrent.ThreadLocalRandom;

public class Main {
    private static final String[] DIRS = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"};
    private static final int[] PROTO_IDX = {0, 4, 1, 5, 2, 6, 3, 7};

    public static void main(String[] args) throws Exception {
        BufferedReader br = new BufferedReader(new InputStreamReader(System.in));
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        int heading = rng.nextInt(8);
        String line;

        while ((line = br.readLine()) != null) {
            String[] p = line.trim().split("\\s+");
            if (p.length < 11) {
                System.out.println("STAY");
                System.out.flush();
                continue;
            }

            int[] raw = {3, 3, 3, 3, 3, 3, 3, 3};
            for (int i = 0; i < 4; i++) raw[i] = Integer.parseInt(p[6 + i]);
            if (p.length >= 16) {
                for (int i = 0; i < 4; i++) raw[4 + i] = Integer.parseInt(p[12 + i]);
            }
            int energy = p.length >= 12 ? Integer.parseInt(p[11]) : 0;

            int openCard = 0;
            for (int i = 0; i < 4; i++) {
                if (raw[i] == 0 || raw[i] == 2) openCard++;
            }
            if (energy >= 8 && openCard >= 1 && rng.nextInt(100) < 48) {
                System.out.println("BURST");
                System.out.flush();
                continue;
            }

            int[] weights = new int[8];
            int total = 0;
            for (int d = 0; d < 8; d++) {
                int cell = raw[PROTO_IDX[d]];
                if (cell == 3) continue;
                int wt = cell == 2 ? 30 : (cell == 0 ? 26 : 9);
                int diff = (d - heading + 8) % 8;
                if (diff == 0) wt += 28;
                else if (diff == 1 || diff == 7) wt += 14;
                weights[d] = wt;
                total += wt;
            }

            if (total <= 0) {
                System.out.println("STAY");
                System.out.flush();
                continue;
            }

            int pick = rng.nextInt(total);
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
            if (energy >= 4 && ((cell == 2 && rng.nextInt(100) < 45) || rng.nextInt(100) < 20)) {
                System.out.println("DASH " + DIRS[chosen]);
            } else {
                System.out.println(DIRS[chosen]);
            }
            System.out.flush();
        }
    }
}
