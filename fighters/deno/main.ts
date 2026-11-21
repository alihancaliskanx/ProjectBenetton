// Enemy Hunter: locks aggressively onto adjacent enemies (2) and DASHes through them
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

  const enemies: number[] = [];
  const empties: number[] = [];
  const valid: number[] = [];
  for (let d = 0; d < 8; d++) {
    const cell = raw[PROTO_IDX[d]];
    if (cell === 3) continue;
    valid.push(d);
    if (cell === 2) enemies.push(d);
    else if (cell === 0) empties.push(d);
  }

  if (enemies.length >= 2 && energy >= 8) return "BURST";
  if (enemies.length > 0) {
    heading = enemies[randInt(enemies.length)];
    return energy >= 4 ? `DASH ${DIRS[heading]}` : DIRS[heading];
  }
  if (empties.length > 0 && randInt(100) < 75) {
    heading = empties[randInt(empties.length)];
    return DIRS[heading];
  }
  if (raw[PROTO_IDX[heading]] === 3 || randInt(100) < 25) {
    if (valid.length > 0) heading = valid[randInt(valid.length)];
  }
  return DIRS[heading];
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
