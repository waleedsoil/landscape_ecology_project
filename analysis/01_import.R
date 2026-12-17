# Raw logger files -> one long table: plot, replicate, instrument, time (CET), variable, value.
source("R/functions.R")

loggers <- read_csv("data/loggers.csv", show_col_types = FALSE)

read_logger <- function(i) {
  l <- loggers[i, ]
  file <- file.path("data", l$file)
  d <- switch(l$instrument,
    "TOMST TMS-4"  = read_tomst(file),
    "HOBO Pro v2"  = read_hobo(file, c("t_1m", "rh_1m")),
    "HOBO Pendant" = read_hobo(file, c("t_2m", "light")),
    stop("unknown instrument: ", l$instrument))
  d |>
    pivot_longer(-time, names_to = "variable") |>
    mutate(plot = plot_id(l$plot), replicate = coalesce(l$replicate, 1), serial = l$serial, instrument = l$instrument)
}

readings <- bind_rows(lapply(seq_len(nrow(loggers)), read_logger))

stopifnot(n_distinct(readings$serial) == 28,
          !anyNA(readings$time), !anyNA(readings$value),
          min(readings$time) < indoor[1], max(readings$time) >= series_end)

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
saveRDS(readings, "output/readings.rds")
