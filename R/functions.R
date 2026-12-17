suppressPackageStartupMessages({
  library(readr); library(dplyr); library(tidyr); library(ggplot2); library(readxl); library(lubridate)
})

# A terminal session can start without UTF-8, which garbles the degree sign in figures.
if (!l10n_info()$`UTF-8`) invisible(Sys.setlocale("LC_CTYPE", "en_US.UTF-8"))

tz <- "Europe/Berlin"
at <- function(x) ymd_hm(x, tz = tz)

# Common record of all loggers: the last one went into the soil on 26 Nov at about 15:15,
# the first one came out on 10 Dec shortly after 09:00.
series_start <- at("2026-11-26 18:00")
series_end   <- at("2026-12-10 09:00")
# Daily statistics use whole days only.
full_days <- seq(as.Date("2026-11-27"), as.Date("2026-12-09"), by = 1)
# All loggers were recording indoors before installation.
indoor <- c(at("2026-11-24 18:00"), at("2026-11-26 06:00"))

plots <- c("N-C", "N-D", "S-C", "S-D")
plot_id <- function(x) factor(paste0(substr(x, 1, 1), "-", substr(x, 2, 2)), levels = plots)
colours <- c(Coniferous = "#1f6a44", Deciduous = "#c9650f")
forest <- function(plot) ifelse(endsWith(as.character(plot), "C"), "Coniferous", "Deciduous")
aspect <- function(plot) ifelse(startsWith(as.character(plot), "N"), "North", "South")

# TOMST TMS-4: timestamps are UTC. T1 = -6 cm, T2 = +2 cm, T3 = +15 cm.
read_tomst <- function(file) {
  x <- read_delim(file, ";", col_names = FALSE, show_col_types = FALSE)
  tibble(time = with_tz(ymd_hm(x$X2, tz = "UTC"), tz),
         t_soil = x$X4, t_surface = x$X5, t_air15 = x$X6, moist_raw = x$X7)
}

# HOBO exports are stamped GMT-01:00 ("Etc/GMT+1" is the R name for UTC-1).
read_hobo <- function(file, names) {
  x <- read_csv(file, skip = 1, col_types = cols(.default = col_character()), name_repair = "minimal")
  out <- tibble(time = with_tz(mdy_hms(x[[2]], tz = "Etc/GMT+1"), tz))
  for (i in seq_along(names)) out[[names[i]]] <- as.numeric(x[[i + 2]])
  filter(out, !is.na(.data[[names[1]]]))
}
