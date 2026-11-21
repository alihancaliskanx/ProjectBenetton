#!/usr/bin/env perl
use strict;
use warnings;

$| = 1;
srand(time ^ ($$ * 2654435761));

my @DIRS      = qw(N NE E SE S SW W NW);
my @PROTO_IDX = (0, 4, 1, 5, 2, 6, 3, 7);

my $heading = int(rand(8));

while (my $line = <STDIN>) {
    my @p = split(/\s+/, $line);
    if (@p < 11) {
        print "STAY\n";
        next;
    }

    my @raw    = (@p[6..9], (@p >= 16 ? @p[12..15] : (3, 3, 3, 3)));
    my $energy = @p >= 12 ? $p[11] : 0;

    my $open_card = grep { $_ == 0 || $_ == 2 } @raw[0..3];
    if ($energy >= 8 && $open_card >= 2 && rand() < 0.40) {
        print "BURST\n";
        next;
    }

    my @weights = (0) x 8;
    my $total   = 0;
    for my $d (0..7) {
        my $cell = $raw[$PROTO_IDX[$d]];
        next if $cell == 3;
        my $wt = ($cell == 2 ? 32 : ($cell == 0 ? 24 : 9));
        my $diff = ($d - $heading + 8) % 8;
        $wt += 30 if $diff == 0;
        $wt += 14 if $diff == 1 || $diff == 7;
        $weights[$d] = $wt;
        $total += $wt;
    }

    if ($total <= 0) {
        print "STAY\n";
        next;
    }

    my $pick   = int(rand($total));
    my $chosen = 0;
    for my $d (0..7) {
        if ($pick < $weights[$d]) {
            $chosen = $d;
            last;
        }
        $pick -= $weights[$d];
    }

    $heading = $chosen;
    my $cell = $raw[$PROTO_IDX[$chosen]];
    if ($energy >= 4 && (($cell == 2 && rand() < 0.50) || rand() < 0.22)) {
        print "DASH $DIRS[$chosen]\n";
    } else {
        print "$DIRS[$chosen]\n";
    }
}
