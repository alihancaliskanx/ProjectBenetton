<?php
declare(strict_types=1);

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

    $openCard = 0;
    for ($i = 0; $i < 4; $i++) {
        if ($raw[$i] === 0 || $raw[$i] === 2) $openCard++;
    }
    if ($energy >= 8 && $openCard >= 1 && random_int(0, 99) < 48) {
        echo "BURST\n";
        flush();
        continue;
    }

    $weights = array_fill(0, 8, 0);
    $total   = 0;
    for ($d = 0; $d < 8; $d++) {
        $cell = $raw[$protoIdx[$d]];
        if ($cell === 3) continue;
        $wt = ($cell === 2 ? 30 : ($cell === 0 ? 25 : 9));
        $diff = ($d - $heading + 8) % 8;
        if ($diff === 0) $wt += 28;
        elseif ($diff === 1 || $diff === 7) $wt += 14;
        $weights[$d] = $wt;
        $total += $wt;
    }

    if ($total <= 0) {
        echo "STAY\n";
        flush();
        continue;
    }

    $pick   = random_int(0, $total - 1);
    $chosen = 0;
    for ($d = 0; $d < 8; $d++) {
        if ($pick < $weights[$d]) {
            $chosen = $d;
            break;
        }
        $pick -= $weights[$d];
    }

    $heading = $chosen;
    $cell = $raw[$protoIdx[$chosen]];
    if ($energy >= 4 && (($cell === 2 && random_int(0, 99) < 48) || random_int(0, 99) < 20)) {
        echo "DASH " . $dirs[$chosen] . "\n";
    } else {
        echo $dirs[$chosen] . "\n";
    }
    flush();
}
