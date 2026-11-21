# Diamond Weaver: cycles diagonal diamond sides (NE -> SE -> SW -> NW), shifting center periodically
def diag_dirs: ["NE", "SE", "SW", "NW"];
def diag_idx:  [4, 5, 6, 7];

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
  # Every 16 ticks, take 2 cardinal shift steps to start a fresh diamond ring elsewhere
  ($tick % 16) as $phase |
  if $energy >= 8 and $phase == 0 then
    "BURST"
  elif $phase >= 14 then
    (["N", "E", "S", "W"][((($tick / 16) | floor) + ($seed % 4)) % 4])
  else
    (((($phase / 3) | floor)) % 4) as $side |
    if $raw[diag_idx[$side]] != 3 then
      diag_dirs[$side]
    else
      ([range(0; 4) | select($raw[diag_idx[.]] != 3) | diag_dirs[.]][0] // "STAY")
    end
  end
end
