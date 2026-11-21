<?php
declare(strict_types=1);

// Cross Bomber: charges energy with quick hops and fires BURST as soon as energy reaches 8
$dirs     = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
$protoIdx = [0, 4, 1, 5, 2, 6, 3, 7];

$heading = random_int(0, 7);

while (($line = fgets(STDIN)) !== false) {
    $p = preg_split('/\s+/', trim($line));
    if (!$p || count($p) < 11) {
        echo "STAY\n";
        flush();
        continue;
    }

    $raw = [
        (int)$p[6], (int)$p[7], (int)$p[8], (int)$p[9],
        count($p) >= 16 ? (int)$p[12] : 3,
        count($p) >= 16 ? (int)$p[13] : 3,
        count($p) >= 16 ? (int)$p[14] : 3,
        count($p) >= 16 ? (int)$p[15] : 3,
    ];
    $energy = count($p) >= 12 ? (int)$p[11] : 0;

    if ($energy >= 8) {
        echo "BURST\n";
        flush();
        continue;
    }

    // Move steadily to reach fresh territory before the next cross bomb
    $valid = [];
    for ($d = 0; $d < 8; $d++) {
        if ($raw[$protoIdx[$d]] !== 3) $valid[] = $d;
    }
    if (!$valid) {
        echo "STAY\n";
        flush();
        continue;
    }

    if ($raw[$protoIdx[$heading]] === 3 || random_int(0, 99) < 30) {
        $heading = $valid[random_int(0, count($valid) - 1)];
    }
    echo $dirs[$heading] . "\n";
    flush();
}
