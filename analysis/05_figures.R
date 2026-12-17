# Poster figures as 300 dpi PNG at print size, ready to drop into PowerPoint or Canva.
source("R/functions.R")
readings <- readRDS("output/readings.rds")
values <- read_csv("output/tables/plot_means.csv", show_col_types = FALSE)
ph <- read_csv("output/tables/soil_ph.csv", show_col_types = FALSE)
horizon <- read_csv("output/tables/soil_horizon.csv", show_col_types = FALSE)
texture <- read_csv("output/tables/soil_texture.csv", show_col_types = FALSE)

dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)
save_fig <- function(plot, name, width = 30, height = 18)
  ggsave(sprintf("output/figures/%s.png", name), plot, width = width, height = height, units = "cm", dpi = 300, bg = "white")
theme_set(theme_bw(base_size = 16) + theme(panel.grid.minor = element_blank(), legend.position = "bottom"))

labels <- c(light = "Light at 2 m (lux)", t_1m = "Air temperature 1 m (°C)",
            t_surface = "Surface temperature (°C)", t_soil = "Soil temperature −6 cm (°C)")
series <- readings |>
  filter(variable %in% names(labels), time >= series_start, time <= series_end) |>
  mutate(Forest = forest(plot), Aspect = aspect(plot), what = factor(labels[variable], levels = labels))

lines_by_plot <- list(
  geom_line(linewidth = 0.6), scale_colour_manual(values = colours),
  facet_wrap(~what, ncol = 1, scales = "free_y"), labs(y = NULL, colour = NULL, linetype = NULL))

over_time <- series |>
  summarise(value = mean(value), .by = c(what, plot, Forest, Aspect, time))
save_fig(ggplot(over_time, aes(time, value, colour = Forest, linetype = Aspect)) + lines_by_plot + labs(x = NULL),
         "1_time_series", 36, 30)

by_hour <- series |>
  filter(as.Date(time, tz = tz) %in% full_days) |>
  mutate(hour = hour(time) + minute(time) / 60) |>
  summarise(value = mean(value), .by = c(what, plot, Forest, Aspect, hour))
save_fig(ggplot(by_hour, aes(hour, value, colour = Forest, linetype = Aspect)) + lines_by_plot +
           scale_x_continuous(breaks = seq(0, 24, 3)) + labs(x = "Hour of day (CET), mean of 13 days"),
         "2_daily_course", 24, 30)

names_2x2 <- c(open = "Sky fraction (%)", lgt = "Daytime light (lux)", tair = "Air temp. range 1 m (K)",
               tsur = "Surface temp. range (K)", tsoil = "Soil temp. range (K)", rh = "Relative humidity (%)",
               smo = "Soil moisture (raw counts)", ohz = "Litter + O-horizon (cm)")
panel <- values |>
  filter(id %in% names(names_2x2)) |>
  mutate(Forest = forest(plot), Aspect = aspect(plot), what = factor(names_2x2[id], levels = names_2x2))
dodge <- position_dodge(0.25)
save_fig(ggplot(panel, aes(Aspect, value_mean, colour = Forest, group = Forest)) +
           geom_line(position = dodge) + geom_point(size = 3, position = dodge) +
           geom_errorbar(aes(ymin = value_mean - sd, ymax = value_mean + sd), width = 0.15, position = dodge) +
           scale_colour_manual(values = colours) + facet_wrap(~what, ncol = 4, scales = "free_y") +
           labs(x = NULL, y = NULL, colour = NULL, caption = "Bars: SD between the three loggers of a plot"),
         "3_plot_comparison", 36, 20)

ph_plot <- ggplot(mutate(ph, Forest = forest(plot), depth = factor(depth, levels = c("0-5 cm", "5-15 cm"))),
                  aes(plot, ph, colour = Forest)) +
  geom_point(size = 3, position = position_jitter(width = 0.08, height = 0, seed = 1)) +
  stat_summary(fun = mean, geom = "crossbar", width = 0.5, linewidth = 0.3) +
  scale_colour_manual(values = colours) + facet_wrap(~depth) + labs(x = NULL, y = "pH (water)", colour = NULL)
save_fig(ph_plot, "4_soil_ph", 24, 12)

o_long <- horizon |>
  pivot_longer(c(litter_cm, o_cm), names_to = "layer", values_drop_na = TRUE) |>
  mutate(Forest = forest(plot), layer = recode(layer, litter_cm = "Litter", o_cm = "O-horizon"))
save_fig(ggplot(o_long, aes(plot, value, colour = Forest)) + geom_point(size = 3) +
           stat_summary(fun = mean, geom = "crossbar", width = 0.5, linewidth = 0.3) +
           scale_colour_manual(values = colours) + facet_wrap(~layer) + labs(x = NULL, y = "Thickness (cm)", colour = NULL),
         "5_o_layer", 24, 12)

save_fig(ggplot(texture, aes(plot, factor(replicate, levels = 4:1))) +
           geom_tile(fill = "grey92", colour = "white") + geom_text(aes(label = texture), size = 4.2) +
           labs(x = NULL, y = "Replicate"),
         "6_texture", 24, 10)
