# Plot means, the three effects, and data/results.js for the Predictions page.
source("R/functions.R")
daily <- read_csv("output/tables/daily.csv", show_col_types = FALSE)
ph <- read_csv("output/tables/soil_ph.csv", show_col_types = FALSE)
o_layer <- read_csv("output/tables/soil_o_layer.csv", show_col_types = FALSE)
sky <- read_csv("data/raw/glama/sky_fraction.csv", show_col_types = FALSE)

# id on the website, logger variable, daily statistic, unit, label
wanted <- tribble(
  ~id,     ~variable,   ~stat,     ~unit, ~label,
  "lgt",   "light",     "daytime", "lux", "daytime light at 2 m",
  "tair",  "t_1m",      "range",   "K",   "daily air temperature range at 1 m",
  "tsur",  "t_surface", "range",   "K",   "daily surface temperature range",
  "tsoil", "t_soil",    "range",   "K",   "daily topsoil temperature range",
  "rh",    "rh_1m",     "mean",    "%",   "relative humidity at 1 m",
  "smo",   "moist_raw", "mean",    "raw", "soil moisture (uncalibrated TOMST counts)")

per_logger <- daily |>
  pivot_longer(c(mean, min, max, range, daytime), names_to = "stat") |>
  inner_join(wanted, by = c("variable", "stat")) |>
  summarise(value = mean(value), .by = c(id, unit, plot, serial))

soil <- bind_rows(
  ph |> mutate(id = ifelse(depth == "0-5 cm", "ph1", "ph2"), value = ph) |> select(id, plot, value),
  o_layer |> transmute(id = "ohz", plot, value = total_cm),
  sky |> transmute(id = "open", plot = plot_id(plot), value = sky_pct))

values <- bind_rows(per_logger, mutate(soil, plot = as.character(plot))) |>
  summarise(value_mean = mean(value), sd = sd(value), n = n(), .by = c(id, plot))
write_csv(arrange(values, id, plot), "output/tables/plot_means.csv")

effects <- values |>
  select(id, plot, value_mean) |>
  pivot_wider(names_from = plot, values_from = value_mean) |>
  transmute(id,
            aspect = (`S-C` + `S-D`) / 2 - (`N-C` + `N-D`) / 2,
            forest = (`N-C` + `S-C`) / 2 - (`N-D` + `S-D`) / 2,
            interaction = (`S-D` - `N-D`) - (`S-C` - `N-C`))
write_csv(effects, "output/tables/effects.csv")

units <- c(setNames(wanted$unit, wanted$id), open = "%", ohz = "cm", ph1 = "", ph2 = "")
js_line <- function(id) {
  v <- values[values$id == id, ]
  v <- v[match(plots, v$plot), ]
  cell <- ifelse(is.na(v$sd), sprintf("%.2f", v$value_mean), sprintf("[%.2f, %.2f]", v$value_mean, v$sd))
  sprintf("  %-6s { unit: '%s', %s }", paste0(id, ":"), units[[id]], paste0("'", plots, "': ", cell, collapse = ", "))
}
ids <- c("open", "lgt", "tair", "tsur", "tsoil", "rh", "smo", "ohz", "ph1", "ph2")
writeLines(c(
  "/* Written by analysis/04_compare.R. Do not edit by hand. [mean, SD] where a plot has several readings. */",
  "window.G4_RESULTS = {",
  "  note: 'Microclimate: means of 13 full days, 27 Nov – 9 Dec, clear days not yet separated. Soil moisture is uncalibrated. Canopy openness is the sky fraction of one phone photo per plot.',",
  "",
  paste0(sapply(ids, js_line), c(rep(",", length(ids) - 1), "")),
  "};"), "data/results.js", useBytes = TRUE)
