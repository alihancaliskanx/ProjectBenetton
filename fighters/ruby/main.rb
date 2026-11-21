$stdout.sync = true

DIRS = %w[N E S W NE SE SW NW].freeze
DX = [0, 1, 0, -1, 1, 1, -1, -1].freeze
DY = [-1, 0, 1, 0, -1, 1, 1, -1].freeze

heading = 7
tx = -1
ty = -1
last_retarget = -100

$stdin.each_line do |line|
  p = line.split
  if p.length < 11
    puts "STAY"
    next
  end

  tick = p[1].to_i
  x = p[2].to_i
  y = p[3].to_i
  w = p[4].to_i
  h = p[5].to_i
  nb = [p[6].to_i, p[7].to_i, p[8].to_i, p[9].to_i]
  seed = p[10].to_i
  energy = p.length >= 12 ? p[11].to_i : 0
  if p.length >= 16
    4.times { |i| nb << p[12 + i].to_i }
  else
    4.times { nb << 3 }
  end

  mx = [3, w / 5].max
  my = [3, h / 5].max
  if tx < 0 || (tick - last_retarget) >= 24 || (x - tx).abs + (y - ty).abs <= 3
    tx = mx + ((seed * 67 + tick * 31) % [1, w - 2 * mx].max)
    ty = my + ((seed * 41 + tick * 19) % [1, h - 2 * my].max)
    last_retarget = tick
  end

  open_card = nb[0, 4].count { |v| v == 0 || v == 2 }
  if energy >= 8 && open_card >= 2
    puts "BURST"
    next
  end

  near_edge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3
  cur_dist = (tx - x).abs + (ty - y).abs
  best_d = nil
  best_score = -1_000_000

  8.times do |d|
    next if nb[d] == 3
    nx = x + DX[d]
    ny = y + DY[d]
    next if nx < 0 || ny < 0 || nx >= w || ny >= h

    score = d >= 4 ? 14 : 0
    score += nb[d] == 2 ? 62 : (nb[d] == 0 ? 46 : 5)
    score += (cur_dist - ((tx - nx).abs + (ty - ny).abs)) * (near_edge ? 44 : 26)
    score -= 55 if nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3
    score += 12 if d == heading
    score += (seed + d * 17) % 9

    if score > best_score
      best_score = score
      best_d = d
    end
  end

  if best_d
    heading = best_d
    if energy >= 4 && (nb[best_d] == 2 || near_edge || (seed % 5 == 0))
      puts "DASH #{DIRS[best_d]}"
    else
      puts DIRS[best_d]
    end
  else
    puts "STAY"
  end
end
