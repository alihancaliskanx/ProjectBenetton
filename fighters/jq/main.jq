def iabs: if . < 0 then -. else . end;

def dirs: ["N", "E", "S", "W", "NE", "SE", "SW", "NW"];
def dx:   [0, 1, 0, -1, 1, 1, -1, -1];
def dy:   [-1, 0, 1, 0, -1, 1, 1, -1];

(split(" ") | map(select(length > 0))) as $p |
if ($p | length) < 11 then
  "STAY"
else
  ($p[1] | tonumber) as $tick |
  ($p[2] | tonumber) as $x |
  ($p[3] | tonumber) as $y |
  ($p[4] | tonumber) as $w |
  ($p[5] | tonumber) as $h |
  ($p[10] | tonumber) as $seed |
  (if ($p | length) >= 12 then ($p[11] | tonumber) else 0 end) as $energy |
  (
    [ ($p[6]|tonumber), ($p[7]|tonumber), ($p[8]|tonumber), ($p[9]|tonumber) ] +
    (if ($p | length) >= 16 then
      [ ($p[12]|tonumber), ($p[13]|tonumber), ($p[14]|tonumber), ($p[15]|tonumber) ]
     else [3, 3, 3, 3] end)
  ) as $nb |
  (([ $nb[0], $nb[1], $nb[2], $nb[3] ] | map(select(. == 0 or . == 2)) | length)) as $open |
  if $energy >= 8 and $open >= 2 then
    "BURST"
  else
    ((($w / 5) | floor) | if . < 3 then 3 else . end) as $mx |
    ((($h / 5) | floor) | if . < 3 then 3 else . end) as $my |
    (($tick / 28) | floor) as $epoch |
    ($mx + ((($epoch * 37 + 19) * 53) % ([$w - 2 * $mx, 1] | max))) as $tx |
    ($my + ((($epoch * 29 + 11) * 41) % ([$h - 2 * $my, 1] | max))) as $ty |
    ($x <= 2 or $x >= ($w - 3) or $y <= 2 or $y >= ($h - 3)) as $near |
    ((($tx - $x) | iabs) + (($ty - $y) | iabs)) as $cur |
    (
      [ range(0; 8) as $d |
        select($nb[$d] != 3) |
        ($x + dx[$d]) as $nx |
        ($y + dy[$d]) as $ny |
        select($nx >= 0 and $ny >= 0 and $nx < $w and $ny < $h) |
        (
          (if $nb[$d] == 2 then 64 elif $nb[$d] == 0 then 46 else 6 end) +
          (($cur - ((($tx - $nx) | iabs) + (($ty - $ny) | iabs))) * (if $near then 44 else 26 end)) +
          (if ($nx <= 2 or $nx >= ($w - 3) or $ny <= 2 or $ny >= ($h - 3)) then -55 else 0 end) +
          (($seed + $d * 17) % 7)
        ) as $sc |
        { d: $d, sc: $sc }
      ] | max_by(.sc)
    ) as $best |
    if $best == null then
      "STAY"
    elif $energy >= 4 and ($nb[$best.d] == 2 or $near) then
      "DASH " + dirs[$best.d]
    else
      dirs[$best.d]
    end
  end
end
