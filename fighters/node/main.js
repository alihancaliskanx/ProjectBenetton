const crypto = require("node:crypto");
const readline = require("node:readline");

const DIRS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
const PROTO_IDX = [0, 4, 1, 5, 2, 6, 3, 7];

let heading = crypto.randomInt(8);
const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });

rl.on("line", (line) => {
  const p = line.trim().split(/\s+/);
  if (p.length < 11) {
    process.stdout.write("STAY\n");
    return;
  }

  const raw = [
    Number(p[6]), Number(p[7]), Number(p[8]), Number(p[9]),
    p.length >= 16 ? Number(p[12]) : 3,
    p.length >= 16 ? Number(p[13]) : 3,
    p.length >= 16 ? Number(p[14]) : 3,
    p.length >= 16 ? Number(p[15]) : 3,
  ];
  const energy = p.length >= 12 ? Number(p[11]) : 0;

  const openCard = raw.slice(0, 4).filter((v) => v === 0 || v === 2).length;
  if (energy >= 8 && openCard >= 2 && crypto.randomInt(100) < 40) {
    process.stdout.write("BURST\n");
    return;
  }

  const weights = new Array(8).fill(0);
  let total = 0;
  for (let d = 0; d < 8; d++) {
    const cell = raw[PROTO_IDX[d]];
    if (cell === 3) continue;
    let wt = cell === 2 ? 32 : cell === 0 ? 24 : 9;
    const diff = (d - heading + 8) % 8;
    if (diff === 0) wt += 30;
    else if (diff === 1 || diff === 7) wt += 14;
    weights[d] = wt;
    total += wt;
  }

  if (total <= 0) {
    process.stdout.write("STAY\n");
    return;
  }

  let pick = crypto.randomInt(total);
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
  if (energy >= 4 && ((cell === 2 && crypto.randomInt(100) < 52) || crypto.randomInt(100) < 22)) {
    process.stdout.write(`DASH ${DIRS[chosen]}\n`);
  } else {
    process.stdout.write(`${DIRS[chosen]}\n`);
  }
});
