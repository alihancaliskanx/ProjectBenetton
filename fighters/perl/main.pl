#!/usr/bin/env perl
use strict;
use warnings;

$| = 1;

my @DIRS = qw(N E S W NE SE SW NW);
my @DX   = (0, 1, 0, -1, 1, 1, -1, -1);
my @DY   = (-1, 0, 1, 0, -1, 1, 1, -1);

my $heading = 2;
my ($tx, $ty, $last_retarget) = (-1, -1, -100);

while (my $line = <STDIN>) {
    my @p = split(/\s+/, $line);
    if (@p < 11) {
        print "STAY\n";
        next;
    }

    my ($tick, $x, $y, $w, $h) = @p[1..5];
    my @nb = (@p[6..9], (@p >= 16 ? @p[12..15] : (3, 3, 3, 3)));
    my $seed   = $p[10];
    my $energy = @p >= 12 ? $p[11] : 0;

    my $mx = int($w / 5); $mx = 3 if $mx < 3;
    my $my = int($h / 5); $my = 3 if $my < 3;
    if ($tx < 0 || ($tick - $last_retarget) >= 32 || abs($x - $tx) + abs($y - $ty) <= 3) {
        my $sx = $w - 2 * $mx; $sx = 1 if $sx < 1;
        my $sy = $h - 2 * $my; $sy = 1 if $sy < 1;
        $tx = $mx + (($seed * 59 + $tick * 23) % $sx);
        $ty = $my + (($seed * 37 + $tick * 41) % $sy);
        $last_retarget = $tick;
    }

    my $open_card = grep { $_ == 0 || $_ == 2 } @nb[0..3];
    if ($energy >= 8 && $open_card >= 2) {
        print "BURST\n";
        next;
    }

    my $near_edge = ($x <= 2 || $x >= $w - 3 || $y <= 2 || $y >= $h - 3) ? 1 : 0;
    my $cur_dist  = abs($tx - $x) + abs($ty - $y);
    my $best_d    = -1;
    my $best_sc   = -1000000;

    for my $d (0..7) {
        next if $nb[$d] == 3;
        my ($nx, $ny) = ($x + $DX[$d], $y + $DY[$d]);
        next if $nx < 0 || $ny < 0 || $nx >= $w || $ny >= $h;

        my $sc = ($nb[$d] == 2 ? 64 : ($nb[$d] == 0 ? 48 : 6));
        my $prog = $cur_dist - (abs($tx - $nx) + abs($ty - $ny));
        $sc += $prog * ($near_edge ? 44 : 25);
        $sc -= 55 if ($nx <= 2 || $nx >= $w - 3 || $ny <= 2 || $ny >= $h - 3);
        $sc += 10 if $d == $heading;
        $sc += ($seed + $d * 19) % 7;

        if ($sc > $best_sc) {
            $best_sc = $sc;
            $best_d  = $d;
        }
    }

    if ($best_d >= 0) {
        $heading = $best_d;
        if ($energy >= 4 && ($nb[$best_d] == 2 || $near_edge)) {
            print "DASH $DIRS[$best_d]\n";
        } else {
            print "$DIRS[$best_d]\n";
        }
    } else {
        print "STAY\n";
    }
}
