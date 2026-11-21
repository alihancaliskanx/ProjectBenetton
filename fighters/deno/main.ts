const DIRS: readonly string[] = ["N", "E", "S", "W", "NE", "SE", "SW", "NW"];
const DX: readonly number[] = [0, 1, 0, -1, 1, 1, -1, -1];
const DY: readonly number[] = [-1, 0, 1, 0, -1, 1, 1, -1];

const encoder = new TextEncoder();
const writeLine = (s: string): void => {
  Deno.stdout.writeSync(encoder.encode(s + "\n"));
};

let heading = 6;
let tx = -1;
let ty = -1;
let lastRetarget = -100;

function decide(line: string): string {
  const p = line.trim().split(/\s+/);
  if (p.length < 11) return "STAY";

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
  if (tx < 0 || tick - lastRetarget >= 30 || Math.abs(x - tx) + Math.abs(y - ty) <= 3) {
    tx = mx + ((seed * 61 + tick * 13) % Math.max(1, w - 2 * mx));
    ty = my + ((seed * 37 + tick * 29) % Math.max(1, h - 2 * my));
    lastRetarget = tick;
  }

  let openCard = 0;
  for (let i = 0; i < 4; i++) if (nb[i] === 0 || nb[i] === 2) openCard++;
  if (energy >= 8 && openCard >= 2) return "BURST";

  const nearEdge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3;
  const curDist = Math.abs(tx - x) + Math.abs(ty - y);
  let bestD = -1;
  let bestScore = -1e9;

  for (let d = 0; d < 8; d++) {
    if (nb[d] === 3) continue;
    const nx = x + DX[d];
    const ny = y + DY[d];
    if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;

    let score = nb[d] === 0 ? 54 : nb[d] === 2 ? 60 : 5;
    score += (curDist - (Math.abs(tx - nx) + Math.abs(ty - ny))) * (nearEdge ? 44 : 26);
    if (nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3) score -= 55;
    if (d === heading) score += 11;
    score += (seed + d * 31) % 7;

    if (score > bestScore) {
      bestScore = score;
      bestD = d;
    }
  }

  if (bestD < 0) return "STAY";
  heading = bestD;
  if (energy >= 4 && (nb[bestD] === 2 || nearEdge)) return `DASH ${DIRS[bestD]}`;
  return DIRS[bestD];
}

let buffer = "";
const stream = Deno.stdin.readable.pipeThrough(new TextDecoderStream());
for await (const chunk of stream) {
  buffer += chunk;
  let idx: number;
  while ((idx = buffer.indexOf("\n")) !== -1) {
    const line = buffer.slice(0, idx);
    buffer = buffer.slice(idx + 1);
    if (line.length > 0) writeLine(decide(line));
  }
}
