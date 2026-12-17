# Run once on each laptop.
needed <- c("readr", "dplyr", "tidyr", "ggplot2", "readxl", "lubridate")
missing <- setdiff(needed, rownames(installed.packages()))
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
