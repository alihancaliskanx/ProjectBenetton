const readline = require("readline");

const DIRS = ["N", "E", "S", "W", "NE", "SE", "SW", "NW"];
const DX = [0, 1, 0, -1, 1, 1, -1, -1];
const DY = [-1, 0, 1, 0, -1, 1, 1, -1];

let heading = 1;
let tx = -1;
let ty = -1;
let lastRetarget = -100;

const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });

rl.on("line", (line) => {
  const p = line.trim().split(/\s+/);
  if (p.length < 11) {
    process.stdout.write("STAY\n");
    return;
  }

  const tick = Number(p[1]);
  const x = Number(p[2]);
  const y = Number(p[3]);
  const w = Number(p[4]);
  const h = Number(p[5]);
  const nb = [
    Number(p[6]), Number(p[7]), Number(p[8]), Number(p[9]),
    p.length >= 16 ? Number(p[12]) : 3,
    p.length >= 16 ? Number(p[13]) : 3,
    p.length >= 16 ? Number(p[14]) : 3,
    p.length >= 16 ? Number(p[15]) : 3,
  ];
  const seed = Number(p[10]);
  const energy = p.length >= 12 ? Number(p[11]) : 0;

  const mx = Math.max(3, Math.floor(w / 5));
  const my = Math.max(3, Math.floor(h / 5));
  if (tx < 0 || tick - lastRetarget >= 25 || Math.abs(x - tx) + Math.abs(y - ty) <= 3) {
    tx = mx + ((seed * 53 + tick * 29) % Math.max(1, w - 2 * mx));
    ty = my + ((seed * 79 + tick * 17) % Math.max(1, h - 2 * my));
    lastRetarget = tick;
  }

  const openCard = nb.slice(0, 4).filter((v) => v === 0 || v === 2).length;
  if (energy >= 8 && openCard >= 2) {
    process.stdout.write("BURST\n");
    return;
  }

  const nearEdge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3;
  const curDist = Math.abs(tx - x) + Math.abs(ty - y);
  let bestD = -1;
  let bestScore = -1e9;

  for (let d = 0; d < 8; d++) {
    if (nb[d] === 3) continue;
    const nx = x + DX[d];
    const ny = y + DY[d];
    if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

    let score = nb[d] === 2 ? 66 : nb[d] === 0 ? 44 : 4;
    score += (curDist - (Math.abs(tx - nx) + Math.abs(ty - ny))) * (nearEdge ? 44 : 24);
    if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) score -= 55;
    if (d === heading) score += 10;
    score += (seed + d * 23) % 7;

    if (score > bestScore) {
      bestScore = score;
      bestD = d;
    }
  }

  if (bestD >= 0) {
    heading = bestD;
    const out = energy >= 4 && (nb[bestD] === 2 || nearEdge) ? `DASH ${DIRS[bestD]}\n` : `${DIRS[bestD]}\n`;
    process.stdout.write(out);
  } else {
    process.stdout.write("STAY\n");
  }
});
