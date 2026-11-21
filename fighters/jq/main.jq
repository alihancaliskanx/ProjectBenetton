# Pure jq streaming fighter (no built-in RNG; uses engine <seed> + tick hash for full-map roaming)
def dirs:      ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
def proto_idx: [0, 4, 1, 5, 2, 6, 3, 7];

(split(" ") | map(select(length > 0))) as $p |
if ($p | length) < 11 then
  "STAY"
else
  ($p[1] | tonumber) as $tick |
  ($p[10] | tonumber) as $seed |
  (if ($p | length) >= 12 then ($p[11] | tonumber) else 0 end) as $energy |
  (
    [ ($p[6]|tonumber), ($p[7]|tonumber), ($p[8]|tonumber), ($p[9]|tonumber) ] +
    (if ($p | length) >= 16 then
      [ ($p[12]|tonumber), ($p[13]|tonumber), ($p[14]|tonumber), ($p[15]|tonumber) ]
     else [3, 3, 3, 3] end)
  ) as $raw |
  (([ $raw[0], $raw[1], $raw[2], $raw[3] ] | map(select(. == 0 or . == 2)) | length)) as $open |
  ((($seed * 1103515245 + $tick * 12345) % 2147483647) | if . < 0 then -. else . end) as $h |
  if $energy >= 8 and $open >= 2 and (($h % 100) < 40) then
    "BURST"
  else
    # Persist a smooth heading window every ~6 ticks across all 8 directions
    (((($tick / 6) | floor) * 7 + ($seed % 3)) % 8) as $heading |
    [ range(0; 8) as $d |
      ($raw[proto_idx[$d]]) as $cell |
      select($cell != 3) |
      (
        (if $cell == 2 then 32 elif $cell == 0 then 24 else 9 end) +
        ((($d - $heading + 8) % 8) | if . == 0 then 26 elif . == 1 or . == 7 then 12 else 0 end)
      ) as $wt |
      { d: $d, wt: $wt, cell: $cell }
    ] as $cands |
    if ($cands | length) == 0 then
      "STAY"
    else
      ($cands | map(.wt) | add) as $total |
      ($h % $total) as $pick |
      (
        reduce $cands[] as $c ({ acc: 0, chosen: null };
          if .chosen != null then .
          elif ($pick < (.acc + $c.wt)) then { acc: (.acc + $c.wt), chosen: $c }
          else { acc: (.acc + $c.wt), chosen: null }
          end
        ) | .chosen
      ) as $sel |
      if $energy >= 4 and (($sel.cell == 2 and (($h % 100) < 50)) or (($h % 100) < 22)) then
        "DASH " + dirs[$sel.d]
      else
        dirs[$sel.d]
      end
    end
  end
end
