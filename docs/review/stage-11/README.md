# Stage 11 · Station weather and events

DWD CDC station 01691 provides provisional regional context. See the [archive audit](11A_station_audit.csv). No complete clear day met the daytime rule. Use the archived hourly table by default or set STAGE11_DWD to the folder containing the five original ZIPs.

## Review files

[All stages and run instructions](../) · Preliminary results for these four stands only.

### R scripts in run order

- [01_Stage_11.R](01_Stage_11.R)

### R figures

- [11B_Station_weather_CET.png](11B_Station_weather_CET.png)
- [11C_D_Matched_days.png](11C_D_Matched_days.png)
- [11E_05_December_CET.png](11E_05_December_CET.png)
- [11F_Station_precipitation_and_sensor_changes.png](11F_Station_precipitation_and_sensor_changes.png)
- [11G_Forest_minus_station.png](11G_Forest_minus_station.png)
- [11H_I_Light_contrasts_lux.png](11H_I_Light_contrasts_lux.png)

### Tables

- [11A_exact_hours.csv](11A_exact_hours.csv)
- [11A_sensor_QC.csv](11A_sensor_QC.csv)
- [11A_station_audit.csv](11A_station_audit.csv)
- [11A_weather_CET.csv](11A_weather_CET.csv)
- [11B_forest_15min.csv](11B_forest_15min.csv)
- [11C_weather_classes.csv](11C_weather_classes.csv)
- [11D_class_summary.csv](11D_class_summary.csv)
- [11D_daily_plot_metrics.csv](11D_daily_plot_metrics.csv)
- [11E_day_extremes.csv](11E_day_extremes.csv)
- [11E_Dec05_15min.csv](11E_Dec05_15min.csv)
- [11F_response_sensitivity.csv](11F_response_sensitivity.csv)
- [11F_sensor_traces.csv](11F_sensor_traces.csv)
- [11F_wet_reports.csv](11F_wet_reports.csv)
- [11G_daily_offsets.csv](11G_daily_offsets.csv)
- [11G_hourly_range_comparison.csv](11G_hourly_range_comparison.csv)
- [11G_offsets.csv](11G_offsets.csv)
- [11H_daily_contrasts.csv](11H_daily_contrasts.csv)
- [11I_exploratory_rank_correlations.csv](11I_exploratory_rank_correlations.csv)
- [11I_leave_one_day_out.csv](11I_leave_one_day_out.csv)
