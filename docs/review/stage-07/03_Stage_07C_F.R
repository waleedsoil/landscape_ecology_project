review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stages 7C-F | Open group4.Rproj, open this script outside analysis/, click Source.
# Base R only. No download or prior R session needed. No repository writes.
# DWD CDC Goettingen 01691, provisional hourly precipitation, retrieved 20 Dec 2026.
# https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/precipitation/recent/stundenwerte_RR_01691_akt.zip
# Source ZIP SHA256 3EE8DF77D0951090ED0AA0CA80EE01DEFBA48FF8E83389DB6B1358945DDF00CC
# Selected hourly rows are embedded at the end. Station report time is a proxy.
stage7cf <- function(station) {
  root <- Sys.getenv("STAGE7CF_EXPORT",unset=file.path(review_home,"Stage_07C_F"))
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
  days <- split(seq_along(grid),format(grid,"%Y-%m-%d",tz=tz))
  days <- Filter(function(j) length(j)==96,days)
  stopifnot(length(days)==13)
  dates <- names(days)
  labs <- format(as.Date(dates),"%d %b")
  P <- names(pal)
  bind <- function(z) do.call(rbind,z)
  daily_stats <- function(y) data.frame(mean_counts=colMeans(y),minimum=apply(y,2,min),
    maximum=apply(y,2,max),amplitude=apply(y,2,function(v) diff(range(v))),temporal_SD=apply(y,2,sd))
  sensor <- bind(lapply(dates,function(d) data.frame(date=d,meta,daily_stats(m[days[[d]],]))))
  plots <- bind(lapply(dates,function(d){
    j <- days[[d]]
    data.frame(date=d,plot=P,daily_stats(avg[j,]),mean_spatial_SD=colMeans(spatial[j,]),
      mean_sensor_amplitude=sapply(idx,function(k) mean(sensor$amplitude[sensor$date==d][k])))
  }))
  ranks <- data.frame(date=dates,mean_counts=sapply(days,function(j) mean(m[j,])),
    station_mm=sapply(dates,function(d) sum(w$mm[substr(w$report_CET,1,10)==d])))
  pick <- c(which.min(ranks$mean_counts),which.max(ranks$mean_counts))
  stopifnot(length(unique(pick))==2)
  sel <- dates[pick]
  labels <- c("Relatively dry","Relatively wet")
  ranks$condition <- "Intermediate"
  ranks$condition[pick] <- labels
  dir.create(root,recursive=TRUE,showWarnings=FALSE)
  if(!dir.create(dest)) stop("Unable to create a fresh output directory.")
  save_table <- function(x,n) write.csv(x,file.path(dest,paste0(n,".csv")),row.names=FALSE)
  save_table(sensor,"7C_daily_sensors")
  save_table(plots,"7C_daily_plots")
  save_table(ranks,"7C_day_selection")
  save_table(bind(lapply(sel,function(d){
    j <- days[[d]]
    bind(lapply(P,function(p) data.frame(CET=stamp(grid[j]),plot=p,mean_counts=avg[j,p],
      spatial_SD=spatial[j,p])))
  })),"7D_diurnal")
  save_table(w,"7D_station")
  figure <- function(n,panels,draw){
    png(file.path(dest,paste0(n,".png")),width=3000,height=2000,res=200)
    on.exit(dev.off())
    par(mfrow=panels,mar=c(4.4,5,3.3,1.3),las=1,mgp=c(2.8,.8,0))
    draw()
  }
  key <- function() legend("top",P,col=pal,lty=1,lwd=3,bty="n",horiz=TRUE,cex=.86)
  pad <- function(x){r <- range(x);r+c(-.05,.23)*max(1,diff(r))}
  trend <- function(v,title,unit){
    y <- matrix(plots[[v]],ncol=4,byrow=TRUE)
    matplot(1:13,y,type="n",xaxt="n",ylim=pad(y),ylab=unit,xlab="Local date (CET), 2026",main=title)
    abline(v=pick,col="grey70",lty=2)
    matlines(1:13,y,type="o",pch=16,col=pal,lty=1,lwd=2)
    axis(1,1:13,labs,cex.axis=.82);key()
  }
  figure("7C_daily",c(2,1),function(){
    trend("mean_counts",paste("Daily mean moisture  |  Lowest",labs[pick[1]]," / Highest",labs[pick[2]]),"Raw counts")
    trend("amplitude","Daily range of the plot mean  |  Maximum minus minimum","Range (counts)")
  })
  jj <- unlist(days[sel])
  lim <- range(avg[jj,]-spatial[jj,],avg[jj,]+spatial[jj,])
  h <- (0:95)/4
  figure("7D_contrast",c(2,2),function(){
    for(a in 1:2){
      b <- substr(w$report_CET,1,10)==sel[a]
      plot(0:23,w$mm[b],type="h",lwd=5,col="#336699",xlim=c(0,24),ylim=c(0,max(w$mm)*1.1),
        main=paste(labels[a],sel[a]," | ",sum(w$mm[b]),"mm"),xlab="Station report hour (CET)",ylab="Precipitation (mm)")
    }
    for(a in 1:2){
      j <- days[[sel[a]]]
      matplot(h,avg[j,],type="n",xlim=c(0,24),ylim=pad(lim),main=paste(labels[a]," | Mean +/- 1 spatial SD"),
        xlab="Hour (CET)",ylab="Raw counts")
      for(p in P) polygon(c(h,rev(h)),c(avg[j,p]-spatial[j,p],rev(avg[j,p]+spatial[j,p])),
        col=adjustcolor(pal[p],alpha.f=.12),border=NA)
      matlines(h,avg[j,],col=pal,lty=1,lwd=2.5);key()
    }
  })
  # 7E. Same sensor-selected references as Stage 7B, both in one wet period.
  anchors <- c("2026-12-08 05:15","2026-12-09 14:00")
  response <- bind(lapply(anchors,function(a){
    k <- match(at(a),grid)
    base <- apply(m[(k-24):(k-1),],2,median)
    rain <- sum(w$mm[tt>grid[k] & tt<=grid[k+12]])
    data.frame(reference_CET=a,meta,baseline=base,start=m[k,],at3=m[k+12,],
      change_from_baseline=m[k+12,]-base,rise_0_3=m[k+12,]-m[k,],station_mm_0_3=rain,
      rise_per_station_mm=(m[k+12,]-m[k,])/rain,
      decline_3_12=m[k+12,]-m[k+48,],station_mm_3_12=sum(w$mm[tt>grid[k+12] & tt<=grid[k+48]]))
  }))
  save_table(response,"7E_pulses")
  paired <- function(y,lab,title,unit){
    matplot(1:2,y,type="n",xaxt="n",xlim=c(.8,2.2),ylim=pad(y),ylab=unit,xlab="",main=title)
    axis(1,1:2,lab)
    matlines(1:2,y,type="o",col=pal[meta$plot],pch=14+as.integer(factor(meta$replicate)),lty=1,lwd=1.7)
    key()
  }
  figure("7E_response",c(2,2),function(){
    with(response,{
      plot(baseline,rise_0_3,pch=ifelse(reference_CET==anchors[1],16,17),col=pal[plot],cex=1.5,
        main="Initial moisture and three-hour rise",xlab="Previous six-hour median",ylab="Change (counts)",ylim=pad(rise_0_3))
      legend("top",c("8 Dec","9 Dec"),pch=c(16,17),horiz=TRUE,bty="n")
    })
    for(v in c("change_from_baseline","rise_0_3","decline_3_12")){
      title <- switch(v,change_from_baseline="At +3 h relative to baseline",rise_0_3="Actual rise from 0 to +3 h",
        decline_3_12="Decline from +3 to +12 h | Negative means gain")
      paired(matrix(response[[v]],2,byrow=TRUE),c("8 Dec","9 Dec"),title,"Counts")
    }
  })
  # 7F. Keep the same sensors paired across days.
  z <- sapply(sel,function(d) sensor$mean_counts[sensor$date==d])
  save_table(data.frame(meta,dry_date=sel[1],wet_date=sel[2],dry=z[,1],wet=z[,2],difference=z[,2]-z[,1]),"7F_pairs")
  figure("7F_variability",c(2,1),function(){
    trend("mean_spatial_SD","Mean of 96 within-plot standard deviations per day","Spatial SD (counts)")
    paired(t(z),paste(labels,sel),"Daily means | Each line follows one sensor","Raw counts")
  })
  figure("7F_individual",c(2,2),function(){
    for(p in P){
      y <- cbind(m[days[[sel[1]]],idx[[p]]],m[days[[sel[2]]],idx[[p]]])
      cols <- c("#336699","#B85B18","#006B60")
      matplot(h,y,type="l",col=rep(cols,2),lty=rep(1:2,each=3),lwd=2,ylim=pad(m[jj,]),
        main=paste(p," | Solid",sel[1]," / Dashed",sel[2]),ylab="Raw counts",xlab="Hour (CET)")
      legend("top",paste("Rep",meta$replicate[idx[[p]]]),col=cols,lwd=2,horiz=TRUE,bty="n")
    }
  })
  writeLines(c("TOMST uncalibrated counts, CET. Complete days have 96 observations per sensor.",
    paste("Lowest and highest across 12 sensors:",paste(sel,collapse=" / ")),
    "Plot statistics use the three-sensor mean time series. Temporal SD is across time. Spatial SD is across three sensors.",
    "Extremes were selected on the outcome. They illustrate relative conditions, not independent treatment replicates.",
    "7E uses two selected pulses in one wet episode. Baseline is the previous six-hour median.",
    "Positive decline means counts fell. Rain continued during follow-up, so decline is not a dry-down rate.",
    "Provisional DWD Goettingen 01691 report times in CET. Local throughfall unknown. Ratios are descriptive only.",
    "https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/precipitation/recent/stundenwerte_RR_01691_akt.zip"),
    file.path(dest,"README.txt"))
  print(ranks[pick,]);message("Saved to ",dest)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(dest))
  invisible(list(folder=dest,days=ranks,plots=plots,pulses=response))
}
# Station extract: UTC timestamp, precipitation in mm, precipitation flag, quality level.
station7cf <- read.csv(text="UTC,mm,indicator,QN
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
stage7cf_results <- stage7cf(station7cf)
