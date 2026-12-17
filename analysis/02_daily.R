# Sensor check from the indoor period, then daily statistics per logger.
source("R/functions.R")
readings <- readRDS("output/readings.rds")

# How far each sensor reads from the median of its kind while indoors. Reported, not applied.
offsets <- readings |>
  filter(time >= indoor[1], time <= indoor[2], variable %in% c("t_soil", "t_surface", "t_air15", "t_1m", "t_2m", "rh_1m")) |>
  summarise(indoor_mean = mean(value), .by = c(variable, plot, replicate, serial)) |>
  mutate(offset = indoor_mean - median(indoor_mean), .by = variable)
write_csv(offsets, "output/tables/sensor_offsets.csv")

daily <- readings |>
  mutate(date = as.Date(time, tz = tz)) |>
  filter(date %in% full_days) |>
  summarise(mean = mean(value), min = min(value), max = max(value), range = max - min,
            daytime = mean(value[hour(time) >= 8 & hour(time) < 16]), n = n(),
            .by = c(variable, plot, replicate, serial, date))

stopifnot(all(count(daily, variable, serial)$n == length(full_days)), min(daily$n) >= 92)
write_csv(daily, "output/tables/daily.csv")
