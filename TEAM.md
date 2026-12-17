# Working on the analysis together

## Once per laptop
1. Install [R](https://cran.r-project.org), [RStudio](https://posit.co/download/rstudio-desktop/) and [GitHub Desktop](https://desktop.github.com).
2. In GitHub Desktop: sign in, then **File → Clone repository → URL**, `waleedsoil/landscape_ecology_project`.
3. Double-click `group4.Rproj` in the cloned folder. RStudio opens in the right place.
4. In the RStudio console: `source("R/setup.R")`
5. From Git Bash or a compatible shell in the project root, run `git config --local alias.brain '!bash scripts/brain.sh'` once, then `git brain --view`. Read [the laptop check and privacy details](BRAIN.md#check-that-laptops-agree) and [team rules](BRAIN.md#team-rules-for-people-and-assistants).
6. To share your status publicly, run `git brain --enable` once on your own laptop. Confirm the reported login is yours. Future `git brain` runs update the same issue comment. Check-ins use Perl with JSON::PP, curl and either a signed-in GitHub CLI or Git HTTPS credentials with issue write access. If sharing fails, check sign-in and issue #2. Never paste tokens into chat.

**Just want the data?** Open `output/master/group4_master.xlsx`; the `about` sheet explains every column. Do not edit it, copy it first.

## Every session
1. Read [the project brain](BRAIN.md). Fetch origin in GitHub Desktop, switch to main and pull with a clean working folder.
2. Agree on a task and files in the group chat or a GitHub issue. Create a new branch from main such as `pramodya/soil-ph`. Publish it so others can see it.
3. Edit and test your work. Review the Changes list and select only your intended source files. Commit to your branch with a specific summary. Push origin and open a pull request into main.
4. Ask a teammate to review. Coordinate merges with the person running the final analysis. If two people need the same script, take turns or agree on separate sections and review the combined diff.
5. Keep using your own GitHub accounts. Ask Waleed for collaborator access if you cannot publish a branch.

## Final run on amatulifa's laptop
- Agree on a short merge pause. Pull the approved main, record its commit ID, then create a fresh branch such as `amatulifa/results-01`.
- Close the Excel workbook. Open group4.Rproj, run `source("R/setup.R")` if dependencies changed, then `source("run_all.R")` in a fresh R session. Stop on errors. Inspect the tables, figures, workbook and website results.
- Select the intended changes in output/ (including output/master/.source_md5 if changed) and data/results.js. Leave output/readings.rds ignored. Never hand-edit generated files.
- Commit with a subject starting with `Final run:` followed by the tested main commit ID. Include checks and limitations in the body. Push and open a pull request. If inputs or scripts change before merge, incorporate them and rerun. Preserve the subject when merging. If outputs are unchanged, record the tested commit and checks in the PR or issue.
- After merge, tell everyone to pull main. For a submission, share a link to the exact merged commit. Keep a second copy of the submission outside the laptop.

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
| `analysis/06_master.R` | checks logger intervals and soil samples | `output/master/` workbook, CSVs and checksum |

Shared settings (time window, colours, plot names) are at the top of `R/functions.R`.

## Time
- Compared record: 26 Nov 18:00 to 10 Dec 09:00 CET.
- Daily statistics: the 13 full days 27 Nov to 9 Dec.
- HOBO files are stamped GMT−1 and TOMST files UTC; the import converts both.

## Open questions
- Which days meet a documented clear-day rule? Use the [provisional cloud observations](docs/evidence_review.md) independently of the light results. Retain the full baseline even if no days qualify.
- Soil moisture is in raw TOMST counts until it is calibrated for texture.
- Species of the south conifer plot (larch drops its needles).
