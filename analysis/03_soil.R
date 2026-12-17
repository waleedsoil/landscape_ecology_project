# Soil pH (in water), texture, litter and O-horizon thickness, one row per replicate.
source("R/functions.R")

sample_id <- function(x) tibble(plot = plot_id(substr(x, 1, 2)), replicate = as.integer(substr(x, 3, 3)))

ph <- read_excel("data/raw/soil/PH.xlsx")
ph <- bind_cols(sample_id(ph$`Sample ID`), depth = ifelse(ph$`Depth (cm)` == 5, "0-5 cm", "5-15 cm"), ph = ph$`Soil pH`)

texture <- read_excel("data/raw/soil/Texture.xlsx")
texture <- bind_cols(sample_id(texture$`Sample ID`), texture = texture$`Soil texture`)

# Empty cells were not measured, so means use the readings that exist.
horizon <- read_excel("data/raw/soil/Horizon description.xlsx")
names(horizon) <- c("site", "replicate", "litter_cm", "o_cm", "sheet_total", "observation")
horizon <- horizon |>
  fill(site) |>
  mutate(plot = plot_id(site)) |>
  select(plot, replicate, litter_cm, o_cm, observation)

stopifnot(nrow(ph) == 32, nrow(texture) == 16, nrow(horizon) == 16, !anyNA(ph), !anyNA(horizon$plot))

o_layer <- horizon |>
  summarise(n_litter = sum(!is.na(litter_cm)), n_o = sum(!is.na(o_cm)),
            litter_cm = mean(litter_cm, na.rm = TRUE), o_cm = mean(o_cm, na.rm = TRUE), .by = plot) |>
  mutate(total_cm = litter_cm + o_cm)

write_csv(ph, "output/tables/soil_ph.csv")
write_csv(texture, "output/tables/soil_texture.csv")
write_csv(horizon, "output/tables/soil_horizon.csv")
write_csv(o_layer, "output/tables/soil_o_layer.csv")
