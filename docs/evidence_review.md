# Weather evidence review

**Prepared by:** Muhammad (GitHub: `Abakar946`)

**Project revision:** `2f7e44f` (`main` at the time this review began)
**Purpose:** Provide station evidence for the 27 November–9 December 2026 comparisons and flag source, time, unit and coverage limits. This review does not define clear days.

## Project match

The project compares 13 complete days, 27 November through 9 December 2026. The logger record runs from 26 November 18:00 to 10 December 09:00 CET. In `analysis/02_daily.R`, the daytime light statistic uses timestamps with local hour `>= 8` and `< 16`. The matching weather summary below therefore uses DWD hourly observations at 08:00 through 15:00 CET on each of those same 13 dates.

Convert DWD timestamps from UTC to `Europe/Berlin`. The comparison period is 26 November 17:00 UTC through 10 December 08:00 UTC, inclusive. Germany is on CET (UTC+1) throughout these winter dates; no daylight-saving shift occurs in this interval.

## Preferred station source: hourly total cloud cover

| Item | Finding |
|---|---|
| Provider and source | Deutscher Wetterdienst (DWD), hourly cloudiness observations, `recent` archive; station product `stundenwerte_N_01691_akt.zip` |
| Station | Göttingen, DWD station 01691; metadata coordinates 51.5002° N, 9.9507° E; elevation 167.42 m |
| Product file | `produkt_n_stunde_20250615_20261216_01691.txt` |
| Coverage in product | 15 June 2025–16 December 2026; timestamps are UTC |
| Variable and unit | `V_N`, total cloud cover in eighths (`0` to `8`); `-999` is the missing-value sentinel |
| Study-window match | 328 expected hourly records from 26 November 18:00 CET through 10 December 09:00 CET; 328 found, 328 unique, no duplicates, and no missing timestamps in this interval |
| Range check | All 328 cloud values are in the valid 0–8 range; no missing sentinel occurs in the study interval |
| DWD quality flag | `QN_8=1` on all 328 records. This is formal control only; the `recent` product is preliminary and has not completed DWD quality control. Treat values and summaries as provisional. |

The current station metadata identifies the location as Göttingen and places it at 51.5002° N, 9.9507° E. The project logger inventory records plot labels and instrument positions but not plot coordinates, so the station-to-plot distance and representativeness cannot be checked from the repository. Station cloud cover is a regional weather proxy, not a measurement of light under each forest canopy.

### Descriptive daily summary aligned to project daytime hours

Each value below is the mean of eight hourly cloud-cover observations at 08:00–15:00 CET. The maximum possible value is 8 eighths. No clear-day labels or threshold have been applied.

| Date (2026) | Valid hourly values | Mean cloud cover (eighths) |
|---|---:|---:|
| 27 Nov | 8 | 7.88 |
| 28 Nov | 8 | 7.88 |
| 29 Nov | 8 | 7.88 |
| 30 Nov | 8 | 8.00 |
| 1 Dec | 8 | 8.00 |
| 2 Dec | 8 | 8.00 |
| 3 Dec | 8 | 8.00 |
| 4 Dec | 8 | 7.88 |
| 5 Dec | 8 | 5.88 |
| 6 Dec | 8 | 8.00 |
| 7 Dec | 8 | 7.88 |
| 8 Dec | 8 | 7.88 |
| 9 Dec | 8 | 7.88 |

Across all 328 hourly observations in the complete logger window, 289 report 8/8 cloud cover. The lower daytime mean on 5 December is evidence for Pramodya to consider alongside a rule chosen independently of the plot-light results. Its eight values are 8, 8, 8, 8, 7, 6, 1 and 1 eighths. The preliminary quality flag means the table should not be presented as final validated weather classification.

## Sunshine record availability

DWD's hourly station sunshine archive (`stundenwerte_SD_01691_akt.zip`) contains `produkt_sd_stunde_20250615_20260615_01691.txt`, covering 15 June 2025 through 15 June 2026. It has no station sunshine observations for the November–December 2026 project window. Do not report station sunshine duration for these study dates from this file. A separate gridded product would need its own spatial, temporal and quality review before being considered as a substitute.

## Other downloaded candidate checked

The local daily file named `Reinshof_WeatherData_1981-2025.csv` contains daily precipitation (mm), global radiation (kJ m⁻² d⁻¹), minimum and maximum temperature (°C), and wind speed (m s⁻¹). Its actual records run from 1 January 1981 through 31 August 2025. It does not cover the project window and must not be used to classify its days. The `Lysimeter_station.zip` found alongside it contains papers and a file list, not weather observations.

## QC conclusion and handoff

- The Göttingen hourly cloud-cover series passes structural checks for the project interval: expected row count, unique hourly timestamps, valid values and a direct match to the project's CET daytime window.
- Scientific QC remains provisional because every in-window `QN_8` value is 1 (formal control only).
- Station sunshine data do not cover the study period. The older Reinshof daily series also does not cover it.
- No clear-day threshold is assigned here. Pramodya should select and document a weather-only rule before comparing clear-day and all-day plot results. Keep the 13-day analysis as the baseline and disclose the provisional station QC and proxy limitation.
- No existing logger files in `data/raw/`, analysis scripts, generated tables, figures or result files were altered. At the user's request, the original DWD cloudiness and sunshine archives were added byte-for-byte under [`data/raw/weather/`](../data/raw/weather/). The sunshine archive is included only to document coverage; it has no records for the study window.

## Sources

- DWD [hourly cloudiness recent archive](https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/cloudiness/recent/) and [cloudiness dataset description](https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/cloudiness/DESCRIPTION_obsgermany_climate_hourly_cloudiness_en.pdf).
- DWD [hourly sunshine recent archive](https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/sun/recent/).
- DWD CDC OpenData [terms of use (CC BY 4.0)](https://opendata.dwd.de/climate_environment/CDC/Terms_of_use.pdf); attribution details and source-file hashes are recorded in [`data/raw/weather/README.md`](../data/raw/weather/README.md).
- DWD station geography and parameter metadata were read from the metadata files distributed in the station archives. Files were retrieved on 17 December 2026.
- Project alignment checked against `R/functions.R`, `analysis/02_daily.R`, `analysis/04_compare.R`, `data/loggers.csv`, and `docs/analysis-start.md` at project revision `2f7e44f`.
