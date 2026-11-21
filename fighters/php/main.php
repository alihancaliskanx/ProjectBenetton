<?php
declare(strict_types=1);

$dirs = ["N", "E", "S", "W", "NE", "SE", "SW", "NW"];
$dx   = [0, 1, 0, -1, 1, 1, -1, -1];
$dy   = [-1, 0, 1, 0, -1, 1, 1, -1];

$heading = 4;
$tx = -1;
$ty = -1;
$lastRetarget = -100;

while (($line = fgets(STDIN)) !== false) {
    $p = preg_split('/\s+/', trim($line));
    if (!$p || count($p) < 11) {
        echo "STAY\n";
        flush();
        continue;
    }

    $tick   = (int)$p[1];
    $x      = (int)$p[2];
    $y      = (int)$p[3];
    $w      = (int)$p[4];
    $h      = (int)$p[5];
    $nb     = [
        (int)$p[6], (int)$p[7], (int)$p[8], (int)$p[9],
        count($p) >= 16 ? (int)$p[12] : 3,
        count($p) >= 16 ? (int)$p[13] : 3,
        count($p) >= 16 ? (int)$p[14] : 3,
        count($p) >= 16 ? (int)$p[15] : 3,
    ];
    $seed   = (int)$p[10];
    $energy = count($p) >= 12 ? (int)$p[11] : 0;

    $mx = max(3, intdiv($w, 5));
    $my = max(3, intdiv($h, 5));
    if ($tx < 0 || ($tick - $lastRetarget) >= 28 || abs($x - $tx) + abs($y - $ty) <= 3) {
        $tx = $mx + (($seed * 73 + $tick * 17) % max(1, $w - 2 * $mx));
        $ty = $my + (($seed * 29 + $tick * 31) % max(1, $h - 2 * $my));
        $lastRetarget = $tick;
    }

    // Cross bomber prioritizes BURST whenever charged near enemy or empty cells.
    $openCard = 0;
    for ($i = 0; $i < 4; $i++) {
        if ($nb[$i] === 0 || $nb[$i] === 2) $openCard++;
    }
    if ($energy >= 8 && $openCard >= 1) {
        echo "BURST\n";
        flush();
        continue;
    }

    $nearEdge = ($x <= 2 || $x >= $w - 3 || $y <= 2 || $y >= $h - 3);
    $curDist  = abs($tx - $x) + abs($ty - $y);
    $bestD    = -1;
    $bestSc   = -1000000;

    for ($d = 0; $d < 8; $d++) {
        if ($nb[$d] === 3) continue;
        $nx = $x + $dx[$d];
        $ny = $y + $dy[$d];
        if ($nx < 0 || $ny < 0 || $nx >= $w || $ny >= $h) continue;

        $sc = ($d >= 4 ? 12 : 0);
        $sc += ($nb[$d] === 2 ? 60 : ($nb[$d] === 0 ? 48 : 6));
        $sc += ($curDist - (abs($tx - $nx) + abs($ty - $ny))) * ($nearEdge ? 44 : 25);
        if ($nx <= 2 || $nx >= $w - 3 || $ny <= 2 || $ny >= $h - 3) $sc -= 55;
        if ($d === $heading) $sc += 10;
        $sc += ($seed + $d * 23) % 7;

        if ($sc > $bestSc) {
            $bestSc = $sc;
            $bestD  = $d;
        }
    }

    if ($bestD >= 0) {
        $heading = $bestD;
        if ($energy >= 4 && $nearEdge) {
            echo "DASH " . $dirs[$bestD] . "\n";
        } else {
            echo $dirs[$bestD] . "\n";
        }
    } else {
        echo "STAY\n";
    }
    flush();
}
