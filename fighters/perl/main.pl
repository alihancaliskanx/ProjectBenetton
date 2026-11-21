#!/usr/bin/env perl
use strict;
use warnings;

# Frontier Hugger: seeks edges between own cells and empty/enemy territory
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

    my @frontier;
    my @fallback;
    for my $d (0..7) {
        my $cell = $raw[$PROTO_IDX[$d]];
        next if $cell == 3;
        push @fallback, $d;
        my $left  = $raw[$PROTO_IDX[($d + 7) % 8]];
        my $right = $raw[$PROTO_IDX[($d + 1) % 8]];
        # Prefer steps into empty/enemy cells that touch our own territory on either flank
        if (($cell == 0 || $cell == 2) && ($left == 1 || $right == 1)) {
            push @frontier, $d;
        }
    }

    if (@frontier) {
        $heading = $frontier[int(rand(@frontier))];
    } elsif (@fallback) {
        my @open = grep { $raw[$PROTO_IDX[$_]] == 2 || $raw[$PROTO_IDX[$_]] == 0 } @fallback;
        if (@open && rand() < 0.75) {
            $heading = $open[int(rand(@open))];
        } elsif ($raw[$PROTO_IDX[$heading]] == 3 || rand() < 0.30) {
            $heading = $fallback[int(rand(@fallback))];
        }
    } else {
        print "STAY\n";
        next;
    }

    if ($energy >= 8 && @frontier >= 2) {
        print "BURST\n";
    } else {
        print "$DIRS[$heading]\n";
    }
}
