# Working on the analysis together

## Once per laptop
1. Install [R](https://cran.r-project.org), [RStudio](https://posit.co/download/rstudio-desktop/) and [GitHub Desktop](https://desktop.github.com).
2. In GitHub Desktop: sign in, then **File → Clone repository → URL**, `waleedsoil/landscape_ecology_project`.
3. Double-click `group4.Rproj` in the cloned folder. RStudio opens in the right place.
4. In the RStudio console: `source("R/setup.R")`

**Just want the data?** Open `output/master/group4_master.xlsx`; the `about` sheet explains every column. Do not edit it, copy it first.

## Every session
1. **GitHub Desktop: Fetch origin, then Pull.**
2. In RStudio, make your change.
3. `source("run_all.R")` and check it finishes without errors.
4. GitHub Desktop: write one line about what you changed, **Commit to main**, **Push origin**.

Sitting together on one laptop, only its owner needs to be signed in.

To push from your own laptop you need to be a collaborator: send your GitHub username to Waleed.

## Rules
- Never edit or re-save anything in `data/raw/` (opening a CSV in Excel and saving it changes the dates).
- One person per script at a time. Say in the group chat which one you have.
- `data/results.js` and `output/` are written by the scripts. Change the script, not the file.
- If GitHub Desktop reports a conflict, stop and ask before clicking anything.

## Where things are
| Script | Does | Writes |
|---|---|---|
| `analysis/01_import.R` | reads all loggers, converts clocks to CET | `output/readings.rds` |
| `analysis/02_daily.R` | indoor sensor check, daily statistics | `sensor_offsets.csv`, `daily.csv` |
| `analysis/03_soil.R` | pH, texture, litter and O-horizon | `soil_*.csv` |
| `analysis/04_compare.R` | plot means, aspect, forest and interaction effects | `plot_means.csv`, `effects.csv`, `data/results.js` |
| `analysis/05_figures.R` | poster figures (PNG, 300 dpi) | `output/figures/` |
| `analysis/06_master.R` | **the cleaned data in one file**, with units and checks | `output/master/group4_master.xlsx` + CSV |

Shared settings (time window, colours, plot names) are at the top of `R/functions.R`.

## Time
- Compared record: 26 Nov 18:00 to 10 Dec 09:00 CET.
- Daily statistics: the 13 full days 27 Nov to 9 Dec.
- HOBO files are stamped GMT−1 and TOMST files UTC; the import converts both.

## Open questions
- Which days were clear? H1 expects the aspect effect mainly on those, and this needs station weather data.
- Soil moisture is in raw TOMST counts until it is calibrated for texture.
- Species of the south conifer plot (larch drops its needles).
