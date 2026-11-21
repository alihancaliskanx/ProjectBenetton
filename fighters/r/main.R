dirs <- c("N", "E", "S", "W", "NE", "SE", "SW", "NW")
dx   <- c(0L, 1L, 0L, -1L, 1L, 1L, -1L, -1L)
dy   <- c(-1L, 0L, 1L, 0L, -1L, 1L, 1L, -1L)

con <- file("stdin", open = "r")
heading <- 1L
tx <- -1L
ty <- -1L
last_retarget <- -100L

repeat {
  line <- readLines(con, n = 1L, warn = FALSE)
  if (length(line) == 0L) break

  p <- strsplit(trimws(line), "\\s+")[[1]]
  if (length(p) < 11L) {
    cat("STAY\n")
    flush(stdout())
    next
  }

  tick   <- as.integer(p[2])
  x      <- as.integer(p[3])
  y      <- as.integer(p[4])
  w      <- as.integer(p[5])
  h      <- as.integer(p[6])
  nb     <- rep(3L, 8L)
  nb[1:4] <- as.integer(p[7:10])
  seed   <- as.integer(p[11])
  energy <- if (length(p) >= 12L) as.integer(p[12]) else 0L
  if (length(p) >= 16L) nb[5:8] <- as.integer(p[13:16])

  mx <- max(3L, as.integer(w %/% 5L))
  my <- max(3L, as.integer(h %/% 5L))
  if (tx < 0L || (tick - last_retarget) >= 30L || (abs(x - tx) + abs(y - ty)) <= 3L) {
    tx <- mx + as.integer((seed * 47L + tick * 19L) %% max(1L, w - 2L * mx))
    ty <- my + as.integer((seed * 71L + tick * 23L) %% max(1L, h - 2L * my))
    last_retarget <- tick
  }

  open_card <- sum(nb[1:4] == 0L | nb[1:4] == 2L)
  if (energy >= 8L && open_card >= 2L) {
    cat("BURST\n")
    flush(stdout())
    next
  }

  near_edge <- (x <= 2L || x >= w - 3L || y <= 2L || y >= h - 3L)
  cur_dist  <- abs(tx - x) + abs(ty - y)

  valid <- integer(0)
  weights <- numeric(0)
  for (d in 1:8) {
    if (nb[d] == 3L) next
    nx <- x + dx[d]
    ny <- y + dy[d]
    if (nx < 0L || ny < 0L || nx >= w || ny >= h) next

    sc <- if (nb[d] == 2L) 65 else if (nb[d] == 0L) 45 else 8
    prog <- cur_dist - (abs(tx - nx) + abs(ty - ny))
    sc <- sc + prog * (if (near_edge) 45 else 24)
    if (nx <= 2L || nx >= w - 3L || ny <= 2L || ny >= h - 3L) sc <- sc - 55
    if (d == heading) sc <- sc + 10
    valid <- c(valid, d)
    weights <- c(weights, max(1, sc + 60))
  }

  if (length(valid) == 0L) {
    cat("STAY\n")
  } else {
    # Stochastic weighted pick seeded by engine tick seed
    probs <- weights ^ 2
    idx <- which.max(probs * (1 + (((seed + valid * 31L) %% 17L) / 40.0)))
    chosen <- valid[idx]
    heading <- chosen
    if (energy >= 4L && (nb[chosen] == 2L || near_edge)) {
      cat("DASH ", dirs[chosen], "\n", sep = "")
    } else {
      cat(dirs[chosen], "\n", sep = "")
    }
  }
  flush(stdout())
}
close(con)
