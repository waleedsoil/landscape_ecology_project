review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 3 | Open group4.Rproj, then open this script and click Source.
# Keep this script outside analysis/. It reads the master CSV only.
library(ggplot2)
library(dplyr)

root <- Sys.getenv("STAGE3_EXPORT", unset = file.path(review_home, "Stage_03_Plot_Dynamics"))
out <- file.path(root, format(Sys.time(), "%Y-%m-%d_%H-%M-%S"))
src <- "output/master/loggers_15min.csv"
if (!file.exists(src)) stop("Open group4.Rproj in RStudio first.")
raw <- read.csv(src, colClasses = c(serial = "character"))
zone <- "Europe/Berlin"
raw$time <- as.POSIXct(raw$datetime_CET, format = "%Y-%m-%d %H:%M", tz = zone)
times <- seq(as.POSIXct("2026-11-26 18:00", tz = zone),
             as.POSIXct("2026-12-10 09:00", tz = zone), by = "15 min")
cols <- c("N-C"="#006B60", "N-D"="#3366BB", "S-C"="#CC5500", "S-D"="#8A428E")
raw$plot <- factor(raw$plot, levels = names(cols))
stopifnot(!anyNA(raw$plot), !anyNA(raw$serial), !anyNA(raw$time),
          n_distinct(raw$serial) == 28, all(raw$time %in% times),
          !anyDuplicated(raw[c("serial","time")]), nrow(raw) == 28 * length(times))

# Each row below defines one measurement. Pendant has one sensor per plot.
spec <- data.frame(
  field = c("air_temp_1m_C","air_temp_15cm_C","surface_temp_C","soil_temp_6cm_C",
            "soil_moisture_raw_counts","rel_humidity_1m_pct","air_temp_2m_C","light_2m_lux"),
  label = c("Air temperature at 1 m","Air temperature at +15 cm",
            "Near-surface temperature at +2 cm","Soil temperature at -6 cm",
            "Soil moisture signal","Relative humidity at 1 m",
            "Pendant temperature at 2 m","Illuminance at 2 m"),
  unit = c(rep("deg C",4),"raw counts","% RH","deg C","lux"),
  instrument = c("HOBO Pro v2",rep("TOMST TMS-4",4),"HOBO Pro v2",rep("HOBO Pendant",2)),
  count = c(rep(3,6),1,1))

# At each timestamp, average only sensors from the same plot and instrument.
series <- lapply(seq_len(nrow(spec)), function(i) {
  s <- spec[i,]
  d <- raw[raw$instrument == s$instrument,]
  d$value <- d[[s$field]]
  stopifnot(is.numeric(d$value), all(is.finite(d$value)),
            all(table(unique(d[c("plot","serial")])$plot) == s$count))
  z <- d %>% group_by(plot, time) %>%
    summarise(n_sensors = n(), plot_mean = mean(value),
              spatial_sd = sd(value), .groups = "drop")
  stopifnot(nrow(z) == 4 * length(times), all(z$n_sensors == s$count))
  mutate(z, measurement = s$field, unit = s$unit)
})
all_data <- bind_rows(series)
summary_table <- all_data %>% group_by(measurement, unit, plot) %>%
  summarise(n_times = n(), n_sensors = first(n_sensors),
            period_mean = mean(plot_mean), mean_spatial_sd = mean(spatial_sd),
            .groups = "drop")
if (!dir.create(out, recursive = TRUE)) stop("Could not create a new export folder.")
write.csv(mutate(all_data, time = format(time, "%Y-%m-%d %H:%M", tz = zone)) %>%
            rename(datetime_CET = time), file.path(out,"plot_series_15min.csv"),
          row.names = FALSE, na = "")
write.csv(summary_table, file.path(out,"period_summary.csv"), row.names = FALSE, na = "")

# A = within each plot. B = between plots. Shading is spatial SD, not a confidence interval.
style <- theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"), strip.text = element_text(face = "bold"),
        panel.grid.minor = element_blank(), legend.position = "bottom",
        axis.text.x = element_text(angle = 30, hjust = 1))
graphs <- list()
for (i in seq_along(series)) {
  s <- spec[i,]
  base <- ggplot(series[[i]], aes(time, plot_mean, colour = plot)) +
    scale_colour_manual(values = cols) +
    scale_x_datetime(date_breaks = "2 days", date_labels = "%d %b", timezone = zone) +
    labs(title = s$label, x = "Local date (CET), 2026", y = s$unit, colour = NULL,
         caption = paste(s$instrument, "| 26 Nov 18:00 to 10 Dec 09:00 | 15-minute observations")) + style
  key <- sprintf("%02d", i)
  if (s$count == 3) {
    graphs[[paste0(key,"A_",s$field)]] <- base +
      scale_fill_manual(values = cols) +
      geom_ribbon(aes(ymin = plot_mean - spatial_sd, ymax = plot_mean + spatial_sd,
                      fill = plot), colour = NA, alpha = 0.22) +
      geom_line(linewidth = 0.55) + facet_wrap(~plot, ncol = 2) +
      labs(subtitle = "Line = mean of 3 sensors per plot | Shading = +/- 1 spatial SD") +
      theme(legend.position = "none")
  }
  graphs[[paste0(key,"B_",s$field)]] <- base + geom_line(linewidth = 0.55, alpha = 0.85) +
    labs(subtitle = if (s$count == 3) "Plot means | 3 sensors per plot" else
           "One Pendant per plot | Spatial SD unavailable")
}

# Each point is the time average of the within-plot standard deviations.
vertical <- summary_table %>% filter(measurement %in% spec$field[1:4]) %>%
  mutate(position = factor(measurement, levels = rev(spec$field[1:4]),
                       labels = c("Soil -6 cm","Surface +2 cm","Air +15 cm","Air +1 m")))
graphs[["09_vertical_variability"]] <- ggplot(vertical,
    aes(mean_spatial_sd, position, colour = plot, group = plot)) +
  geom_point(size = 3) + facet_wrap(~plot, ncol = 2) +
  scale_colour_manual(values = cols) + expand_limits(x = 0) +
  labs(title = "How much did temperature vary between sensors?",
       subtitle = "Mean spatial SD over 1,309 timestamps | Three sensors per position in each plot",
       x = "Mean spatial SD (deg C)", y = NULL,
       caption = "Positions are categorical. This measures spatial variation, not daily amplitude.") +
  style + theme(legend.position = "none")

for (key in names(graphs)) {
  ggsave(file.path(out, paste0(key,".png")), plot = graphs[[key]],
         width = 13, height = 8, dpi = 300, bg = "white")
  if (interactive()) print(graphs[[key]])
  message("Saved ", key)
}
message("Finished. Files saved in ", out)
if (interactive() && .Platform$OS.type == "windows") shell.exec(normalizePath(out))
