review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Open group4.Rproj in RStudio, open this file outside analysis/, and click Source.
# Reads the local master CSV and checks the existing daily table. No repository writes.
library(dplyr)
library(tidyr)
library(ggplot2)

stage4 <- function() {
  root <- Sys.getenv("STAGE4_EXPORT", unset = file.path(review_home, "Stage_04_Daily_Temperature"))
  dest <- file.path(root, format(Sys.time(), "%Y-%m-%d_%H-%M-%S"))
  path <- "output/master/loggers_15min.csv"
  if (!file.exists(path)) stop("Open group4.Rproj first.")
  x <- read.csv(path, colClasses = c(serial = "character"))
  zone <- "Europe/Berlin"
  days <- seq(as.Date("2026-11-27"), as.Date("2026-12-09"), by = "day")
  x$time <- as.POSIXct(x$datetime_CET, format = "%Y-%m-%d %H:%M", tz = zone)
  x$date <- as.Date(x$time, tz = zone)
  stopifnot(!anyNA(x$time), !anyNA(x$serial))
  x <- filter(x, date %in% days)
  clock <- seq(as.POSIXct("2026-11-27 00:00", tz = zone), by = "15 min", length.out = 96*13)
  stopifnot(n_distinct(x$serial) == 28, nrow(x) == 28*96*13,
            all(x$time %in% clock), !anyDuplicated(x[c("serial","time")]))
  fields <- c(t_1m="air_temp_1m_C", t_air15="air_temp_15cm_C",
              t_surface="surface_temp_C", t_soil="soil_temp_6cm_C", t_2m="air_temp_2m_C")
  positions <- c("Air +1 m", "Air +15 cm", "Near surface +2 cm", "Soil -6 cm", "Pendant +2 m")
  colours <- c("N-C"="#006B60","N-D"="#3366BB","S-C"="#CC5500","S-D"="#8A428E")
  metrics <- c("mean_C","max_C","min_C","range_K","below_zero_h")
  titles <- c("Daily mean temperature","Daily maximum temperature","Daily minimum temperature",
              "Daily temperature amplitude","Estimated time below freezing")
  units <- c(rep("Temperature (deg C)",3),"Daily max minus min (K)","Hours below 0 deg C")

  # 1. Calculate each statistic separately for each logger on each local date.
  # A below-zero reading represents one 15-minute interval. Zero itself is excluded.
  sensor <- x |>
    select(date, plot, instrument, serial, replicate, all_of(unname(fields))) |>
    pivot_longer(all_of(unname(fields)), names_to="field", values_to="temp", values_drop_na=TRUE) |>
    mutate(variable = names(fields)[match(field, fields)]) |>
    group_by(variable, date, plot, instrument, serial, replicate) |>
    summarise(n=n(), mean_C=mean(temp), max_C=max(temp), min_C=min(temp),
              range_K=max(temp)-min(temp), below_zero_h=sum(temp < 0)/4, .groups="drop")
  stopifnot(nrow(sensor)==52*13, all(sensor$n==96), all(is.finite(sensor$mean_C)),
            all(sensor$plot %in% names(colours)))

  # 2. Compare the four temperature statistics with the existing pipeline.
  ref <- read.csv("output/tables/daily.csv", colClasses=c(serial="character")) |>
    filter(variable %in% names(fields)) |> mutate(date=as.Date(date))
  keys <- c("date","plot","serial","variable")
  stopifnot(nrow(ref)==nrow(sensor), !anyDuplicated(ref[keys]), all(ref$n==96))
  check <- inner_join(sensor, ref, by=keys)
  stopifnot(nrow(check)==nrow(sensor))
  err <- max(abs(c(check$mean_C-check$mean, check$max_C-check$max,
                   check$min_C-check$min, check$range_K-check$range)))
  if (!is.finite(err) || err > 1e-6) stop("Master and daily tables disagree. Check inputs.")

  # 3. Combine sensors AFTER calculating daily statistics, so peaks need not coincide.
  daily <- sensor |>
    group_by(variable, date, plot) |>
    summarise(n_sensors=n(), across(all_of(metrics), list(avg=mean, spatial_sd=sd),
      .names="{.col}_{.fn}"), .groups="drop")
  stopifnot(nrow(daily)==260, all(daily$n_sensors==ifelse(daily$variable=="t_2m",1,3)))
  long <- daily |>
    pivot_longer(ends_with("_avg"), names_to="metric", names_pattern="(.*)_avg", values_to="value") |>
    mutate(position=factor(positions[match(variable,names(fields))], levels=positions),
           plot=factor(plot, levels=names(colours)))
  summary13 <- long |>
    group_by(position, variable, plot, metric) |>
    summarise(n_days=n(), mean_13d=mean(value), median_13d=median(value),
              sd_between_days=sd(value), lowest_day_value=min(value),
              highest_day_value=max(value), .groups="drop")
  stopifnot(all(summary13$n_days==13))
  if (!dir.create(dest,recursive=TRUE)) stop("Could not create a new export folder.")
  save_table <- function(z, name) write.csv(z, file.path(dest,name),row.names=FALSE,na="")
  save_table(sensor,"01_sensor_days.csv")
  save_table(daily,"02_plot_days.csv")
  save_table(summary13,"03_summary_13_days.csv")

  # 4. Each chart compares the same dates at five positions. Pendant is supplementary.
  charts <- list()
  for (i in seq_along(metrics)) {
    g <- ggplot(filter(long,metric==metrics[i]), aes(date,value,colour=plot,shape=plot)) +
      facet_wrap(~position,ncol=2) +
      scale_colour_manual(values=colours) +
      scale_shape_manual(values=c(16,17,15,18)) +
      scale_x_date(breaks=days[seq(1,13,2)],date_labels="%d %b") +
      labs(title=titles[i], subtitle="27 November to 9 December 2026 | 13 complete days in CET",
           x=NULL,y=units[i],colour=NULL,shape=NULL,
           caption="Each point averages three sensor-level daily values, except the single Pendant per plot.") +
      theme_minimal(base_size=13) +
      theme(legend.position="bottom", panel.grid.minor=element_blank(),
            strip.text=element_text(face="bold"),plot.title=element_text(face="bold"))
    if (i<=3) g <- g + geom_hline(yintercept=0,linetype=2,colour="grey55")
    if (i==4) g <- g + expand_limits(y=0)
    if (i==5) g <- g + scale_y_continuous(limits=c(0,24),breaks=seq(0,24,6))
    g <- g + geom_line(linewidth=0.65) + geom_point(size=2)
    charts[[metrics[i]]] <- g
    ggsave(file.path(dest,paste0("0",i,"_",metrics[i],".png")),g,
           width=14,height=10,dpi=300,bg="white")
    if (interactive()) print(g)
  }
  message("Checked ",nrow(check)," logger-days. Largest difference vs daily.csv = ",err)
  message("Saved to ",dest)
  if (interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(sensor=sensor,daily=daily,summary=summary13,graphs=charts,folder=dest))
}

stage4_results <- stage4()
