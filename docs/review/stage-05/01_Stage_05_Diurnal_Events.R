review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Open group4.Rproj, then open this file outside analysis/ and click Source.
# No earlier stage needs to be loaded. Only local, timestamped exports are written.
library(dplyr)
library(tidyr)
library(ggplot2)

stage5 <- function() {
  root <- Sys.getenv("STAGE5_EXPORT", unset=file.path(review_home,"Stage_05_Diurnal_Events"))
  dest <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  file <- "output/master/loggers_15min.csv"
  if (!file.exists(file)) stop("Open group4.Rproj in RStudio first.")
  x <- read.csv(file,colClasses=c(serial="character"))
  zone <- "Europe/Berlin"
  days <- seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day")
  x$time <- as.POSIXct(x$datetime_CET,format="%Y-%m-%d %H:%M",tz=zone)
  stopifnot(!anyNA(x$time))
  x$date <- as.Date(x$time,tz=zone)
  plots <- c("N-C","N-D","S-C","S-D")
  x <- filter(x,date %in% days) |>
    mutate(hour=as.numeric(format(time,"%H",tz=zone))+
             as.numeric(format(time,"%M",tz=zone))/60,plot=factor(plot,levels=plots))
  grid <- seq(as.POSIXct("2026-11-27 00:00",tz=zone),by="15 min",length.out=13*96)
  stopifnot(!anyNA(x$plot),!anyNA(x$serial),n_distinct(x$serial)==28,
            nrow(x)==28*length(grid),all(x$time %in% grid),
            !anyDuplicated(x[c("serial","time")]))

  # 1. Select the same events for all plots using only 1 m air temperatures.
  # For range, calculate max - min per sensor BEFORE taking averages.
  air <- filter(x,instrument=="HOBO Pro v2")
  stopifnot(all(is.finite(air$air_temp_1m_C)))
  sensor <- air |> group_by(date,plot,serial) |>
    summarise(n=n(),mean_C=mean(air_temp_1m_C),
              range_K=max(air_temp_1m_C)-min(air_temp_1m_C),.groups="drop")
  stopifnot(nrow(sensor)==156,all(sensor$n==96))
  byplot <- sensor |> group_by(date,plot) |>
    summarise(sensors=n(),mean_C=mean(mean_C),range_K=mean(range_K),.groups="drop")
  stopifnot(nrow(byplot)==52,all(byplot$sensors==3))
  ref <- byplot |> group_by(date) |>
    summarise(mean_C=mean(mean_C),range_K=mean(range_K),.groups="drop") |>
    arrange(date) |> mutate(warm=mean_C==max(mean_C),cool=mean_C==min(mean_C),
                            large_range=range_K==max(range_K))
  # All ties are flagged in the table. These data have three distinct consecutive dates.
  stopifnot(sum(ref$warm)==1,sum(ref$cool)==1,sum(ref$large_range)==1)
  dates <- ref$date[ref$warm | ref$cool | ref$large_range]
  if (length(dates)!=3 || any(diff(as.integer(dates))!=1))
    stop("Review event dates before using the continuous 72-hour layout.")
  event_names <- paste(format(dates,"%d %b"),c("Warmest","Largest range","Coldest")[
    match(dates,c(ref$date[ref$warm],ref$date[ref$large_range],ref$date[ref$cool]))],
    sep=" | ")
  print(as.data.frame(filter(ref,date %in% dates)))

  # 2. Compare plot means at each local quarter-hour with the 13-day mean cycle.
  fields <- c("air_temp_1m_C","air_temp_15cm_C","surface_temp_C","soil_temp_6cm_C","air_temp_2m_C")
  labels <- c("Air +1 m","Air +15 cm","Near surface +2 cm","Soil -6 cm","Pendant +2 m")
  colours <- setNames(c("#1766AA","#C64D00","#00856C","#75499C","#646464"),labels)
  profile <- x |> select(date,hour,plot,all_of(fields)) |>
    pivot_longer(all_of(fields),names_to="field",values_to="temp",values_drop_na=TRUE) |>
    group_by(plot,date,hour,field) |>
    summarise(n_sensors=n(),temp_C=mean(temp),spatial_sd_C=sd(temp),.groups="drop") |>
    mutate(position=factor(field,levels=fields,labels=labels))
  stopifnot(nrow(profile)==4*13*96*5,all(is.finite(profile$temp_C)),
            all(profile$n_sensors==ifelse(profile$field==fields[5],1,3)))
  cycle <- profile |> group_by(plot,hour,position) |>
    summarise(baseline_C=mean(temp_C),.groups="drop")
  ev <- profile |> filter(date %in% dates) |>
    left_join(cycle,by=c("plot","hour","position")) |>
    mutate(event=factor(date,levels=dates,labels=event_names),
           elapsed=24*as.numeric(date-dates[1])+hour,
           departure_C=temp_C-baseline_C)
  stopifnot(!anyNA(ev$event),!anyNA(ev$baseline_C))
  core <- filter(ev,field!=fields[5])
  style <- theme_minimal(base_size=12) +
    theme(legend.position="bottom",panel.grid.minor=element_blank(),
          strip.text=element_text(face="bold"),plot.title=element_text(face="bold"))
  time_axis <- scale_x_continuous(breaks=seq(0,24,6),limits=c(0,24),
                                  labels=c("00","06","12","18","24"))
  temp_plot <- function(d,y,title,sub,ylab) {
    ggplot(d,aes(hour,.data[[y]],colour=position)) +
      geom_hline(yintercept=0,linetype=2,colour="grey55") +
      geom_line(linewidth=0.65) + scale_colour_manual(values=colours) +
      time_axis + labs(title=title,subtitle=sub,x="Hour (CET)",y=ylab,colour=NULL) + style
  }
  charts <- list()
  charts$baseline <- temp_plot(filter(cycle,position!=labels[5]),"baseline_C",
    "Typical daily cycle across 13 days","Mean at each local quarter-hour, 27 Nov to 9 Dec 2026",
    "Temperature (deg C)") + facet_wrap(~plot,ncol=2)
  charts$events <- temp_plot(core,"temp_C","Three contrasting days in December 2026",
    "Same dates and axes for every plot | Dashed line marks freezing","Temperature (deg C)") +
    facet_grid(plot~event)
  charts$continuous <- ggplot(core,aes(elapsed,temp_C,colour=position)) +
    geom_hline(yintercept=0,linetype=2,colour="grey55") +
    geom_vline(xintercept=c(24,48),colour="grey60") + geom_line(linewidth=0.65) +
    scale_colour_manual(values=colours) + facet_wrap(~plot,ncol=2) +
    scale_x_continuous(breaks=seq(0,60,12),labels=as.vector(rbind(format(dates,"%d %b"),rep("12:00",3)))) +
    labs(title="Temperature over 72 hours",subtitle="Vertical rules mark midnight in local time",
         x="Local time (CET)",y="Temperature (deg C)",colour=NULL) + style
  charts$departure <- temp_plot(core,"departure_C","Warmer or colder than usual at this hour?",
    "Event temperature minus the same plot and height's 13-day mean at that clock time, including the event",
    "Difference (K)") + facet_grid(plot~event)
  charts$pendant <- temp_plot(filter(ev,field==fields[5]),"temp_C",
    "Supplementary temperature at 2 m","One Pendant per plot. Check sun exposure before interpreting peaks.",
    "Temperature (deg C)") + facet_grid(plot~event) + guides(colour="none")

  # 3. Check timing of light and near-ground peaks without inferring causality.
  focus <- filter(x,date==ref$date[ref$large_range])
  light <- filter(focus,instrument=="HOBO Pendant")
  near <- filter(focus,instrument=="TOMST TMS-4")
  stopifnot(nrow(light)==384,nrow(near)==1152,all(is.finite(light$light_2m_lux)))
  detail <- bind_rows(
    transmute(light,plot,hour,series="Pendant",measure="Light (lux)",value=light_2m_lux),
    transmute(near,plot,hour,series=paste("Rep",replicate),measure="Air +15 cm (deg C)",value=air_temp_15cm_C))
  charts$light_check <- ggplot(detail,aes(hour,value,colour=series)) +
    geom_line(linewidth=0.65) + facet_grid(measure~plot,scales="free_y") + time_axis +
    scale_colour_manual(values=c("Pendant"="#68478D","Rep 1"="#1766AA","Rep 2"="#C64D00","Rep 3"="#00856C")) +
    labs(title=paste("Light and near-ground sensor responses on",format(ref$date[ref$large_range],"%d %B")),
         subtitle="Compare timing within each column. The light logger and temperature probes occupy different points.",
         x="Hour (CET)",y=NULL,colour=NULL) + style
  # 4. Local outputs only.
  if (!dir.create(dest,recursive=TRUE)) stop("Unable to create a fresh export folder.")
  save_csv <- function(d,name) write.csv(d,file.path(dest,name),row.names=FALSE,na="")
  save_csv(ref,"01_event_selection.csv")
  save_csv(cycle,"02_mean_daily_cycle.csv")
  save_csv(ev,"03_event_profiles.csv")
  save_csv(detail,"04_light_and_air.csv")
  for (i in seq_along(charts)) {
    ggsave(file.path(dest,sprintf("%02d_%s.png",i,names(charts)[i])),charts[[i]],
           width=14,height=if(i %in% c(2,4,5)) 11 else 8,dpi=300,bg="white")
    if (interactive()) print(charts[[i]])
  }
  message("Saved to ",dest)
  if (interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(reference=ref,profiles=ev,charts=charts,folder=dest))
}
stage5_results <- stage5()
