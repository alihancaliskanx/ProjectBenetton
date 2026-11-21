const DIRS: readonly string[] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
const PROTO_IDX: readonly number[] = [0, 4, 1, 5, 2, 6, 3, 7];

const rngBuf = new Uint32Array(1);
const randInt = (max: number): number => {
  crypto.getRandomValues(rngBuf);
  return rngBuf[0] % max;
};

const encoder = new TextEncoder();
const writeLine = (s: string): void => {
  Deno.stdout.writeSync(encoder.encode(s + "\n"));
};

let heading = randInt(8);

function decide(line: string): string {
  const p = line.trim().split(/\s+/);
  if (p.length < 11) return "STAY";

  const raw = [
    Number(p[6]), Number(p[7]), Number(p[8]), Number(p[9]),
    p.length >= 16 ? Number(p[12]) : 3,
    p.length >= 16 ? Number(p[13]) : 3,
    p.length >= 16 ? Number(p[14]) : 3,
    p.length >= 16 ? Number(p[15]) : 3,
  ];
  const energy = p.length >= 12 ? Number(p[11]) : 0;

  let openCard = 0;
  for (let i = 0; i < 4; i++) if (raw[i] === 0 || raw[i] === 2) openCard++;
  if (energy >= 8 && openCard >= 2 && randInt(100) < 40) return "BURST";

  const weights = new Array<number>(8).fill(0);
  let total = 0;
  for (let d = 0; d < 8; d++) {
    const cell = raw[PROTO_IDX[d]];
    if (cell === 3) continue;
    let wt = cell === 2 ? 32 : cell === 0 ? 26 : 9;
    const diff = (d - heading + 8) % 8;
    if (diff === 0) wt += 30;
    else if (diff === 1 || diff === 7) wt += 14;
    weights[d] = wt;
    total += wt;
  }

  if (total <= 0) return "STAY";

  let pick = randInt(total);
  let chosen = 0;
  for (let d = 0; d < 8; d++) {
    if (pick < weights[d]) {
      chosen = d;
      break;
    }
    pick -= weights[d];
  }

  heading = chosen;
  const cell = raw[PROTO_IDX[chosen]];
  if (energy >= 4 && ((cell === 2 && randInt(100) < 50) || randInt(100) < 22)) {
    return `DASH ${DIRS[chosen]}`;
  }
  return DIRS[chosen];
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
