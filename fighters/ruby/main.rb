$stdout.sync = true

DIRS = %w[N NE E SE S SW W NW].freeze
PROTO_IDX = [0, 4, 1, 5, 2, 6, 3, 7].freeze

rng = Random.new
heading = rng.rand(8)

$stdin.each_line do |line|
  p = line.split
  if p.length < 11
    puts "STAY"
    next
  end

  raw = [p[6].to_i, p[7].to_i, p[8].to_i, p[9].to_i]
  if p.length >= 16
    4.times { |i| raw << p[12 + i].to_i }
  else
    4.times { raw << 3 }
  end
  energy = p.length >= 12 ? p[11].to_i : 0

  open_card = raw[0, 4].count { |v| v == 0 || v == 2 }
  if energy >= 8 && open_card >= 2 && rng.rand(100) < 38
    puts "BURST"
    next
  end

  weights = Array.new(8, 0)
  total = 0
  8.times do |d|
    cell = raw[PROTO_IDX[d]]
    next if cell == 3
    wt = cell == 2 ? 32 : (cell == 0 ? 24 : 9)
    diff = (d - heading) % 8
    wt += 30 if diff == 0
    wt += 14 if diff == 1 || diff == 7
    weights[d] = wt
    total += wt
  end

  if total <= 0
    puts "STAY"
    next
  end

  pick = rng.rand(total)
  chosen = 0
  8.times do |d|
    if pick < weights[d]
      chosen = d
      break
    end
    pick -= weights[d]
  end

  heading = chosen
  cell = raw[PROTO_IDX[chosen]]
  if energy >= 4 && ((cell == 2 && rng.rand(100) < 55) || rng.rand(100) < 28)
    puts "DASH #{DIRS[chosen]}"
  else
    puts DIRS[chosen]
  end
end
