# One master file of the cleaned data: every logger record of the compared period, the soil samples,
# the plot means and a column dictionary. CSV copies next to the Excel file.
source("R/functions.R")
library(writexl)
readings <- readRDS("output/readings.rds")

units <- c(t_1m = "air_temp_1m_C", rh_1m = "rel_humidity_1m_pct", t_2m = "air_temp_2m_C", light = "light_2m_lux",
           t_air15 = "air_temp_15cm_C", t_surface = "surface_temp_C", t_soil = "soil_temp_6cm_C",
           moist_raw = "soil_moisture_raw_counts")

loggers_15min <- readings |>
  filter(time >= series_start, time <= series_end) |>
  mutate(variable = unname(units[variable])) |>
  pivot_wider(names_from = variable, values_from = value) |>
  arrange(instrument, plot, replicate, time) |>
  mutate(datetime_CET = format(time, "%Y-%m-%d %H:%M"), forest = forest(plot), aspect = aspect(plot),
         plot = as.character(plot), replicate = ifelse(instrument == "HOBO Pendant", NA, replicate)) |>
  select(datetime_CET, plot, aspect, forest, replicate, instrument, serial, all_of(unname(units)))

# Every logger must have one record per 15 minutes, and values must be physically plausible.
expected <- length(seq(series_start, series_end, by = "15 min"))
temps <- loggers_15min |> select(matches("_C$"))
stopifnot(all(count(loggers_15min, serial)$n == expected),
          !anyDuplicated(loggers_15min[c("serial", "datetime_CET")]),
          all(temps > -15 & temps < 20, na.rm = TRUE),
          all(between(loggers_15min$rel_humidity_1m_pct, 30, 100), na.rm = TRUE),
          all(loggers_15min$light_2m_lux >= 0, na.rm = TRUE))

ph <- read_csv("output/tables/soil_ph.csv", show_col_types = FALSE) |>
  mutate(depth = recode(depth, "0-5 cm" = "ph_water_0_5cm", "5-15 cm" = "ph_water_5_15cm")) |>
  pivot_wider(names_from = depth, values_from = ph)
soil <- ph |>
  left_join(read_csv("output/tables/soil_texture.csv", show_col_types = FALSE), by = c("plot", "replicate")) |>
  left_join(read_csv("output/tables/soil_horizon.csv", show_col_types = FALSE), by = c("plot", "replicate")) |>
  rename(o_horizon_cm = o_cm) |>
  mutate(aspect = aspect(plot), forest = forest(plot), .after = plot) |>
  arrange(plot, replicate)
stopifnot(nrow(soil) == 16, !anyNA(soil[c("ph_water_0_5cm", "ph_water_5_15cm", "texture")]))

plot_means <- read_csv("output/tables/plot_means.csv", show_col_types = FALSE) |> arrange(id, plot)

about <- tribble(
  ~column, ~meaning,
  "datetime_CET", "local winter time; TOMST converted from UTC, HOBO from GMT-1",
  "plot", "N/S = north or south slope, C/D = coniferous or deciduous",
  "replicate", "triangle corner (loggers) or soil sampling point; empty for the single Pendant",
  "air_temp_1m_C, rel_humidity_1m_pct", "HOBO Pro v2 on a tree, plastic rain shield",
  "air_temp_2m_C, light_2m_lux", "HOBO Pendant on the pole in the middle of the triangle",
  "air_temp_15cm_C, surface_temp_C, soil_temp_6cm_C", "TOMST TMS-4: +15 cm, +2 cm, -6 cm",
  "soil_moisture_raw_counts", "TOMST raw signal, not yet calibrated to volumetric water content",
  "ph_water_*", "soil pH measured in distilled water",
  "litter_cm, o_horizon_cm", "thickness in cm; empty = not measured",
  "period", paste("loggers:", format(series_start, "%d %b %H:%M"), "to", format(series_end, "%d %b %H:%M"), "CET, sensor offsets not applied"),
  "plot_means id", "lgt, tair, tsur, tsoil, rh, smo, open, ohz, ph1, ph2 as on the Predictions page; 13 full days")

dir.create("output/master", showWarnings = FALSE)
files <- file.path("output/master", c("loggers_15min.csv", "soil_samples.csv"))
xlsx <- "output/master/group4_master.xlsx"
write_csv(loggers_15min, files[1], na = "")
write_csv(soil, files[2], na = "")
# The Excel file embeds its creation time, so rewrite it only when the data or this script changed.
stamp <- "output/master/.source_md5"
now <- paste(tools::md5sum(c(files, "output/tables/plot_means.csv", "analysis/06_master.R")), collapse = " ")
if (!file.exists(xlsx) || !file.exists(stamp) || readLines(stamp) != now) {
  write_xlsx(list(about = about, loggers_15min = loggers_15min, soil_samples = soil, plot_means = plot_means), xlsx)
  writeLines(now, stamp)
}
