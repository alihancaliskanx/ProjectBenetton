# Levy Flight: short local clusters punctuated by heavy-tailed long straight flights
dirs      <- c("N", "NE", "E", "SE", "S", "SW", "W", "NW")
proto_idx <- c(1L, 5L, 2L, 6L, 3L, 7L, 4L, 8L)

con <- file("stdin", open = "r")
heading <- sample.int(8L, 1L)
flight_steps <- 1L
is_long_flight <- FALSE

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

  valid <- which(raw[proto_idx] != 3L)
  if (length(valid) == 0L) {
    cat("STAY\n")
    flush(stdout())
    next
  }

  if (flight_steps <= 0L || !(heading %in% valid)) {
    heading <- if (length(valid) == 1L) valid[1L] else sample(valid, 1L)
    # Pareto / heavy-tailed step length: mostly 1..2, occasionally 10..22 straight cells
    u <- runif(1L)
    if (u > 0.84) {
      flight_steps <- as.integer(round(8 + rexp(1L, rate = 0.14)))
      if (flight_steps > 24L) flight_steps <- 24L
      is_long_flight <- TRUE
    } else {
      flight_steps <- sample.int(2L, 1L)
      is_long_flight <- FALSE
    }
  }

  flight_steps <- flight_steps - 1L
  if (is_long_flight && energy >= 4L) {
    cat("DASH ", dirs[heading], "\n", sep = "")
  } else {
    cat(dirs[heading], "\n", sep = "")
  }
  flush(stdout())
}
close(con)
