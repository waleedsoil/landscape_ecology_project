# Preliminary analysis for poster review

Pramodya Kumarage · Göttingen · 26 November to 10 December 2026 CET

Four stands, one per aspect × forest combination. The 13 complete dates are repeated observations. N/S denotes slope aspect and C/D denotes coniferous or deciduous forest. Read the [microclimate](../microclimate_results.md) and [soil](../soil_results.md) summaries together. Amatulifa selects poster material and publishes official outputs.

| Stage | R scripts | PNG | PDF | CSV |
|---|---:|---:|---:|---:|
| [01 · Individual sensor dynamics](stage-01/) | 1 | 8 | 0 | 0 |
| [02 · Sensor coverage and agreement](stage-02/) | 1 | 12 | 0 | 5 |
| [03 · Plot dynamics](stage-03/) | 1 | 15 | 0 | 2 |
| [04 · Daily temperatures](stage-04/) | 1 | 5 | 0 | 3 |
| [05 · Warm and cool days](stage-05/) | 1 | 6 | 0 | 4 |
| [06 · Vertical buffering and paired diagnostics](stage-06/) | 2 | 9 | 1 | 10 |
| [07 · Soil moisture and wetting](stage-07/) | 4 | 17 | 0 | 28 |
| [08 · Humidity and vapour pressure deficit](stage-08/) | 2 | 12 | 0 | 18 |
| [09 · Light availability](stage-09/) | 1 | 8 | 0 | 11 |
| [10 · Soil and canopy context](stage-10/) | 4 | 16 | 0 | 26 |
| [11 · Station weather and events](stage-11/) | 1 | 6 | 0 | 19 |
| [12 · Paired contrasts and sensitivity](stage-12/) | 1 | 2 | 2 | 25 |
| [13 · Aspect by forest type](stage-13/) | 1 | 0 | 1 | 6 |
| [14 · Environmental associations and timing](stage-14/) | 1 | 0 | 4 | 11 |
| [15 · Hypothesis synthesis](stage-15/) | 1 | 4 | 0 | 18 |

## Rerunning the analysis

Open group4.Rproj at the repository root with the project packages installed. Run each listed R script in a fresh R session, in stage and filename order. R 4.6.2 generated all figures here. PDF files may contain several pages. The original Stage 3 figures matched the rerun byte for byte.

Use a new empty folder for REVIEW_HOME or accept the default under ~/Microclimate_Analysis. Keep the same location across sessions for Stage 6B. Stages 13–15 read the checked-in review CSVs. Stage 15 verifies their exact bytes before applying the campaign interpretation. Locale can change sorting, so compare values before replacing any input.

For handoff, check the S-C canopy photograph identity, remaining field blanks and TOMST calibration. Review plot exceptions before choosing captions. Official publication stays with Amatulifa.
