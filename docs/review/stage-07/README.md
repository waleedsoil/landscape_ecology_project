# Stage 7 · Soil moisture and wetting

Follow raw TOMST counts through wetting, drying and threshold checks. All 12 probes rose in the 16–17 CET window on 9 December. Rain at the station cannot establish throughfall at each plot. Calibration remains open.

## Review files

[All stages and run instructions](../) · Preliminary results for these four stands only.

### R scripts in run order

- [01_Stage_07_Soil_Moisture.R](01_Stage_07_Soil_Moisture.R)
- [02_Stage_07B_Precipitation.R](02_Stage_07B_Precipitation.R)
- [03_Stage_07C_F.R](03_Stage_07C_F.R)
- [04_Stage_07H.R](04_Stage_07H.R)

### R figures

- [Stage_07_Soil_Moisture/01_sensors.png](Stage_07_Soil_Moisture/01_sensors.png)
- [Stage_07_Soil_Moisture/02_spatial.png](Stage_07_Soil_Moisture/02_spatial.png)
- [Stage_07_Soil_Moisture/03_daily.png](Stage_07_Soil_Moisture/03_daily.png)
- [Stage_07_Soil_Moisture/04_event_days.png](Stage_07_Soil_Moisture/04_event_days.png)
- [Stage_07_Soil_Moisture/05_baseline_changes.png](Stage_07_Soil_Moisture/05_baseline_changes.png)
- [Stage_07B_Precipitation/december.png](Stage_07B_Precipitation/december.png)
- [Stage_07B_Precipitation/episodes.png](Stage_07B_Precipitation/episodes.png)
- [Stage_07B_Precipitation/full.png](Stage_07B_Precipitation/full.png)
- [Stage_07B_Precipitation/pulses.png](Stage_07B_Precipitation/pulses.png)
- [Stage_07B_Precipitation/spatial_SD.png](Stage_07B_Precipitation/spatial_SD.png)
- [Stage_07C_F/7C_daily.png](Stage_07C_F/7C_daily.png)
- [Stage_07C_F/7D_contrast.png](Stage_07C_F/7D_contrast.png)
- [Stage_07C_F/7E_response.png](Stage_07C_F/7E_response.png)
- [Stage_07C_F/7F_individual.png](Stage_07C_F/7F_individual.png)
- [Stage_07C_F/7F_variability.png](Stage_07C_F/7F_variability.png)
- [Stage_07H/07_contrasts.png](Stage_07H/07_contrasts.png)
- [Stage_07H/08_paired.png](Stage_07H/08_paired.png)

### Tables

- [Stage_07_Soil_Moisture/01_sensor_days.csv](Stage_07_Soil_Moisture/01_sensor_days.csv)
- [Stage_07_Soil_Moisture/02_plot_days.csv](Stage_07_Soil_Moisture/02_plot_days.csv)
- [Stage_07_Soil_Moisture/03_period_summary.csv](Stage_07_Soil_Moisture/03_period_summary.csv)
- [Stage_07_Soil_Moisture/04_windows.csv](Stage_07_Soil_Moisture/04_windows.csv)
- [Stage_07_Soil_Moisture/05_sensor_events.csv](Stage_07_Soil_Moisture/05_sensor_events.csv)
- [Stage_07_Soil_Moisture/06_plot_events.csv](Stage_07_Soil_Moisture/06_plot_events.csv)
- [Stage_07_Soil_Moisture/07_event_curves.csv](Stage_07_Soil_Moisture/07_event_curves.csv)
- [Stage_07B_Precipitation/01_station_hourly.csv](Stage_07B_Precipitation/01_station_hourly.csv)
- [Stage_07B_Precipitation/02_precipitation_episodes.csv](Stage_07B_Precipitation/02_precipitation_episodes.csv)
- [Stage_07B_Precipitation/03_sensor_changes.csv](Stage_07B_Precipitation/03_sensor_changes.csv)
- [Stage_07B_Precipitation/04_plot_changes_and_spatial_SD.csv](Stage_07B_Precipitation/04_plot_changes_and_spatial_SD.csv)
- [Stage_07B_Precipitation/05_candidate_response_times.csv](Stage_07B_Precipitation/05_candidate_response_times.csv)
- [Stage_07B_Precipitation/06_six_hour_declines.csv](Stage_07B_Precipitation/06_six_hour_declines.csv)
- [Stage_07B_Precipitation/07_relative_curves.csv](Stage_07B_Precipitation/07_relative_curves.csv)
- [Stage_07B_Precipitation/08_plot_means.csv](Stage_07B_Precipitation/08_plot_means.csv)
- [Stage_07C_F/7C_daily_plots.csv](Stage_07C_F/7C_daily_plots.csv)
- [Stage_07C_F/7C_daily_sensors.csv](Stage_07C_F/7C_daily_sensors.csv)
- [Stage_07C_F/7C_day_selection.csv](Stage_07C_F/7C_day_selection.csv)
- [Stage_07C_F/7D_diurnal.csv](Stage_07C_F/7D_diurnal.csv)
- [Stage_07C_F/7D_station.csv](Stage_07C_F/7D_station.csv)
- [Stage_07C_F/7E_pulses.csv](Stage_07C_F/7E_pulses.csv)
- [Stage_07C_F/7F_pairs.csv](Stage_07C_F/7F_pairs.csv)
- [Stage_07H/01_plot_days.csv](Stage_07H/01_plot_days.csv)
- [Stage_07H/02_daily_contrasts.csv](Stage_07H/02_daily_contrasts.csv)
- [Stage_07H/03_effects_and_sensitivity.csv](Stage_07H/03_effects_and_sensitivity.csv)
- [Stage_07H/04_pulses.csv](Stage_07H/04_pulses.csv)
- [Stage_07H/05_paired_rises.csv](Stage_07H/05_paired_rises.csv)
- [Stage_07H/06_window_sensitivity.csv](Stage_07H/06_window_sensitivity.csv)
