review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 7B | Open group4.Rproj, open this script outside analysis/, click Source.
# Base R only. No download or prior R session needed. No repository writes.
# DWD CDC Goettingen 01691, provisional hourly precipitation, retrieved 20 Dec 2026.
# https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/precipitation/recent/stundenwerte_RR_01691_akt.zip
# Source ZIP SHA256 3EE8DF77D0951090ED0AA0CA80EE01DEFBA48FF8E83389DB6B1358945DDF00CC
# Selected hourly rows are embedded at the end. Station report time is a proxy.
stage7b <- function(station) {
  root <- Sys.getenv("STAGE7B_EXPORT",unset=file.path(review_home,"Stage_07B_Precipitation"))
  dest <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  tz <- "Europe/Berlin"
  at <- function(x) as.POSIXct(x,format="%Y-%m-%d %H:%M",tz=tz)
  stamp <- function(x) format(x,"%Y-%m-%d %H:%M",tz=tz)
  src <- "output/master/loggers_15min.csv"
  if(!file.exists(src)) stop("Open group4.Rproj first.")
  raw <- read.csv(src,colClasses=c(serial="character"))
  x <- subset(raw,instrument=="TOMST TMS-4")
  x$t <- at(x$datetime_CET)
  grid <- seq(at("2026-11-26 18:00"),at("2026-12-10 09:00"),by="15 min")
  pal <- c("N-C"="#006B60","N-D"="#3366BB","S-C"="#CC5500","S-D"="#8A428E")
  meta <- unique(x[c("plot","replicate","serial")])
  meta <- meta[order(meta$plot,meta$replicate),]
  stopifnot(nrow(meta)==12,!anyNA(meta),!anyDuplicated(meta$serial),
    setequal(meta$plot,names(pal)),all(table(meta$plot,meta$replicate)==1),
    nrow(x)==12*length(grid),all(x$t %in% grid),!anyDuplicated(x[c("serial","t")]))
  m <- sapply(meta$serial,function(id) {
    r <- x[x$serial==id,]
    r$soil_moisture_raw_counts[match(grid,r$t)]
  })
  stopifnot(all(is.finite(m)))
  idx <- lapply(names(pal),function(p) which(meta$plot==p))
  names(idx) <- names(pal)
  means <- function(a) sapply(idx,function(i) rowMeans(a[,i,drop=FALSE]))
  spreads <- function(a) sapply(idx,function(i) apply(a[,i,drop=FALSE],1,sd))
  avg <- means(m); spatial <- spreads(m)

  # 1. Convert UTC only once. Keep flagged precipitation even when R1 rounds to zero.
  w <- station
  tt <- as.POSIXct(as.character(w$UTC),format="%Y%m%d%H",tz="UTC")
  attr(tt,"tzone") <- tz  # Display the same instants in the logger time zone.
  stopifnot(length(tt)==328,all(tt==grid[seq(1,length(grid),4)]),
            all(w$mm>=0),all(w$indicator %in% 0:1),all(w$QN==1))
  w$report_CET <- stamp(tt)
  w$wet <- w$indicator==1 | w$mm>0
  w$cumulative_mm <- cumsum(w$mm)
  # Group flagged reports separated by fewer than six dry hourly reports.
  # Summarize measurable episodes, retaining all trace flags for dry checks.
  ix <- which(w$wet)
  groups <- split(ix,cumsum(c(TRUE,diff(ix)>6)))
  groups <- Filter(function(j) sum(w$mm[j])>0,groups)
  episodes <- do.call(rbind,lapply(groups,function(j) {
    a <- min(j); b <- max(j)
    after <- which(seq_along(tt)>b & w$wet)
    last <- if(length(after)) min(after)-1 else length(tt)
    data.frame(first_report=stamp(tt[a]),first_positive=stamp(tt[min(j[w$mm[j]>0])]),
      last_flag=stamp(tt[b]),mm=sum(w$mm[j]),dry_reports_after=last-b,
      dry_check_end=stamp(tt[last]),last_observed_end=last==length(tt),
      prior_6_dry=a>6 && !any(w$wet[(a-6):(a-1)]))
  }))
  rownames(episodes) <- NULL
  # 2. Compare confirmed station episodes and the two signal-selected Stage 7 windows.
  # Six-hour sensor medians before each reference, including 24 readings.
  e <- episodes[episodes$prior_6_dry,]
  anchors <- data.frame(type=c(rep("Station episode",nrow(e)),rep("Stage 7 pulse",2)),
    start=c(e$first_report,"2026-12-08 05:15","2026-12-09 14:00"))
  sensor_rows <- plot_rows <- timing <- curves <- list()
  for(i in seq_len(nrow(anchors))) {
    anchor <- at(anchors$start[i])
    zero <- match(anchor,grid)
    stopifnot(zero>24,zero+56<=nrow(m))
    pre <- (zero-24):(zero-1)
    base <- apply(m[pre,,drop=FALSE],2,median)
    take <- (zero-24):(zero+56)
    delta <- sweep(m[take,,drop=FALSE],2,base,"-")
    hours <- (-24:56)/4
    change <- means(delta)
    key <- anchors[i,]
    curves[[i]] <- data.frame(type=key$type,reference_CET=key$start,hours,
      CET=stamp(grid[take]),change,check.names=FALSE)
    for(h in c(0,3,6,8,12,14)) {
      k <- zero+4*h
      # Sum station reports strictly after reference through h. No partial-hour allocation.
      reported <- sum(w$mm[tt>anchor & tt<=grid[k]])
      sensor_rows[[length(sensor_rows)+1]] <- data.frame(type=key$type,
        reference_CET=key$start,hours=h,meta,baseline=base,reading=m[k,],change=m[k,]-base)
      plot_rows[[length(plot_rows)+1]] <- data.frame(type=key$type,
        reference_CET=key$start,hours=h,station_mm_since_reference=reported,
        plot=names(pal),baseline=sapply(idx,function(j) mean(base[j])),
        mean_change=change[hours==h,],pre_mean_spatial_SD=colMeans(spatial[pre,]),
        spatial_SD_at_time=spatial[k,])
    }
    # 3. Exploratory timing only for station episodes. Two consecutive readings
    # at or above baseline + 25 or 50 counts. Neither threshold is a calibration.
    if(key$type=="Station episode") for(cut in c(25,50)) {
      lag_h <- apply(delta[hours>=0 & hours<=12,,drop=FALSE],2,function(v) {
        hit <- v>=cut
        first <- which(head(hit,-1)&tail(hit,-1))[1]
        if(is.na(first)) NA_real_ else (first-1)/4
      })
      timing[[length(timing)+1]] <- data.frame(reference_CET=key$start,meta,
        threshold_counts=cut,relative_hours=lag_h,
        status=ifelse(is.na(lag_h),"not sustained within 12 h",
          ifelse(lag_h==0,"already elevated at reference","candidate")))
    }
  }
  responses <- do.call(rbind,sensor_rows)
  byplot <- do.call(rbind,plot_rows)
  delays <- do.call(rbind,timing)
  # 4. Fixed six-hour declines only when all six subsequent station reports
  # show zero precipitation AND no precipitation flag. No extrapolation.
  recession <- do.call(rbind,lapply(seq_len(nrow(episodes)),function(i) {
    k <- match(episodes$last_flag[i],stamp(grid))
    ok <- episodes$dry_reports_after[i]>=6
    end <- if(ok) m[k+24,] else rep(NA_real_,12)
    data.frame(last_flag_CET=episodes$last_flag[i],meta,eligible=ok,
      counts_at_last_flag=m[k,],counts_after_6h=end,decline_counts_per_hour=(m[k,]-end)/6)
  }))
  if(!dir.create(dest,recursive=TRUE)) stop("Cannot create new folder")
  save_csv <- function(d,name) write.csv(d,file.path(dest,name),row.names=FALSE,na="")
  save_csv(w,"01_station_hourly.csv")
  save_csv(episodes,"02_precipitation_episodes.csv")
  save_csv(responses,"03_sensor_changes.csv")
  save_csv(byplot,"04_plot_changes_and_spatial_SD.csv")
  save_csv(delays,"05_candidate_response_times.csv")
  save_csv(recession,"06_six_hour_declines.csv")
  save_csv(do.call(rbind,curves),"07_relative_curves.csv")
  save_csv(data.frame(CET=stamp(grid),avg,check.names=FALSE),"08_plot_means.csv")

  # 5. Align precipitation, cumulative amount and observations on a common clock.
  draw_series <- function(start,end,title) {
    old <- par(mfrow=c(3,1),mar=c(2.6,4.6,1.8,1),oma=c(1,0,2,0),las=1)
    on.exit(par(old))
    a <- at(start); b <- at(end)
    hr <- function(t) as.numeric(difftime(t,a,units="hours"))
    j <- tt>=a & tt<=b; k <- grid>=a & grid<=b
    breaks <- seq(0,hr(b),if(hr(b)>100) 48 else 6)
    axis_x <- function() axis(1,breaks,format(a+3600*breaks,if(hr(b)>100) "%d %b" else "%d/%m %Hh",tz=tz),cex.axis=.8)
    plot(hr(tt[j]),w$mm[j],type="h",lwd=4,col="#27649A",xaxs="i",xaxt="n",
         xlab="",ylab="Hourly mm",main="DWD 01691 | Precipitation at report time")
    axis_x()
    plot(hr(tt[j]),cumsum(w$mm[j]),type="s",col="#27649A",lwd=2,xaxs="i",
         xaxt="n",xlab="",ylab="Cumulative mm",main="Sum of station reports in this panel")
    axis_x()
    matplot(hr(grid[k]),avg[k,],type="l",col=pal,lty=1,lwd=2,xaxs="i",
            xaxt="n",xlab="",ylab="Raw counts",main="TOMST | Three sensors per plot")
    axis_x(); legend("topleft",names(pal),col=pal,lty=1,lwd=2,horiz=TRUE,bty="n",cex=.85)
    mtext(title,outer=TRUE,side=3,font=2,cex=1.2)
    mtext("CET 2026 | Provisional DWD station data and Group 4 field observations",outer=TRUE,side=1,cex=.85)
  }
  compare <- function(kind) {
    use <- which(anchors$type==kind)
    old <- par(mfrow=c(length(use),1),mar=c(3.5,4.5,2.4,1),oma=c(1,0,2,0),las=1)
    on.exit(par(old))
    limits <- range(unlist(lapply(curves[use],function(d) d[names(pal)])))
    for(i in use) {
      d <- curves[[i]]
      matplot(d$hours,d[names(pal)],type="l",lty=1,lwd=2,col=pal,ylim=limits,
        xlab="Hours from reference",ylab="Change in counts",main=paste(kind,"|",anchors$start[i],"CET"))
      abline(v=0,h=0,col="grey50",lty=2)
      legend("topleft",names(pal),col=pal,lty=1,lwd=2,horiz=TRUE,bty="n",cex=.8)
    }
    mtext("Change from each sensor's preceding six-hour median",outer=TRUE,side=3,font=2)
  }
  spread <- function() {
    old <- par(mar=c(4,5,4,1),las=1);on.exit(par(old))
    matplot(seq_along(grid),spatial,type="l",lty=1,lwd=2,col=pal,xaxt="n",
      xlab="Local date (CET), 2026",ylab="Spatial SD (raw counts)",main="Moisture variation among three sensors per plot")
    tick <- which(format(grid,"%H:%M",tz=tz)=="00:00")
    axis(1,tick,format(grid[tick],"%d %b",tz=tz),cex.axis=.8)
    abline(v=match(episodes$first_report,stamp(grid)),col="grey45",lty=2)
    legend("topleft",names(pal),col=pal,lty=1,lwd=2,horiz=TRUE,bty="n")
    mtext("Dashed lines mark first station flags for measurable episodes",side=3,cex=.85)
  }
  charts <- list(full=function() draw_series(stamp(min(grid)),stamp(max(grid)),"Entire monitoring period"),
    december=function() draw_series("2026-12-07 18:00","2026-12-10 06:00","8-9 December | Shared wet period"),
    episodes=function() compare("Station episode"),pulses=function() compare("Stage 7 pulse"),spatial_SD=spread)
  for(nm in names(charts)) {
    png(file.path(dest,paste0(nm,".png")),width=3600,height=2400,res=250)
    tryCatch(charts[[nm]](),finally=dev.off())
    if(interactive()) charts[[nm]]()
  }
  writeLines(c("DWD CDC hourly precipitation | Goettingen 01691 | provisional archive 20 December 2026",
    "https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/precipitation/recent/stundenwerte_RR_01691_akt.zip",
    "UTC converted to CET. Totals sum reports by timestamp. Station data are not throughfall measurements.",
    "Separate episodes require six consecutive unflagged zero reports. Trace flags are retained.",
    "Station episode reference = first flagged report, including traces. Stage 7 pulse reference = sensor-selected window start.",
    "The 6 h median before a pulse can include precipitation. Pulse windows are not independent rainfall events.",
    "Changes use uncalibrated counts. Candidate timing uses two consecutive observations and a 12 h window.",
    "Hourly station reporting and local differences limit timing. These are not estimates of infiltration velocity.",
    "Blank decline values mean fewer than six dry reports followed the episode. Positive decline means counts fell."),
    file.path(dest,"READ_ME.txt"))
  print(episodes);message("Saved to ",dest)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(folder=dest,episodes=episodes,changes=byplot,timing=delays,recession=recession))
}

# Station extract: UTC timestamp, precipitation in mm, precipitation flag, quality level.
station7b <- read.csv(text="UTC,mm,indicator,QN
2026112617,0.0,0,1
2026112618,0.0,0,1
2026112619,0.0,0,1
2026112620,0.0,0,1
2026112621,0.0,0,1
2026112622,0.0,0,1
2026112623,0.0,0,1
2026112700,0.0,0,1
2026112701,0.0,0,1
2026112702,0.0,0,1
2026112703,0.0,0,1
2026112704,0.0,0,1
2026112705,0.0,0,1
2026112706,0.0,1,1
2026112707,0.0,1,1
2026112708,0.0,1,1
2026112709,0.0,1,1
2026112710,0.0,1,1
2026112711,0.0,0,1
2026112712,0.0,0,1
2026112713,0.0,0,1
2026112714,0.0,0,1
2026112715,0.0,0,1
2026112716,0.0,0,1
2026112717,0.0,0,1
2026112718,0.0,0,1
2026112719,0.0,0,1
2026112720,0.0,0,1
2026112721,0.0,0,1
2026112722,0.0,0,1
2026112723,0.0,0,1
2026112800,0.0,0,1
2026112801,0.0,0,1
2026112802,0.0,0,1
2026112803,0.0,0,1
2026112804,0.0,0,1
2026112805,0.0,0,1
2026112806,0.0,0,1
2026112807,0.0,0,1
2026112808,0.0,0,1
2026112809,0.0,0,1
2026112810,0.0,0,1
2026112811,0.0,0,1
2026112812,0.0,0,1
2026112813,0.0,0,1
2026112814,0.0,0,1
2026112815,0.0,0,1
2026112816,0.0,0,1
2026112817,0.0,0,1
2026112818,0.0,0,1
2026112819,0.0,0,1
2026112820,0.0,0,1
2026112821,0.0,0,1
2026112822,0.0,0,1
2026112823,0.0,0,1
2026112900,0.0,0,1
2026112901,0.0,0,1
2026112902,0.0,0,1
2026112903,0.0,0,1
2026112904,0.0,0,1
2026112905,0.0,0,1
2026112906,0.0,0,1
2026112907,0.0,0,1
2026112908,0.0,0,1
2026112909,0.0,0,1
2026112910,0.0,0,1
2026112911,0.0,0,1
2026112912,0.0,0,1
2026112913,0.0,0,1
2026112914,0.0,0,1
2026112915,0.0,0,1
2026112916,0.0,0,1
2026112917,0.0,0,1
2026112918,0.0,0,1
2026112919,0.0,0,1
2026112920,0.0,0,1
2026112921,0.0,0,1
2026112922,0.0,1,1
2026112923,0.4,1,1
2026113000,0.4,1,1
2026113001,0.6,1,1
2026113002,0.3,1,1
2026113003,0.1,1,1
2026113004,0.4,1,1
2026113005,0.1,1,1
2026113006,0.0,0,1
2026113007,0.0,0,1
2026113008,0.0,0,1
2026113009,0.0,0,1
2026113010,0.0,0,1
2026113011,0.0,0,1
2026113012,0.0,0,1
2026113013,0.0,0,1
2026113014,0.0,0,1
2026113015,0.0,0,1
2026113016,0.0,0,1
2026113017,0.0,0,1
2026113018,0.0,0,1
2026113019,0.0,0,1
2026113020,0.0,0,1
2026113021,0.0,0,1
2026113022,0.0,0,1
2026113023,0.0,0,1
2026120100,0.0,0,1
2026120101,0.0,0,1
2026120102,0.0,0,1
2026120103,0.0,0,1
2026120104,0.0,0,1
2026120105,0.0,0,1
2026120106,0.0,0,1
2026120107,0.0,0,1
2026120108,0.0,0,1
2026120109,0.0,0,1
2026120110,0.0,0,1
2026120111,0.0,0,1
2026120112,0.0,0,1
2026120113,0.0,0,1
2026120114,0.0,0,1
2026120115,0.0,0,1
2026120116,0.0,0,1
2026120117,0.0,0,1
2026120118,0.0,0,1
2026120119,0.0,0,1
2026120120,0.0,0,1
2026120121,0.0,0,1
2026120122,0.0,0,1
2026120123,0.0,0,1
2026120200,0.0,0,1
2026120201,0.0,0,1
2026120202,0.0,0,1
2026120203,0.0,0,1
2026120204,0.0,0,1
2026120205,0.0,0,1
2026120206,0.0,0,1
2026120207,0.0,0,1
2026120208,0.0,0,1
2026120209,0.0,0,1
2026120210,0.0,0,1
2026120211,0.0,0,1
2026120212,0.0,0,1
2026120213,0.0,0,1
2026120214,0.0,0,1
2026120215,0.0,0,1
2026120216,0.0,1,1
2026120217,0.0,0,1
2026120218,0.0,0,1
2026120219,0.0,0,1
2026120220,0.0,0,1
2026120221,0.0,0,1
2026120222,0.0,0,1
2026120223,0.0,0,1
2026120300,0.0,0,1
2026120301,0.0,0,1
2026120302,0.0,0,1
2026120303,0.0,0,1
2026120304,0.0,0,1
2026120305,0.0,0,1
2026120306,0.0,0,1
2026120307,0.0,0,1
2026120308,0.0,0,1
2026120309,0.0,0,1
2026120310,0.0,0,1
2026120311,0.0,0,1
2026120312,0.0,0,1
2026120313,0.0,0,1
2026120314,0.0,0,1
2026120315,0.0,0,1
2026120316,0.0,0,1
2026120317,0.0,1,1
2026120318,0.0,1,1
2026120319,0.0,1,1
2026120320,0.0,0,1
2026120321,0.0,0,1
2026120322,0.0,0,1
2026120323,0.0,0,1
2026120400,0.0,0,1
2026120401,0.0,0,1
2026120402,0.0,0,1
2026120403,0.0,0,1
2026120404,0.0,0,1
2026120405,0.0,0,1
2026120406,0.0,0,1
2026120407,0.0,0,1
2026120408,0.0,0,1
2026120409,0.0,0,1
2026120410,0.0,0,1
2026120411,0.0,0,1
2026120412,0.0,0,1
2026120413,0.0,0,1
2026120414,0.0,0,1
2026120415,0.0,0,1
2026120416,0.0,0,1
2026120417,0.0,0,1
2026120418,0.0,0,1
2026120419,0.0,0,1
2026120420,0.0,0,1
2026120421,0.0,0,1
2026120422,0.0,0,1
2026120423,0.0,0,1
2026120500,0.0,0,1
2026120501,0.0,0,1
2026120502,0.0,0,1
2026120503,0.0,0,1
2026120504,0.0,0,1
2026120505,0.0,0,1
2026120506,0.0,0,1
2026120507,0.0,0,1
2026120508,0.0,0,1
2026120509,0.0,0,1
2026120510,0.0,0,1
2026120511,0.0,0,1
2026120512,0.0,0,1
2026120513,0.0,0,1
2026120514,0.0,0,1
2026120515,0.0,0,1
2026120516,0.0,0,1
2026120517,0.0,0,1
2026120518,0.0,0,1
2026120519,0.0,0,1
2026120520,0.0,0,1
2026120521,0.0,0,1
2026120522,0.0,0,1
2026120523,0.0,0,1
2026120600,0.0,0,1
2026120601,0.0,0,1
2026120602,0.0,0,1
2026120603,0.0,0,1
2026120604,0.0,0,1
2026120605,0.0,0,1
2026120606,0.0,0,1
2026120607,0.0,1,1
2026120608,0.0,0,1
2026120609,0.0,0,1
2026120610,0.0,0,1
2026120611,0.0,0,1
2026120612,0.0,0,1
2026120613,0.0,0,1
2026120614,0.0,0,1
2026120615,0.0,0,1
2026120616,0.0,0,1
2026120617,0.0,0,1
2026120618,0.0,0,1
2026120619,0.0,0,1
2026120620,0.0,0,1
2026120621,0.0,0,1
2026120622,0.0,0,1
2026120623,0.0,0,1
2026120700,0.0,0,1
2026120701,0.0,0,1
2026120702,0.0,0,1
2026120703,0.0,0,1
2026120704,0.0,0,1
2026120705,0.0,0,1
2026120706,0.0,0,1
2026120707,0.0,0,1
2026120708,0.0,0,1
2026120709,0.0,0,1
2026120710,0.0,0,1
2026120711,0.0,0,1
2026120712,0.0,0,1
2026120713,0.0,0,1
2026120714,0.0,0,1
2026120715,0.0,0,1
2026120716,0.0,0,1
2026120717,0.0,0,1
2026120718,0.0,0,1
2026120719,0.0,0,1
2026120720,0.0,0,1
2026120721,0.0,0,1
2026120722,0.0,0,1
2026120723,0.0,0,1
2026120800,0.0,1,1
2026120801,0.2,1,1
2026120802,0.4,1,1
2026120803,0.4,1,1
2026120804,0.3,1,1
2026120805,0.7,1,1
2026120806,1.0,1,1
2026120807,0.7,1,1
2026120808,0.5,1,1
2026120809,0.2,1,1
2026120810,0.2,1,1
2026120811,0.1,1,1
2026120812,0.0,1,1
2026120813,0.2,1,1
2026120814,1.2,1,1
2026120815,0.4,1,1
2026120816,0.7,1,1
2026120817,0.3,1,1
2026120818,0.8,1,1
2026120819,0.5,1,1
2026120820,0.7,1,1
2026120821,0.4,1,1
2026120822,0.4,1,1
2026120823,0.2,1,1
2026120900,0.4,1,1
2026120901,1.1,1,1
2026120902,0.4,1,1
2026120903,0.0,1,1
2026120904,0.1,1,1
2026120905,0.0,1,1
2026120906,0.0,1,1
2026120907,0.9,1,1
2026120908,0.4,1,1
2026120909,0.0,1,1
2026120910,0.0,1,1
2026120911,0.1,1,1
2026120912,0.0,1,1
2026120913,0.1,1,1
2026120914,0.7,1,1
2026120915,0.1,1,1
2026120916,1.4,1,1
2026120917,0.4,1,1
2026120918,0.1,1,1
2026120919,0.0,1,1
2026120920,0.2,1,1
2026120921,0.1,1,1
2026120922,0.0,1,1
2026120923,0.0,1,1
2026121000,0.0,1,1
2026121001,0.0,1,1
2026121002,0.0,1,1
2026121003,0.0,1,1
2026121004,0.1,1,1
2026121005,0.0,0,1
2026121006,0.0,0,1
2026121007,0.0,1,1
2026121008,0.0,1,1")
stage7b_results <- stage7b(station7b)
