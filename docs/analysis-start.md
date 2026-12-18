# Pramodya’s RStudio starting guide

See the [16-stage analysis plan](analysis-plan.md) for the questions, methods and evidence to hand over for the poster presentation. Amatulifa selects the final poster content after review.

Start with the question you want to explore. What pattern would you expect, and what observation would change your mind? Bring any existing plots, scripts or ideas into the conversation. You can ask Codex to critique an idea, explain an R error, compare two approaches or wait while you try a step yourself.

## Open the project

Open `group4.Rproj` in RStudio. Preserve any previous work on your current branch. If packages are missing, run `source("R/setup.R")`. The example below uses base R and reads existing tables without writing files. You can highlight a few lines at a time and run them in the console.

## One possible starting question

Was the south-facing plot brighter on most days in each forest, or did a few days drive the average?

```r
daily <- read.csv("output/tables/daily.csv")
light <- subset(daily, variable == "light", select = c(date, plot, daytime))
stopifnot(!anyDuplicated(light[c("date", "plot")]))
wide <- reshape(light, idvar = "date", timevar = "plot", direction = "wide")
wide <- wide[order(wide$date), ]
delta <- data.frame(
  date = as.Date(wide$date),
  conifer = wide[["daytime.S-C"]] - wide[["daytime.N-C"]],
  deciduous = wide[["daytime.S-D"]] - wide[["daytime.N-D"]]
)
print(delta)
print(summary(delta[-1]))
print(colSums(delta[-1] > 0, na.rm = TRUE))
print(colSums(!is.na(delta[-1])))
matplot(delta$date, as.matrix(delta[-1]), type = "b", pch = c(16, 17),
        col = c("darkgreen", "sienna"), xlab = "Date", ylab = "South minus north (lux)")
abline(h = 0, lty = 3)
legend("topleft", c("Coniferous", "Deciduous"), col = c("darkgreen", "sienna"),
       lty = 1:2, pch = c(16, 17), bty = "n")
```

Positive values mean the southern plot received more daytime light. Identify any exceptions and check the original sensor records before interpreting them. A bright plot measurement alone cannot establish that the weather was clear.

In the current tables, the south plot was brighter on 9 of 13 days in coniferous forest and 12 of 13 in deciduous forest. The largest differences occurred on 5 December. If this interests you, inspect the 15-minute curves and compare the mean with the median. Keep the full record as the baseline. A large value alone is no reason to exclude a day.

## Other directions to choose from

- **Quality first.** Review `sensor_offsets.csv`, expected 15-minute counts, deployment times and units. Assess whether within-instrument offsets are large relative to observed contrasts. Flag concerns before correcting anything.
- **H1 and weather.** Compare all 13 full days with an independently defined clear-day subset if records support it. Agree on and document the station rule before inspecting subgroup results. Show dates, coverage and exclusions.
- **H2 and canopy.** Compare coniferous minus deciduous values separately on each slope. Check which sky fraction method was used. One canopy photograph per plot limits conclusions.
- **Temperature and humidity.** Plot daily ranges at 1 m, +2 cm and −6 cm. Average sensors within each plot and day first. Contrast relative humidity in percentage points. Keep uncalibrated TOMST counts separate from physical moisture estimates.
- **Soil.** Pair pH depths by plot and replicate. Show individual measurements alongside means. Count texture categories. Compare the sum of separate litter and O means with totals from complete pairs. State how many pairs exist and leave missing values missing.
- **Interaction.** Compare the south-minus-north difference in deciduous forest with the same difference in conifers. Match the sign convention in `analysis/04_compare.R`. With one plot per combination, describe these four plots. Days and sensors do not provide independent plot replication.

## Keep experiments separate

Use the console or a local scratch script outside `analysis/`. The runner automatically executes every R script in that directory. Test full rebuilds in a separate copy. Never resave raw data or hand-edit outputs. Share agreed methods, assumptions, checks and limitations in the results documents. Keep draft ideas private. Only Amatulifa publishes final outputs.
