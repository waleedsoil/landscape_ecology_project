review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# ============================================================
# STAGE 2 - SENSOR QUALITY AND REPLICATE AGREEMENT
# Landscape Ecology Project - Göttingen
# Pramodya Kumarage
# ============================================================

library(ggplot2)
library(dplyr)
library(tidyr)
library(readr)

# ============================================================
# 1. CREATE LOCAL OUTPUT FOLDER
# ============================================================

output_folder <- file.path(
  review_home,
  "Stage_02_Sensor_Quality",
  format(Sys.time(), "%Y-%m-%d_%H-%M-%S")
)

dir.create(
  output_folder,
  recursive = TRUE,
  showWarnings = FALSE
)

# ============================================================
# 2. IMPORT MASTER DATA
# ============================================================

data <- read_csv(
  "output/master/loggers_15min.csv",
  col_types = cols(
    datetime_CET = col_character(),
    serial = col_character()
  ),
  show_col_types = FALSE
)

data <- data %>%
  mutate(
    datetime_CET = as.POSIXct(
      datetime_CET,
      format = "%Y-%m-%d %H:%M",
      tz = "Europe/Berlin"
    ),

    plot = factor(
      plot,
      levels = c("N-C", "N-D", "S-C", "S-D")
    ),

    replicate = as.character(replicate)
  )

stopifnot(
  !anyNA(data$datetime_CET),
  n_distinct(data$serial) == 28
)

# ============================================================
# 3. CHECK DATA COMPLETENESS
# ============================================================

expected_times <- seq(
  as.POSIXct(
    "2026-11-26 18:00",
    tz = "Europe/Berlin"
  ),
  as.POSIXct(
    "2026-12-10 09:00",
    tz = "Europe/Berlin"
  ),
  by = "15 min"
)

expected_records <- length(expected_times)

completeness <- data %>%
  group_by(
    instrument,
    plot,
    replicate,
    serial
  ) %>%
  summarise(
    Expected = expected_records,

    Recorded = n(),

    Unique_times = n_distinct(datetime_CET),

    Missing_times = sum(
      !expected_times %in% datetime_CET
    ),

    Duplicate_times = n() -
      n_distinct(datetime_CET),

    Unexpected_times = sum(
      !datetime_CET %in% expected_times
    ),

    Completeness_percent = round(
      100 * sum(expected_times %in% datetime_CET) /
        expected_records,
      2
    ),

    .groups = "drop"
  )

print(completeness, n = Inf)

write_csv(
  completeness,
  file.path(
    output_folder,
    "01_Data_Completeness.csv"
  )
)

# ============================================================
# 4. DEFINE MEASUREMENTS
# ============================================================

variables <- data.frame(

  instrument = c(
    "TOMST TMS-4",
    "TOMST TMS-4",
    "TOMST TMS-4",
    "TOMST TMS-4",
    "HOBO Pro v2",
    "HOBO Pro v2",
    "HOBO Pendant",
    "HOBO Pendant"
  ),

  variable = c(
    "air_temp_15cm_C",
    "surface_temp_C",
    "soil_temp_6cm_C",
    "soil_moisture_raw_counts",
    "air_temp_1m_C",
    "rel_humidity_1m_pct",
    "air_temp_2m_C",
    "light_2m_lux"
  ),

  title = c(
    "Near-ground Air Temperature (+15 cm)",
    "Near-surface Temperature (+2 cm)",
    "Soil Temperature (-6 cm)",
    "Soil Moisture",
    "Air Temperature (+100 cm)",
    "Relative Humidity (+100 cm)",
    "Temperature (+200 cm)",
    "Light Intensity (+200 cm)"
  ),

  unit = c(
    "Temperature (°C)",
    "Temperature (°C)",
    "Temperature (°C)",
    "Moisture (raw counts)",
    "Temperature (°C)",
    "Relative humidity (%)",
    "Temperature (°C)",
    "Illuminance (lux)"
  ),

  stringsAsFactors = FALSE
)

# ============================================================
# 5. CHECK MISSING VALUES AND SENSOR SUMMARY
# ============================================================

sensor_summary <- list()

for (i in seq_len(nrow(variables))) {

  instrument_name <- variables$instrument[i]
  variable_name <- variables$variable[i]

  temp <- data %>%
    filter(instrument == instrument_name) %>%
    mutate(
      Value = .data[[variable_name]]
    ) %>%
    group_by(plot, replicate, serial) %>%
    summarise(

      Instrument = instrument_name,

      Measurement = variable_name,

      Observations = n(),

      Missing = sum(is.na(Value)),

      Minimum = min(Value, na.rm = TRUE),

      Maximum = max(Value, na.rm = TRUE),

      Mean = mean(Value, na.rm = TRUE),

      SD_over_time = sd(Value, na.rm = TRUE),

      .groups = "drop"
    )

  sensor_summary[[i]] <- temp
}

sensor_summary <- bind_rows(sensor_summary)

write_csv(
  sensor_summary,
  file.path(
    output_folder,
    "02_Individual_Sensor_Summary.csv"
  )
)

# Stop if data integrity issues are detected

if (
  any(completeness$Missing_times > 0) ||
  any(completeness$Duplicate_times > 0) ||
  any(completeness$Unexpected_times > 0) ||
  any(sensor_summary$Missing > 0)
) {
  stop(
    "Data quality issues detected. Review tables 01 and 02."
  )
}

# ============================================================
# 6. DEFINE GRAPH COLOURS
# ============================================================

rep_colours <- c(
  "1" = "#0072B2",
  "2" = "#D55E00",
  "3" = "#009E73"
)

# ============================================================
# 7. PREPARE RESULTS
# ============================================================

agreement_results <- list()
variability_results <- list()
deviation_results <- list()

graph_list <- list()
deviation_graphs <- list()

# ============================================================
# 8. COMPARE THREE REPLICATES FOR EACH MEASUREMENT
# ============================================================

# Pendant is excluded here because it has
# only one sensor per plot.

for (i in 1:6) {

  instrument_name <- variables$instrument[i]
  variable_name <- variables$variable[i]
  graph_title <- variables$title[i]
  unit_name <- variables$unit[i]

  df <- data %>%
    filter(instrument == instrument_name) %>%
    mutate(
      Value = .data[[variable_name]]
    ) %>%
    select(
      datetime_CET,
      plot,
      replicate,
      serial,
      Value
    )

  # Confirm three replicates per plot and timestamp

  replicate_check <- df %>%
    group_by(plot, datetime_CET) %>%
    summarise(
      number = n(),
      distinct_replicates = n_distinct(replicate),
      .groups = "drop"
    )

  stopifnot(
    all(replicate_check$number == 3),
    all(replicate_check$distinct_replicates == 3),
    setequal(unique(df$replicate), c("1", "2", "3"))
  )

  # ==========================================================
  # 9. OVERLAID REPLICATE TIME SERIES
  # ==========================================================

  p <- ggplot(
    df,
    aes(
      x = datetime_CET,
      y = Value,
      colour = replicate,
      group = serial
    )
  ) +

    geom_line(
      linewidth = 0.45,
      alpha = 0.8
    ) +

    facet_wrap(
      ~ plot,
      ncol = 2,
      scales = "fixed"
    ) +

    scale_colour_manual(
      values = rep_colours,
      labels = c(
        "Replicate 1",
        "Replicate 2",
        "Replicate 3"
      )
    ) +

    scale_x_datetime(
      date_breaks = "2 days",
      date_labels = "%d %b",
      timezone = "Europe/Berlin"
    ) +

    labs(
      title = graph_title,

      subtitle = paste(
        instrument_name,
        "| Replicate agreement | 15-minute observations"
      ),

      x = "Date and time (CET)",
      y = unit_name,
      colour = NULL
    ) +

    theme_bw(base_size = 13) +

    theme(
      plot.title = element_text(
        face = "bold",
        size = 17,
        hjust = 0.5
      ),

      plot.subtitle = element_text(
        hjust = 0.5
      ),

      strip.background = element_rect(
        fill = "#E8EEF2"
      ),

      strip.text = element_text(
        face = "bold",
        size = 13
      ),

      axis.text.x = element_text(
        angle = 45,
        hjust = 1
      ),

      panel.grid.minor = element_blank(),

      legend.position = "bottom"
    )

  graph_list[[i]] <- p

  print(p)

  ggsave(
    filename = file.path(
      output_folder,
      paste0(
        "Graph_",
        i,
        "_Agreement_",
        variable_name,
        ".png"
      )
    ),
    plot = p,
    width = 15,
    height = 9,
    dpi = 300,
    bg = "white"
  )

  # ==========================================================
  # 10. PAIRWISE SENSOR AGREEMENT
  # ==========================================================

  wide <- df %>%
    select(
      datetime_CET,
      plot,
      replicate,
      Value
    ) %>%
    pivot_wider(
      names_from = replicate,
      values_from = Value,
      names_prefix = "R"
    )

  pairs <- list(
    c("R1", "R2"),
    c("R1", "R3"),
    c("R2", "R3")
  )

  pair_results <- list()

  for (j in seq_along(pairs)) {

    a <- pairs[[j]][1]
    b <- pairs[[j]][2]

    pair_results[[j]] <- wide %>%
      group_by(plot) %>%
      summarise(

        Measurement = variable_name,

        Sensor_pair = paste(a, "-", b),

        N = n(),

        Pearson_r = cor(
          .data[[a]],
          .data[[b]]
        ),

        Mean_difference = mean(
          .data[[a]] - .data[[b]]
        ),

        MAE = mean(
          abs(.data[[a]] - .data[[b]])
        ),

        RMSE = sqrt(
          mean(
            (.data[[a]] - .data[[b]])^2
          )
        ),

        .groups = "drop"
      )
  }

  agreement_results[[i]] <- bind_rows(
    pair_results
  )

  # ==========================================================
  # 11. SPATIAL VARIABILITY BETWEEN SENSORS
  # ==========================================================

  spatial <- df %>%
    group_by(plot, datetime_CET) %>%
    summarise(

      Plot_mean = mean(Value),

      Spatial_SD = sd(Value),

      Sensor_range = max(Value) - min(Value),

      .groups = "drop"
    )

  variability_results[[i]] <- spatial %>%
    group_by(plot) %>%
    summarise(

      Measurement = variable_name,

      Mean_spatial_SD = mean(Spatial_SD),

      Median_spatial_SD = median(Spatial_SD),

      Maximum_spatial_SD = max(Spatial_SD),

      Mean_sensor_range = mean(Sensor_range),

      Maximum_sensor_range = max(Sensor_range),

      .groups = "drop"
    )

  # ==========================================================
  # 12. DEVIATION FROM PLOT MEAN
  # ==========================================================

  deviation <- df %>%
    group_by(plot, datetime_CET) %>%
    mutate(
      Plot_mean = mean(Value),
      Deviation = Value - Plot_mean
    ) %>%
    ungroup()

  deviation_results[[i]] <- deviation %>%
    group_by(plot, replicate, serial) %>%
    summarise(

      Measurement = variable_name,

      Mean_deviation = mean(Deviation),

      Mean_absolute_deviation = mean(
        abs(Deviation)
      ),

      SD_deviation = sd(Deviation),

      .groups = "drop"
    )

  # ==========================================================
  # 13. DEVIATION GRAPHS
  # ==========================================================

  p_dev <- ggplot(
    deviation,
    aes(
      x = datetime_CET,
      y = Deviation,
      colour = replicate,
      group = serial
    )
  ) +

    geom_hline(
      yintercept = 0,
      linetype = "dashed",
      colour = "black"
    ) +

    geom_line(
      linewidth = 0.4,
      alpha = 0.8
    ) +

    facet_wrap(
      ~ plot,
      ncol = 2,
      scales = "fixed"
    ) +

    scale_colour_manual(
      values = rep_colours,
      labels = c(
        "Replicate 1",
        "Replicate 2",
        "Replicate 3"
      )
    ) +

    scale_x_datetime(
      date_breaks = "2 days",
      date_labels = "%d %b",
      timezone = "Europe/Berlin"
    ) +

    labs(
      title = paste(
        "Deviation from plot mean:",
        graph_title
      ),

      subtitle = paste(
        instrument_name,
        "| Individual sensor minus plot mean"
      ),

      x = "Date and time (CET)",

      y = paste("Deviation:", unit_name),

      colour = NULL
    ) +

    theme_bw(base_size = 13) +

    theme(
      plot.title = element_text(
        face = "bold",
        hjust = 0.5
      ),

      plot.subtitle = element_text(
        hjust = 0.5
      ),

      strip.text = element_text(
        face = "bold"
      ),

      axis.text.x = element_text(
        angle = 45,
        hjust = 1
      ),

      panel.grid.minor = element_blank(),

      legend.position = "bottom"
    )

  deviation_graphs[[i]] <- p_dev

  print(p_dev)

  ggsave(
    filename = file.path(
      output_folder,
      paste0(
        "Graph_",
        i,
        "_Deviation_",
        variable_name,
        ".png"
      )
    ),
    plot = p_dev,
    width = 15,
    height = 9,
    dpi = 300,
    bg = "white"
  )
}

# ============================================================
# 14. COMBINE AND SAVE ALL RESULTS
# ============================================================

agreement_results <- bind_rows(
  agreement_results
)

variability_results <- bind_rows(
  variability_results
)

deviation_results <- bind_rows(
  deviation_results
)

write_csv(
  agreement_results,
  file.path(
    output_folder,
    "03_Pairwise_Sensor_Agreement.csv"
  )
)

write_csv(
  variability_results,
  file.path(
    output_folder,
    "04_Spatial_Variability.csv"
  )
)

write_csv(
  deviation_results,
  file.path(
    output_folder,
    "05_Sensor_Deviations.csv"
  )
)

# ============================================================
# 15. DISPLAY RESULTS IN RSTUDIO
# ============================================================

print(agreement_results, n = Inf)
print(variability_results, n = Inf)
print(deviation_results, n = Inf)

# ============================================================
# 16. OPEN THE OUTPUT FOLDER
# ============================================================

message("Stage 2 completed successfully.")

message(
  "Results saved in: ",
  output_folder
)

if (interactive() && .Platform$OS.type == "windows") {
  shell.exec(normalizePath(output_folder))
}
