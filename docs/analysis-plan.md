# From field measurements to the poster presentation

Pramodya Kumarage leads the analysis and R development. Amatulifa (Ifa) selects the figures, captions and conclusions for the presentation after reviewing the evidence with the team. **Keep the full analysis even when the poster shows only a few results.** The [poster draft](poster.html) is provisional. Its layout and current figure count do not limit the work below.

This is a plan. The stages describe how to obtain and check evidence. Completion requires reproducible calculations and review. Use the [RStudio guide](analysis-start.md) to start and the [team assignments](../BRAIN.md#poster-assignments) to coordinate changes.

## Design and units of comparison

The four plots are north coniferous (N-C), north deciduous (N-D), south coniferous (S-C) and south deciduous (S-D). There is **one stand per combination**. Compare these four stands descriptively. Sensors capture within-plot differences and days capture repeated conditions. Neither supplies independent stand replication.

Use the common record from 26 November 2026 at 18:00 to 10 December at 09:00 CET for time series. Use the 13 complete days from 27 November through 9 December for daily comparisons. Keep those days as the baseline for every subset analysis. Record units, sensor IDs, valid sample counts, missingness and exclusions with each result.

## Establish the measurement record

### 1. Individual sensor dynamics

**Goal.** Identify shared events, individual sensor behaviour and discontinuities before averaging.

**Method.** Match serials against the [logger inventory](../data/loggers.csv). Convert HOBO GMT−1 and TOMST UTC to local CET once. Plot all 15-minute observations in separate panels by plot and replicate with a common scale per measurement. Cover TOMST temperatures at +15, +2 and −6 cm and raw moisture, HOBO Pro v2 temperature and RH at 1 m, and Pendant temperature and illuminance at 2 m. Retain a list of unusual intervals.

### 2. Sensor quality and replicate agreement

**Goal.** Decide whether a plot mean fairly describes its sensors.

**Method.** Check all 28 instruments against 1,309 expected timestamps each. Flag missing, duplicate, flat or implausible readings. Overlay the three sensors per plot and compare simultaneous readings using correlation, signed differences, mean absolute error and root mean square error. Compare persistent differences with indoor offsets and deployment notes. Document any sensitivity check before correcting or excluding a reading. The single Pendant per plot has no within-plot replicate check.

### 3. Plot dynamics and spatial variability

**Goal.** Separate variation among sensors from change over time.

**Method.** At each timestamp compute the plot mean and sample SD across the three sensors. Plot the mean with a shaded ±1 SD band and overlay the four means separately. For Pendant show individual traces without SD. Average the timestamp-level SDs over time by height and plot. This measures spatial spread. The bands are not confidence intervals.

## Describe daily cycles and events

### 4. Daily temperature statistics

**Goal.** Distinguish warmer conditions from larger daily fluctuations.

**Method.** For each sensor and complete CET day, verify 96 readings, then calculate mean, maximum, minimum and range (maximum minus minimum). Average these statistics across sensors within plot and day. Taking the range of an averaged trace can hide peaks at different times. Plot all 13 paired dates and report period means, medians and variability. Include maximum temperature explicitly for H1. Use °C for temperatures and K for ranges. Summarize time below 0°C in 15-minute intervals where relevant.

### 5. Warm and cool events

**Goal.** Show when warming, cooling and freezing occur at different heights.

**Method.** Document a common reference series and selection rule before comparing plots. A candidate is the highest and lowest daily mean reference air temperature, with ties reported. Use the same dates for every plot. Compare 24-hour curves on common axes with the 13-day mean cycle. Keep event examples separate from clear-day classification. Inspect the 5 December light and temperature peaks on a shared time axis without dropping the day.

### 6. Vertical attenuation, thermal buffering and lag

**Goal.** Quantify how much daily temperature fluctuations decrease with depth and how long corresponding peaks are delayed.

**Method.** Use daily ranges A from stage 4. For a stated upper reference and lower position, compute attenuation in K as `A_upper − A_lower` and daily buffering as `100 × (1 − A_lower / A_upper)` percent. Show adjacent levels and 1 m to −6 cm. Use matched TOMST positions or plot-day summaries when sensor locations cannot be paired. Flag zero or near-zero denominators using a documented precision rule. Keep negative values and summarize valid daily ratios with counts. Estimate lag in minutes from corresponding peaks, allowing midnight crossings. Mark ambiguous peaks unresolved and report the 15-minute resolution.

### 7. Moisture dynamics, wetting and drying

**Goal.** Compare background signals, response timing and subsequent drying.

**Method.** Plot raw TOMST counts by sensor and plot. For independently verified precipitation events, define a pre-event baseline, response threshold, onset and peak window. Report change from baseline, minutes to response and peak, and decline in counts per hour over a verified rain-free interval. Without rainfall evidence, describe signal changes only. Retain raw units pending texture-appropriate calibration.

### 8. Relative humidity and vapour pressure deficit

**Goal.** Compare relative humidity with atmospheric drying demand.

**Method.** Pair temperature and RH from the same HOBO Pro v2 and timestamp. Check RH bounds. Calculate `VPD = es(T) × (1 − RH/100)` in kPa before averaging. Document the saturation vapour pressure equation and water or ice convention below freezing. Plot aligned diurnal curves and summarize daily and daytime values. Report RH differences in percentage points. VPD alone cannot establish evaporation rates.

### 9. Light availability

**Goal.** Distinguish persistent illumination differences from brief peaks.

**Method.** Plot Pendant illuminance at 2 m, mean diurnal cycles and daily means for 08:00 to before 16:00 CET. Compare maxima, peak times and integrated illuminance (sum of 15-minute lux values × 0.25 hours). Check exposure and potential clipping. Compare mean, median and leave-one-day-out contrasts, including the influence of 5 December. Retain all valid days in the primary estimate. Lux measures illuminance, not solar energy.

## Connect field and weather evidence

### 10. Texture, pH, litter and organic horizons

**Goal.** Characterize topsoil variation and establish which layer comparisons are defensible.

**Method.** Count texture classes by plot. Pair pH in water by plot and sample ID at 0–5 and 5–15 cm. Show individual points, means and deeper minus upper pH. Use the [16 profile photographs](soil-profiles/README.md) to check identities and field notes. Report litter and O thickness separately in cm with valid counts. Confirm whether layers overlap before adding. Only seven profiles have both measurements, none in S-C. Compare paired totals where available with sums of separate means and label each estimator. Keep missing entries missing. Thickness alone cannot establish decomposition rates.

### 11. Weather integration

**Goal.** Determine whether the record supports a clear-weather comparison independently of plot light.

**Method.** Align [Muhammad’s weather review](evidence_review.md) for DWD Göttingen 01691 with CET hours and check coverage, flags and units. Document a weather-only rule, required coverage and qualifying dates before subgroup comparisons. The provisional 5 December daytime mean was 4.88 eighths, with afternoon clearing. This alone does not classify the full day. The sunshine archive misses the study window. If evidence is insufficient, leave the clear-day prediction unresolved. Check precipitation separately for stage 7.

### 12. Aspect and forest-type contrasts

**Goal.** Identify which differences recur across plots and days.

**Method.** Compare south minus north within each forest and coniferous minus deciduous within each aspect. For daily variables, pair by date, show all signed differences and count positive, negative and tied days. Report magnitudes, units and valid denominators. Average the two relevant contrasts with equal weights for each overall effect. Compare static soil summaries once per plot. Do not copy them across days as new observations.

### 13. Aspect by forest-type interaction

**Goal.** Assess whether the aspect contrast differs between the two forest types.

**Method.** Follow [the comparison script](../analysis/04_compare.R) using `(S-D − N-D) − (S-C − N-C)`. Plot the two north-to-south slopes and report the signed difference of differences. A positive value means a more positive aspect contrast in deciduous forest. Check absolute gap sizes separately when the prediction concerns magnitude. Compare daily signs, mean, median and leave-one-day-out results for time-varying variables.

### 14. Environmental relationships

**Goal.** Explore explanations for the observed patterns and assess alternatives.

**Method.** Align light, temperature, RH, VPD and moisture by time and location. Inspect event curves, scatterplots and plausible delays, accounting for shared daily cycles and autocorrelation. VPD already incorporates temperature and RH. Compare buffering with litter, texture and canopy only at verified matching locations or at plot level. Reconcile canopy methods and south conifer identity with Waleed. Flag the single canopy image per plot. Treat four-plot relationships as exploratory and avoid causal claims.

## Interpret and hand over

### 15. H1 and H2 synthesis

**Goal.** Answer each prediction in the [project hypotheses](../index.html) and preserve contradictory evidence.

**Method.** Build a table with prediction, variable, expected direction, measured contrast, unit, sample count, consistency, exceptions and limitation. H1 covers aspect, temperature maxima and ranges, light, RH, moisture, organic-layer ranking, clear weather and interaction. H2 covers forest-type differences in light, temperature ranges, moisture, organic thickness and pH by depth. Use unrounded values and discuss negligible or uncertain effects explicitly. Separate descriptive agreement from evidence still needed.

### 16. Final figures, interpretation and poster evidence

**Goal.** Give Ifa a complete, traceable set of findings for the poster presentation.

**Method.** Pramodya prepares `docs/microclimate_results.md` and `docs/soil_results.md` with figure references, concise captions, numerical evidence, units, sample counts, assumptions, checks and caveats. Keep the full set of analyses and sensitivity checks available for discussion. Test the R pipeline in isolation and reconcile the workbook, tables, figures and website against the same revision. Waleed checks methods and Muhammad independently checks evidence. Ifa chooses what fits the poster, verifies the brief and dimensions, and coordinates review, export and submission.

Follow the [final run procedure](../TEAM.md#final-run-on-amatulifas-laptop). Keep raw data unchanged. Only Amatulifa publishes official generated results from the designated laptop. Record the tested revision, warnings, unresolved questions and any reruns before sign-off.
