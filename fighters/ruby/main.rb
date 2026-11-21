$stdout.sync = true

# Billiard Ricochet: flies straight along an 8-way vector and reflects cleanly off walls
rng = Random.new

VECS = [[0, -1], [1, -1], [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1]].freeze
NAMES = {
  [0, -1] => "N", [1, -1] => "NE", [1, 0] => "E", [1, 1] => "SE",
  [0, 1] => "S", [-1, 1] => "SW", [-1, 0] => "W", [-1, -1] => "NW"
}.freeze

vx, vy = VECS[rng.rand(VECS.length)]

$stdin.each_line do |line|
  p = line.split
  if p.length < 11
    puts "STAY"
    next
  end

  x = p[2].to_i
  y = p[3].to_i
  w = p[4].to_i
  h = p[5].to_i
  energy = p.length >= 12 ? p[11].to_i : 0

  bounced = false
  if x + vx < 0 || x + vx >= w
    vx = -vx
    vy = rng.rand(2) == 0 ? 1 : -1 if vy == 0
    bounced = true
  end
  if y + vy < 0 || y + vy >= h
    vy = -vy
    vx = rng.rand(2) == 0 ? 1 : -1 if vx == 0
    bounced = true
  end

  # Slight spin perturbation on wall bounce so it never repeats a single closed track
  if bounced && rng.rand(100) < 35
    vx, vy = VECS[rng.rand(VECS.length)]
    vx = -vx if x + vx < 0 || x + vx >= w
    vy = -vy if y + vy < 0 || y + vy >= h
  end

  dir = NAMES[[vx, vy]] || "E"
  if energy >= 4 && rng.rand(100) < 35
    puts "DASH #{dir}"
  else
    puts dir
  end
end
