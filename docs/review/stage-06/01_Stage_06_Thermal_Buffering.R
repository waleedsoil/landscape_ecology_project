review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Open group4.Rproj, open this script outside analysis/, and click Source.
# Daily amplitude = max - min at each sensor, then mean across three sensors.
# Peak timing is exploratory. Check the curves before using candidate lags.
library(dplyr)
library(tidyr)
library(ggplot2)

stage6 <- function() {
  root <- Sys.getenv("STAGE6_EXPORT", unset=file.path(review_home,"Stage_06_Thermal_Buffering"))
  dest <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  src <- "output/master/loggers_15min.csv"
  if (!file.exists(src)) stop("Open group4.Rproj first.")
  z <- "Europe/Berlin"
  dates <- seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day")
  plots <- c("N-C","N-D","S-C","S-D")
  pal <- setNames(c("#006B60","#3366BB","#CC5500","#8A428E"),plots)
  fields <- c(t_1m="air_temp_1m_C",t_air15="air_temp_15cm_C",
              t_surface="surface_temp_C",t_soil="soil_temp_6cm_C")
  heights <- c("Air +1 m","Air +15 cm","Near surface +2 cm","Soil -6 cm")
  x <- read.csv(src,colClasses=c(serial="character"))
  x$time <- as.POSIXct(x$datetime_CET,format="%Y-%m-%d %H:%M",tz=z)
  x$date <- as.Date(x$time,tz=z)
  grid <- seq(as.POSIXct("2026-11-26 18:00",tz=z),
              as.POSIXct("2026-12-10 09:00",tz=z),by="15 min")
  obs <- x |> select(plot,serial,time,date,all_of(unname(fields))) |>
    pivot_longer(all_of(unname(fields)),names_to="column",values_to="temp",values_drop_na=TRUE) |>
    mutate(variable=names(fields)[match(column,fields)])
  stopifnot(all(obs$time %in% grid),all(obs$plot %in% plots),all(is.finite(obs$temp)),
            !anyNA(obs$serial),!anyDuplicated(obs[c("serial","variable","time")]))
  traces <- obs |> group_by(plot,time,variable) |>
    summarise(n=n(),temperature=mean(temp),.groups="drop")
  stopifnot(nrow(traces)==16*length(grid),all(traces$n==3))
  sensors <- obs |> filter(date %in% dates) |> group_by(plot,date,variable,serial) |>
    summarise(n=n(),amplitude_K=max(temp)-min(temp),.groups="drop")
  stopifnot(nrow(sensors)==624,all(sensors$n==96))
  amp <- sensors |> group_by(plot,date,variable) |>
    summarise(n_sensors=n(),range_K=mean(amplitude_K),.groups="drop")
  stopifnot(nrow(amp)==208,all(amp$n_sensors==3))
  wide <- amp |> select(-n_sensors) |> pivot_wider(names_from=variable,values_from=range_K)
  # Plot-day comparisons avoid assuming a HOBO and a TOMST occupy the same point.
  # 0.5 K is an exploratory small-denominator guard, not an instrument specification.
  # All absolute differences are retained, including negative ones.
  segments <- c("1 m to 15 cm","15 cm to 2 cm","2 cm to soil","1 m to soil")
  contrast <- function(i,j,label) {
    a <- wide[[names(fields)[i]]]
    b <- wide[[names(fields)[j]]]
    data.frame(plot=wide$plot,date=wide$date,segment=label,upper_K=a,lower_K=b,
      attenuation_K=a-b,small_reference=a<0.5,
      buffering_pct=100*(a-b)/ifelse(a<0.5,NA_real_,a))
  }
  daily <- bind_rows(contrast(1,2,segments[1]),contrast(2,3,segments[2]),
                     contrast(3,4,segments[3]),contrast(1,4,segments[4])) |>
    mutate(segment=factor(segment,levels=segments)) |> arrange(segment,plot,date)
  main <- filter(daily,segment==segments[4])
  summarise_days <- function(d) d |> group_by(segment,plot) |>
    summarise(days=n(),valid_pct=sum(!small_reference),upper_mean_K=mean(upper_K),
      lower_mean_K=mean(lower_K),mean_attenuation_K=mean(attenuation_K),
      days_reduced=sum(attenuation_K>0),mean_daily_pct=mean(buffering_pct,na.rm=TRUE),
      median_daily_pct=median(buffering_pct,na.rm=TRUE),
      ratio_of_means_pct=100*(1-mean(lower_K)/mean(upper_K)),.groups="drop")
  overview <- summarise_days(daily)
  sensitivity <- summarise_days(filter(main,date!=as.Date("2026-12-05")))
  stopifnot(nrow(main)==52,all(overview$days==13),
            max(abs(rowSums(matrix(daily$attenuation_K,ncol=4)[,1:3])-main$attenuation_K))<1e-8)

  # Candidate timing: centered 3-point mean on continuous plot traces.
  # Search independently for a single local crest within +/-3 h, requiring
  # both a rise and a fall. Cluster neighboring maxima and take the middle
  # sampled time of a tied crest. Broad/competing peaks remain unresolved.
  peak <- function(y,h,lo,hi,threshold) {
    idx <- which(h>=lo & h<=hi)
    hits <- idx[vapply(idx,function(i) {
      w <- y[(i-12):(i+12)]
      isTRUE(y[i]>=max(w)-1e-9 && y[i]-min(w[1:12])>=threshold &&
             y[i]-min(w[14:25])>=threshold)
    },logical(1))]
    if (!length(hits)) return(list(t=NA_real_,reason="no distinct peak"))
    if (diff(range(h[hits]))>1.5) return(list(t=NA_real_,reason="multiple or broad peaks"))
    best <- hits[y[hits]>=max(y[hits])-1e-9]
    list(t=h[best[ceiling(length(best)/2)]],reason="candidate")
  }
  # Daytime air peaks 08:00-18:00 and soil peaks 08:00-03:00 next day.
  # Screening choices are exploratory. Repeat with a stricter soil threshold.
  curves <- traces |> filter(variable %in% c("t_1m","t_soil")) |>
    select(-n) |> pivot_wider(names_from=variable,values_from=temperature) |> arrange(plot,time)
  stamp <- function(day,h) if(is.na(h)) NA_character_ else
    format(as.POSIXct(paste(day,"00:00"),tz=z)+h*3600,"%Y-%m-%d %H:%M",tz=z)
  rows <- list()
  for(p in plots) {
    t <- filter(curves,plot==p)
    a <- as.numeric(stats::filter(t$t_1m,rep(1/3,3),sides=2))
    b <- as.numeric(stats::filter(t$t_soil,rep(1/3,3),sides=2))
    for(i in seq_along(dates)) {
      day <- dates[i]
      h <- as.numeric(difftime(t$time,as.POSIXct(paste(day,"00:00"),tz=z),units="hours"))
      air <- peak(a,h,8,18,0.5)
      for (cut in c(0.10,0.15)) {
        soil <- peak(b,h,8,27,cut)
        delta <- 60*(soil$t-air$t)
        reason <- if(is.na(air$t)) paste("air:",air$reason) else if(is.na(soil$t))
          paste("soil:",soil$reason) else if(delta<0 || delta>720)
          "outside 0-12 h follow-up" else "candidate"
        rows[[length(rows)+1]] <- data.frame(plot=p,date=day,soil_threshold_K=cut,
          air_peak_CET=stamp(day,air$t),soil_peak_CET=stamp(day,soil$t),
          signed_difference_min=delta,lag_min=if(reason=="candidate") delta else NA_real_,
          status=reason)
      }
    }
  }
  timing <- bind_rows(rows)
  lag_summary <- timing |> group_by(plot,soil_threshold_K) |>
    summarise(days=n(),candidates=sum(!is.na(lag_min)),unresolved=sum(is.na(lag_min)),
              median_candidate_min=median(lag_min,na.rm=TRUE),.groups="drop")
  stopifnot(nrow(timing)==104,all(lag_summary$days==13))
  if (!dir.create(dest,recursive=TRUE)) stop("Cannot create new export folder.")
  save_table <- function(d,name) write.csv(d,file.path(dest,name),row.names=FALSE,na="")
  save_table(wide,"01_daily_ranges_K.csv")
  save_table(daily,"02_daily_attenuation.csv")
  save_table(overview,"03_summary.csv")
  save_table(sensitivity,"04_sensitivity_without_Dec05.csv")
  save_table(timing,"05_peak_screen.csv")
  save_table(lag_summary,"06_peak_summary.csv")
  print(as.data.frame(filter(overview,segment==segments[4])))
  print(as.data.frame(lag_summary))

  style <- theme_minimal(base_size=13) +
    theme(legend.position="bottom",strip.text=element_text(face="bold"),
          plot.title=element_text(face="bold"),panel.grid.minor=element_blank())
  day_axis <- scale_x_date(breaks=dates[seq(1,13,2)],date_labels="%d %b")
  charts <- list()
  prof <- amp |> mutate(height=factor(variable,levels=rev(names(fields)),labels=rev(heights)))
  charts$profile <- ggplot(prof,aes(range_K,height,colour=plot)) +
    geom_point(alpha=0.4,size=2) + stat_summary(orientation="y",fun=mean,geom="point",shape=18,size=5) +
    facet_wrap(~plot,ncol=2) + scale_colour_manual(values=pal) + guides(colour="none") +
    labs(title="Daily temperature range by height",subtitle="Circles show 13 days. Diamonds mark the mean. Positions are categorical.",
         x="Daily maximum minus minimum (K)",y=NULL) + style
  charts$attenuation <- ggplot(daily,aes(date,attenuation_K,colour=plot)) +
    geom_hline(yintercept=0,linetype=2) + geom_line() + geom_point(size=2) +
    facet_wrap(~segment,ncol=2) + scale_colour_manual(values=pal) + day_axis +
    labs(title="Where does the daily range decrease?",subtitle="Positive = smaller range below. Negative = larger range below.",
         x="Local date (CET), 2026",y="Upper minus lower range (K)",colour=NULL) + style
  charts$buffering <- ggplot(main,aes(date,buffering_pct,colour=plot)) +
    geom_line(linewidth=0.8) + geom_point(size=2.5) + scale_colour_manual(values=pal) + day_axis +
    labs(title="Air to soil buffering by day",subtitle="Daily range at 1 m compared with soil at -6 cm. Each day has equal weight.",
         x="Local date (CET), 2026",y="Reduction in daily range (%)",colour=NULL) + style
  tile <- timing |> mutate(rule=factor(soil_threshold_K,labels=c("Soil rise and fall >= 0.10 K","Soil rise and fall >= 0.15 K")))
  charts$peak_screen <- ggplot(tile,aes(date,plot,fill=lag_min)) +
    geom_tile(width=0.96,height=0.94) +
    geom_text(aes(label=ifelse(is.na(lag_min),"--",lag_min)),size=3.8) +
    facet_wrap(~rule,ncol=1) + scale_x_date(breaks=dates,date_labels="%d %b") +
    scale_fill_gradient(low="#e0f3ef",high="#52a7bb",na.value="#ececec") +
    labs(title="Candidate air-to-soil peak delays",subtitle="Minutes after the air peak. Grey cells are unresolved, not zero delay.",
         x="Local date of air peak (CET), 2026",y=NULL,fill="Minutes") + style
  # Check all candidate days visually. Each panel spans 06:00 to 06:00 next day.
  for (p in plots) {
    t <- filter(curves,plot==p)
    t$day <- as.Date(t$time-6*3600,tz=z)
    t$hour <- as.numeric(difftime(t$time,as.POSIXct(paste(t$day,"00:00"),tz=z),units="hours"))
    view <- t |> filter(day %in% dates) |> pivot_longer(c(t_1m,t_soil),names_to="source",values_to="temperature")
    charts[[paste0("curves_",p)]] <- ggplot(view,aes(hour,temperature,colour=source)) +
      geom_line(linewidth=0.6) + facet_wrap(~day,ncol=4) +
      scale_colour_manual(values=c(t_1m="#1766AA",t_soil="#984F14"),labels=c("Air +1 m","Soil -6 cm")) +
      scale_x_continuous(breaks=c(6,12,18,24,30),labels=c("06","12","18","00","06")) +
      labs(title=paste(p,"| Inspect paired temperature curves"),subtitle="Unsmoothed plot means from 06:00 to the next morning. Dates refer to the first morning.",
           x="Hour (CET)",y="Temperature (deg C)",colour=NULL) + style
  }
  for (i in seq_along(charts)) {
    ggsave(file.path(dest,sprintf("%02d_%s.png",i,names(charts)[i])),charts[[i]],
           width=14,height=if(i>4) 10 else 8,dpi=300,bg="white")
    if(interactive()) print(charts[[i]])
  }
  message("Saved to ",dest)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(daily=daily,summary=overview,timing=timing,graphs=charts,folder=dest))
}
stage6_results <- stage6()
