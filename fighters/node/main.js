const crypto = require("node:crypto");
const readline = require("node:readline");

// Short-Range Blinker: alternates 2 normal steps with a 3-cell JUMP leap over obstacles
const DIRS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
const PROTO_IDX = [0, 4, 1, 5, 2, 6, 3, 7];

let heading = crypto.randomInt(8);
let phase = 0;
const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });

rl.on("line", (line) => {
  const p = line.trim().split(/\s+/);
  if (p.length < 11) {
    process.stdout.write("STAY\n");
    return;
  }

  const x = Number(p[2]);
  const y = Number(p[3]);
  const w = Number(p[4]);
  const h = Number(p[5]);
  const raw = [
    Number(p[6]), Number(p[7]), Number(p[8]), Number(p[9]),
    p.length >= 16 ? Number(p[12]) : 3,
    p.length >= 16 ? Number(p[13]) : 3,
    p.length >= 16 ? Number(p[14]) : 3,
    p.length >= 16 ? Number(p[15]) : 3,
  ];

  phase = (phase + 1) % 3;
  if (phase === 0) {
    // 3-cell random hop in any in-bounds vector
    for (let tries = 0; tries < 12; tries++) {
      const dx = crypto.randomInt(-3, 4);
      const dy = crypto.randomInt(-3, 4);
      if (Math.abs(dx) + Math.abs(dy) < 2) continue;
      if (x + dx >= 0 && x + dx < w && y + dy >= 0 && y + dy < h) {
        process.stdout.write(`JUMP ${dx} ${dy}\n`);
        return;
      }
    }
  }

  if (raw[PROTO_IDX[heading]] === 3 || crypto.randomInt(100) < 35) {
    const valid = [];
    for (let d = 0; d < 8; d++) if (raw[PROTO_IDX[d]] !== 3) valid.push(d);
    if (valid.length > 0) heading = valid[crypto.randomInt(valid.length)];
  }
  process.stdout.write(`${DIRS[heading]}\n`);
});
