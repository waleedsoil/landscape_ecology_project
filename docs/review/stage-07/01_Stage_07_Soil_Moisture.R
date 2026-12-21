review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Open group4.Rproj, then open this file outside analysis/ and click Source.
# TOMST counts are uncalibrated. No rainfall timing is assumed.
library(dplyr)
library(ggplot2)

stage7 <- function() {
  root <- Sys.getenv("STAGE7_EXPORT", unset=file.path(review_home,"Stage_07_Soil_Moisture"))
  dest <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  src <- "output/master/loggers_15min.csv"
  if (!file.exists(src)) stop("Open group4.Rproj in RStudio first.")
  tz <- "Europe/Berlin"
  at <- function(x) as.POSIXct(x,format="%Y-%m-%d %H:%M",tz=tz)
  stamp <- function(x) format(x,"%Y-%m-%d %H:%M",tz=tz)
  grid <- seq(at("2026-11-26 18:00"),at("2026-12-10 09:00"),by="15 min")
  dates <- seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day")
  pal <- c("N-C"="#006B60","N-D"="#3366BB","S-C"="#CC5500","S-D"="#8A428E")
  reps <- c("1"="#0072B2","2"="#D55E00","3"="#00865F")
  x <- read.csv(src,colClasses=c(serial="character")) |>
    filter(instrument=="TOMST TMS-4") |>
    transmute(time=at(datetime_CET),plot=factor(plot,levels=names(pal)),
              replicate=factor(replicate,levels=1:3),serial,
              counts=soil_moisture_raw_counts) |> arrange(serial,time)
  stopifnot(!anyNA(x),all(is.finite(x$counts)),all(x$time %in% grid),
            nrow(x)==12*length(grid),n_distinct(x$serial)==12,
            nrow(unique(x[c("plot","replicate","serial")]))==12,
            !anyDuplicated(x[c("serial","time")]),!anyDuplicated(x[c("plot","replicate","time")]))
  x <- x |> mutate(date=as.Date(time,tz=tz),hour=as.numeric(format(time,"%H",tz=tz))+
                   as.numeric(format(time,"%M",tz=tz))/60) |>
    group_by(serial) |> mutate(change_3h=counts-lag(counts,12)) |> ungroup()
  # 1. Whole series and 13 full local days. Range is calculated per sensor first.
  series <- x |> group_by(plot,time) |>
    summarise(avg=mean(counts),spatial_sd=sd(counts),.groups="drop")
  full <- filter(x,date %in% dates)
  sensor <- full |> group_by(plot,replicate,serial,date) |>
    summarise(n=n(),avg=mean(counts),low=min(counts),high=max(counts),
              amplitude=high-low,net_change=last(counts)-first(counts),.groups="drop")
  daily <- sensor |> group_by(plot,date) |>
    summarise(sd_sensor_means=sd(avg),avg=mean(avg),
              mean_range=mean(amplitude),net_change=mean(net_change),.groups="drop")
  stopifnot(nrow(sensor)==156,all(sensor$n==96),nrow(daily)==52)
  ref <- read.csv("output/tables/daily.csv",colClasses=c(serial="character")) |>
    filter(variable=="moist_raw") |> transmute(date=as.Date(date),serial,ref_mean=mean,ref_range=range)
  checked <- inner_join(sensor,ref,by=c("serial","date"))
  stopifnot(nrow(ref)==156,!anyDuplicated(ref[c("serial","date")]),nrow(checked)==156,
            max(abs(checked$avg-checked$ref_mean))<1e-6,
            max(abs(checked$amplitude-checked$ref_range))<1e-6)
  period <- daily |> group_by(plot) |>
    summarise(mean_counts=mean(avg),sd_daily_means=sd(avg),median_daily_mean=median(avg),
              mean_daily_range=mean(mean_range),.groups="drop")

  # 2. Rank 3-hour rises by median within-sensor change across all 12 probes.
  # Keep two non-overlapping windows at least 24 h apart. Earliest tie wins.
  # Time zero is the START of a selected window, not the start of rain.
  scan <- x |> filter(is.finite(change_3h)) |> group_by(time) |>
    summarise(median_rise=median(change_3h),n_rising=sum(change_3h>0),.groups="drop") |>
    mutate(start=time-3*3600) |>
    filter(start>=min(grid)+6*3600,start<=max(grid)-14*3600,
           as.Date(start,tz=tz) %in% dates,median_rise>0) |>
    arrange(desc(median_rise),time)
  if(!nrow(scan)) stop("No positive change windows found.")
  second <- which(abs(as.numeric(difftime(scan$start,scan$start[1],units="hours")))>=24)[1]
  if(is.na(second)) stop("Fewer than two separate positive change windows.")
  events <- scan[c(1,second),] |> arrange(start) |>
    mutate(event=format(start,"%d %b %H:%M",tz=tz))
  event_data <- bind_rows(lapply(1:2,function(i) {
    x |> mutate(event=events$event[i],relative_h=as.numeric(difftime(time,events$start[i],units="hours"))) |>
      filter(relative_h>=-6,relative_h<=14) |> group_by(serial) |>
      mutate(baseline=median(counts[relative_h<0]),delta=counts-baseline) |> ungroup()
  }))
  # 24 readings define each baseline. Search first 8 h for the earliest maximum.
  # Positive post-peak decline means counts decreased. This is not a water-loss rate.
  peaks <- event_data |> group_by(event,plot,replicate,serial) |>
    group_modify(function(d,key) {
      stopifnot(nrow(d)==81,sum(d$relative_h<0)==24)
      w <- which(d$relative_h>=0 & d$relative_h<=8)
      j <- w[which.max(d$counts[w])]
      k <- match(d$relative_h[j]+6,d$relative_h)
      data.frame(baseline_counts=d$baseline[1],change_at_3h=d$delta[d$relative_h==3],
        peak_counts=d$counts[j],peak_above_baseline=d$delta[j],peak_CET=stamp(d$time[j]),
        hours_from_window_start=d$relative_h[j],peak_at_boundary=j %in% range(w),
        tied_peak=sum(d$counts[w]==d$counts[j])>1,
        above_baseline_6h_after_peak=d$delta[k],decline_counts_per_h=(d$counts[j]-d$counts[k])/6)
    }) |> ungroup()
  event_summary <- peaks |> group_by(event,plot) |>
    summarise(n_sensors=n(),mean_change_at_3h=mean(change_at_3h),
              mean_peak_change=mean(peak_above_baseline),sd_peak_change=sd(peak_above_baseline),
              mean_remaining_after_6h=mean(above_baseline_6h_after_peak),
              mean_decline_counts_per_h=mean(decline_counts_per_h),
              ambiguous_peaks=sum(peak_at_boundary|tied_peak),.groups="drop")
  stopifnot(nrow(peaks)==24,all(event_summary$n_sensors==3))
  # 3. Figures. A common scale within each figure keeps panels comparable.
  style <- theme_minimal(base_size=13) + theme(legend.position="bottom",
    panel.grid.minor=element_blank(),strip.text=element_text(face="bold"),
    plot.title=element_text(face="bold"))
  time_axis <- scale_x_datetime(date_breaks="2 days",date_labels="%d %b",timezone=tz)
  day_axis <- scale_x_date(breaks=dates[seq(1,13,2)],date_labels="%d %b")
  charts <- list()
  charts$sensors <- ggplot(x,aes(time,counts,colour=replicate,group=serial)) +
    geom_line(linewidth=.45) + facet_wrap(~plot,ncol=2) + scale_colour_manual(values=reps) +
    time_axis + labs(title="TOMST moisture signals by sensor",subtitle="15-minute observations | Original sensor baselines retained",
                     x="Local time (CET), 2026",y="Raw counts",colour="Replicate") + style
  charts$spatial <- ggplot(series,aes(time,avg,colour=plot)) +
    geom_ribbon(aes(ymin=avg-spatial_sd,ymax=avg+spatial_sd,fill=plot),colour=NA,alpha=.2) +
    geom_line(linewidth=.6) + facet_wrap(~plot,ncol=2) + scale_colour_manual(values=pal) +
    scale_fill_manual(values=pal) + time_axis + guides(colour="none",fill="none") +
    labs(title="Plot means and spatial spread",subtitle="Shading shows +/- 1 SD across three sensors",
         x="Local time (CET), 2026",y="Raw counts") + style
  both <- bind_rows(transmute(daily,plot,date,metric="Daily mean",value=avg),
                    transmute(daily,plot,date,metric="Mean of sensor daily ranges",value=mean_range))
  charts$daily <- ggplot(both,aes(date,value,colour=plot)) + geom_line()+geom_point(size=2) +
    facet_wrap(~metric,ncol=1,scales="free_y") + scale_colour_manual(values=pal)+day_axis+
    labs(title="Daily moisture signal across 13 complete days",subtitle="Panels use different vertical scales",
         x="Local date (CET), 2026",y="Raw counts",colour=NULL)+style
  edays <- as.Date(events$start,tz=tz)
  diurnal <- full |> filter(date %in% edays) |> group_by(date,hour,plot) |>
    summarise(avg=mean(counts),.groups="drop")
  charts$event_days <- ggplot(diurnal,aes(hour,avg,colour=plot)) +
    geom_line(linewidth=.8)+facet_wrap(~date,ncol=1)+scale_colour_manual(values=pal)+
    scale_x_continuous(breaks=seq(0,24,3),limits=c(0,24))+
    labs(title="Two days with large shared rises",subtitle="Three sensors per plot | Dates selected from the moisture signal",
         x="Hour (CET)",y="Raw counts",colour=NULL)+style
  charts$baseline_changes <- ggplot(event_data,aes(relative_h,delta,colour=replicate,group=serial)) +
    geom_hline(yintercept=0,colour="grey65")+geom_vline(xintercept=c(0,3),linetype=2,colour="grey45")+
    geom_line(linewidth=.65)+facet_grid(plot~event)+scale_colour_manual(values=reps)+
    scale_x_continuous(breaks=c(-6,-3,0,3,6,9,12,14))+
    labs(title="Change from each sensor's preceding six-hour median",
         subtitle="Dashed lines bound the selected three-hour rise. Time zero is not verified rain onset.",
         x="Hours from window start (CET)",y="Change in raw counts",colour="Replicate")+style
  if(!dir.create(dest,recursive=TRUE)) stop("Cannot create new folder")
  save_csv <- function(d,file) write.csv(d,file.path(dest,file),row.names=FALSE,na="")
  save_csv(sensor,"01_sensor_days.csv")
  save_csv(daily,"02_plot_days.csv")
  save_csv(period,"03_period_summary.csv")
  save_csv(transmute(events,start_CET=stamp(start),end_CET=stamp(time),median_rise,n_rising),"04_windows.csv")
  save_csv(peaks,"05_sensor_events.csv")
  save_csv(event_summary,"06_plot_events.csv")
  save_csv(transmute(event_data,event,plot,replicate,serial,time_CET=stamp(time),relative_h,counts,baseline,delta),
           "07_event_curves.csv")
  writeLines(c("TOMST moisture signal | 27 November to 9 December 2026 for daily comparisons",
    "Raw counts are uncalibrated. Compare individual changes before interpreting differences among soils.",
    "Each event starts at the beginning of a selected three-hour window. Baseline is the preceding six-hour sensor median.",
    "The sensor peak is the first maximum from hour 0 to 8. Review tied peaks and peaks at the search boundary.",
    "Decline is (peak minus value six hours later) / 6. A negative value means a further rise.",
    "Selection used the signal itself. The two examples cannot test rainfall effects or establish drying rates.",
    "Verify independent precipitation onset and rain-free intervals before analysing rain response."),file.path(dest,"READ_ME.txt"))
  for(i in seq_along(charts)) {
    ggsave(file.path(dest,sprintf("%02d_%s.png",i,names(charts)[i])),charts[[i]],
           width=14,height=if(i==5) 11 else 8,dpi=300,bg="white")
    if(interactive()) print(charts[[i]])
  }
  print(period);print(events);print(event_summary)
  message("Saved to ",dest)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(daily=daily,period=period,events=events,peaks=peaks,event_summary=event_summary,
                 graphs=charts,folder=dest))
}
stage7_results <- stage7()
