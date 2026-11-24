import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.concurrent.ThreadLocalRandom;

// Block Stamper: paints tight 2x2 squares then shifts to stamp the next brick
public class Main {
    private static final String[] BOX_CYCLE = {"E", "S", "W", "N"};
    private static final String[] CARD = {"N", "E", "S", "W"};

    public static void main(String[] args) throws Exception {
        BufferedReader br = new BufferedReader(new InputStreamReader(System.in));
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        int phase = 0; // 0..3 = stamp 2x2 box, 4..5 = shift 2 cells to next tile
        int shiftDir = rng.nextInt(4);
        String line;

        while ((line = br.readLine()) != null) {
            String[] p = line.trim().split("\\s+");
            if (p.length < 11) {
                System.out.println("STAY");
                System.out.flush();
                continue;
            }

            int[] nb = {
                Integer.parseInt(p[6]),
                Integer.parseInt(p[7]),
                Integer.parseInt(p[8]),
                Integer.parseInt(p[9])
            };
            int energy = p.length >= 12 ? Integer.parseInt(p[11]) : 0;

            if (energy >= 8 && phase == 0) {
                System.out.println("BURST");
                System.out.flush();
                continue;
            }

            String cmd;
            if (phase < 4) {
                int dirIdx = (phase == 0) ? 1 : (phase == 1 ? 2 : (phase == 2 ? 3 : 0));
                if (nb[dirIdx] == 3) {
                    // Wall blocks box stamp -> shift away into an open cardinal direction
                    phase = 4;
                    shiftDir = pickOpen(nb, rng);
                    cmd = CARD[shiftDir];
                } else {
                    cmd = BOX_CYCLE[phase];
                    phase++;
                }
            } else {
                if (nb[shiftDir] == 3) {
                    shiftDir = pickOpen(nb, rng);
                }
                cmd = (energy >= 4 && phase == 4) ? ("DASH " + CARD[shiftDir]) : CARD[shiftDir];
                phase++;
                if (phase >= 7) {
                    phase = 0;
                    shiftDir = pickOpen(nb, rng);
                }
            }

            System.out.println(cmd);
            System.out.flush();
        }
    }

    private static int pickOpen(int[] nb, ThreadLocalRandom rng) {
        int start = rng.nextInt(4);
        for (int i = 0; i < 4; i++) {
            int d = (start + i) % 4;
            if (nb[d] != 3) return d;
        }
        return 0;
    }
}
