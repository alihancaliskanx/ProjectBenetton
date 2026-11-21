dirs      <- c("N", "NE", "E", "SE", "S", "SW", "W", "NW")
proto_idx <- c(1L, 5L, 2L, 6L, 3L, 7L, 4L, 8L)

con <- file("stdin", open = "r")
heading <- sample.int(8L, 1L)

repeat {
  line <- readLines(con, n = 1L, warn = FALSE)
  if (length(line) == 0L) break

  p <- strsplit(trimws(line), "\\s+")[[1]]
  if (length(p) < 11L) {
    cat("STAY\n")
    flush(stdout())
    next
  }

  raw <- rep(3L, 8L)
  raw[1:4] <- as.integer(p[7:10])
  if (length(p) >= 16L) raw[5:8] <- as.integer(p[13:16])
  energy <- if (length(p) >= 12L) as.integer(p[12]) else 0L

  open_card <- sum(raw[1:4] == 0L | raw[1:4] == 2L)
  if (energy >= 8L && open_card >= 2L && runif(1L) < 0.40) {
    cat("BURST\n")
    flush(stdout())
    next
  }

  valid <- integer(0)
  weights <- numeric(0)
  for (d in 1:8) {
    cell <- raw[proto_idx[d]]
    if (cell == 3L) next
    wt <- if (cell == 2L) 32 else if (cell == 0L) 24 else 9
    diff <- (d - heading) %% 8L
    if (diff == 0L) wt <- wt + 30 else if (diff == 1L || diff == 7L) wt <- wt + 14
    valid <- c(valid, d)
    weights <- c(weights, wt)
  }

  if (length(valid) == 0L) {
    cat("STAY\n")
  } else {
    chosen <- if (length(valid) == 1L) valid[1L] else sample(valid, 1L, prob = weights)
    heading <- chosen
    cell <- raw[proto_idx[chosen]]
    if (energy >= 4L && ((cell == 2L && runif(1L) < 0.50) || runif(1L) < 0.22)) {
      cat("DASH ", dirs[chosen], "\n", sep = "")
    } else {
      cat(dirs[chosen], "\n", sep = "")
    }
  }
  flush(stdout())
}
close(con)
