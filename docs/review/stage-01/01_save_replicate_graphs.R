review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
library(ggplot2)

# Open group4.Rproj before sourcing this file. Exports go outside the shared repository.
tz_local <- "Europe/Berlin"
records <- read.csv("output/master/loggers_15min.csv",
                    colClasses = c(serial = "character"))
records$time <- as.POSIXct(records$datetime_CET, format = "%Y-%m-%d %H:%M",
                           tz = tz_local)
records$plot <- factor(records$plot, levels = c("N-C", "N-D", "S-C", "S-D"))
expected <- seq(as.POSIXct("2026-11-26 18:00", tz = tz_local),
                as.POSIXct("2026-12-10 09:00", tz = tz_local), by = "15 min")
by_sensor <- split(records$time, records$serial)
stopifnot(length(by_sensor) == 28, !anyNA(records$plot),
          all(vapply(by_sensor, function(x) identical(as.numeric(sort(x)),
                                                     as.numeric(expected)), logical(1))))

draw_series <- function(device, column, title, unit, separate = TRUE) {
  d <- records[records$instrument == device, ]
  d$value <- d[[column]]
  pendant <- device == "HOBO Pendant"
  stopifnot(is.numeric(d$value), all(is.finite(d$value)),
            all(table(d$plot) == length(expected) * (if (pendant) 1 else 3)))
  d$sensor <- if (pendant) "Single sensor" else paste("Rep", d$replicate)
  d$panel <- paste(d$sensor, d$serial, sep = "  |  ")
  p <- ggplot(d, aes(time, value, group = serial, colour = sensor)) +
    geom_line(linewidth = 0.35) +
    scale_colour_manual(values = c("Rep 1" = "#0072B2", "Rep 2" = "#D55E00",
                                   "Rep 3" = "#00865F", "Single sensor" = "#355C87")) +
    scale_x_datetime(date_breaks = "3 days", date_labels = "%d %b",
                     timezone = tz_local) +
    labs(title = title, subtitle = paste(device, " |  15-minute observations"),
         x = "Local time (CET), 2026", y = unit, colour = NULL) +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank(), strip.text = element_text(face = "bold"),
          legend.position = "bottom", axis.text.x = element_text(angle = 35, hjust = 1))
  if (pendant || separate) {
    p + facet_wrap(vars(plot, panel), ncol = if (pendant) 2 else 3) +
      guides(colour = "none")
  } else {
    p + facet_wrap(vars(plot), ncol = 2)
  }
}

make_graphs <- function(separate = TRUE) {
  tom <- "TOMST TMS-4"
  pro <- "HOBO Pro v2"
  pen <- "HOBO Pendant"
  temp <- "Temperature (deg C)"
  list(
    air15 = draw_series(tom, "air_temp_15cm_C", "Air at +15 cm", temp, separate),
    surface = draw_series(tom, "surface_temp_C", "Near surface at +2 cm", temp, separate),
    soil = draw_series(tom, "soil_temp_6cm_C", "Soil at -6 cm", temp, separate),
    moisture = draw_series(tom, "soil_moisture_raw_counts", "Soil moisture signal", "Raw counts", separate),
    air1m = draw_series(pro, "air_temp_1m_C", "Air at 1 m", temp, separate),
    rh = draw_series(pro, "rel_humidity_1m_pct", "Relative humidity at 1 m", "RH (%)", separate),
    air2m = draw_series(pen, "air_temp_2m_C", "Temperature at 2 m", temp),
    light = draw_series(pen, "light_2m_lux", "Illuminance at 2 m", "Light (lux)")
  )
}

graphs <- make_graphs()
export_root <- file.path(review_home,"Stage_01")
output_dir <- file.path(export_root, format(Sys.time(), "%Y-%m-%d_%H-%M-%S"))
if (!dir.create(output_dir, recursive = TRUE)) stop("Cannot create a new export folder.")
for (i in seq_along(graphs)) {
  filename <- sprintf("%02d_%s.png", i, names(graphs)[i])
  ggsave(file.path(output_dir, filename), plot = graphs[[i]],
         device = "png", width = 16, height = if (i <= 6) 11 else 8,
         units = "in", dpi = 300, bg = "white")
  if (interactive()) print(graphs[[i]])
  message("Saved ", filename)
}
message("Graphs saved to ", output_dir)
if (interactive() && .Platform$OS.type == "windows") shell.exec(normalizePath(output_dir))
