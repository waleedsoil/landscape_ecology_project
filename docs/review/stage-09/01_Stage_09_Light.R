review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 9A-H | Open group4.Rproj, then source this file. Base R only.
stage9 <- function() {
  src <- "output/master/loggers_15min.csv"
  if(!file.exists(src)) stop("Open group4.Rproj first and source from the project root.")
  x <- subset(read.csv(src,colClasses=c(serial="character")),instrument=="HOBO Pendant")
  P <- c("N-C","N-D","S-C","S-D")
  pal <- c("#006B60","#3366BB","#CC5500","#8A428E")
  tz <- "Europe/Berlin"
  at <- function(x) as.POSIXct(x,format="%Y-%m-%d %H:%M",tz=tz)
  grid <- seq(at("2026-11-26 18:00"),at("2026-12-10 09:00"),by="15 min")
  st <- format(grid,"%Y-%m-%d %H:%M",tz=tz)
  times <- substr(st,12,16)
  hr <- as.numeric(substr(times,1,2))+as.numeric(substr(times,4,5))/60
  day <- hr>=8 & hr<16
  meta <- unique(x[c("plot","serial")])
  stopifnot(nrow(meta)==4,!anyNA(meta),!anyDuplicated(meta$serial),setequal(meta$plot,P),
    nrow(x)==4*length(grid),all(x$datetime_CET %in% st),!anyDuplicated(x[c("plot","datetime_CET")]),
    all(is.finite(x$light_2m_lux)),all(x$light_2m_lux>=0))
  meta <- meta[match(P,meta$plot),]
  L <- sapply(P,function(p){
    a <- x[x$plot==p,]
    a$light_2m_lux[match(st,a$datetime_CET)]
  })
  stopifnot(!anyNA(L))
  days <- Filter(function(j) length(j)==96,split(seq_along(st),substr(st,1,10)))
  dates <- names(days); n <- length(days)
  stopifnot(n==13,all(sapply(days,function(j) sum(day[j]))==32))
  lab <- format(as.Date(dates),"%d %b")
  bind <- function(z) do.call(rbind,z)
  root <- Sys.getenv("STAGE9_EXPORT",unset=file.path(review_home,"Stage_09_Light"))
  out <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Cannot create new folder. Check permissions.")
  savecsv <- function(z,nm) write.csv(z,file.path(out,paste0(nm,".csv")),row.names=FALSE)
  fig <- function(nm,panels,draw){
    png(file.path(out,paste0(nm,".png")),width=3400,height=2250,res=215)
    on.exit(dev.off())
    par(mfrow=panels,mar=c(4.1,5.7,4.2,1.1),mgp=c(3.9,.85,0),las=1)
    draw()
  }
  chart <- function(xx,y,ticks,labels,titletext,unit,xname,limit=range(0,y),dots=FALSE){
    matplot(xx,y,type="n",xaxt="n",xlab="",ylab=unit,ylim=limit)
    title(main=titletext,line=2.2)
    legend("top",legend=P,col=pal,lwd=2,horiz=TRUE,bty="n",xpd=NA,inset=c(0,-.085),cex=.85)
    axis(1,ticks,labels,cex.axis=.82)
    mtext(xname,1,line=2.4,cex=.8)
    matlines(xx,y,type=if(dots)"o" else "l",pch=16,cex=.65,lwd=2,col=pal,lty=1)
  }
  # 9A. Continuous series includes the two partial days.
  savecsv(data.frame(CET=st,L,check.names=FALSE),"9A_lux_15min")
  ticks <- which(hr==0)
  fig("9A_full_record",c(2,2),function(){
    for(k in 1:4){
      plot(seq_along(st),L[,k],type="l",lwd=1.6,col=pal[k],xaxt="n",ylab="Illuminance (lux)",xlab="",
        main=paste(P[k]," | Pendant",meta$serial[k]),ylim=c(0,max(L)))
      axis(1,ticks,format(grid[ticks],"%d %b",tz=tz),cex.axis=.75)
      mtext("Date (CET), 2026",1,line=2.4)
    }
  })
  # 9B and D. One record per plot and complete day. Rectangle-rule lux-hours.
  daily <- bind(lapply(dates,function(d) bind(lapply(1:4,function(k){
    j <- days[[d]]; y <- L[j,k]; a <- y[day[j]]
    peaks <- which(y==max(y))
    data.frame(date=d,plot=P[k],serial=meta$serial[k],mean_24h=mean(y),median_24h=median(y),sd_24h=sd(y),
      min_lux=min(y),peak_lux=max(y),peak_first_CET=times[j[peaks[1]]],peak_ties=length(peaks),
      peak_times_CET=paste(times[j[peaks]],collapse=" | "),day_mean=mean(a),day_median=median(a),
      day_SD=sd(a),day_peak=max(a),day_peak_first_CET=times[j[day[j]][which.max(a)]],
      lux_h_24h=sum(y)*.25,lux_h_day=sum(a)*.25,peak_share_pct=if(sum(y)>0)100*max(y)/sum(y) else NA,
      day_mean_drop_one_max=mean(a[-which.max(a)]))
  }))))
  savecsv(daily,"9B_daily")
  M <- function(v) matrix(daily[[v]],ncol=4,byrow=TRUE,dimnames=list(dates,P))
  dchart <- function(v,title,unit="Lux") chart(1:n,M(v),1:n,lab,title,unit,"Complete date (CET)",dots=TRUE)
  fig("9B_daily_statistics",c(2,2),function(){
    dchart("day_mean","Daytime mean | 08:00 to before 16:00")
    dchart("day_median","Daytime median")
    dchart("peak_lux","Highest 15-minute observation per date")
    dchart("day_SD","Daytime standard deviation across time")
  })
  # 9C. Profiles across dates, not across replicate sensors.
  hours <- (0:95)/4
  profiles <- bind(lapply(1:4,function(k){
    y <- sapply(days,function(j) L[j,k])
    data.frame(plot=P[k],time_CET=times[days[[1]]],mean_lux=rowMeans(y),median_lux=apply(y,1,median),
      between_day_SD=apply(y,1,sd),n_days=n)
  }))
  savecsv(profiles,"9C_diurnal")
  visible <- hours>=6 & hours<=18
  clockplot <- function(y,title,limit=range(0,y)) chart(hours[visible],y[visible,],6:18,6:18,title,"Lux","Hour (CET)",limit)
  fig("9C_diurnal",c(2,1),function(){
    clockplot(matrix(profiles$mean_lux,96),"Mean by clock time | 13 days")
    clockplot(matrix(profiles$median_lux,96),"Median by clock time | 13 days")
  })
  totals <- data.frame(plot=P,mean_day_lux=colMeans(M("day_mean")),median_of_day_means=apply(M("day_mean"),2,median),
    total_lux_h=colSums(M("lux_h_24h")),daytime_lux_h=colSums(M("lux_h_day")),
    mean_daily_lux_h=colMeans(M("lux_h_24h")))
  savecsv(totals,"9D_totals")
  fig("9D_integrated",c(2,1),function(){
    dchart("lux_h_24h","Daily integrated illuminance | All 96 observations","Lux-hours")
    chart(1:n,apply(M("lux_h_24h"),2,cumsum),1:n,lab,"Cumulative illuminance | Complete dates only","Lux-hours","Date (CET)",dots=TRUE)
  })
  # 9E. Select dates from equal-weight plot means, no weather classification.
  score <- rowMeans(M("day_mean"))
  pick <- c(which.max(score),which.min(score))
  ranks <- data.frame(date=dates,network_day_mean_lux=score,rank_high_first=rank(-score,ties.method="min"),selected="")
  ranks$selected[pick] <- c("High","Low")
  savecsv(ranks,"9E_selection")
  fig("9E_high_low",c(2,1),function(){
    for(k in pick) clockplot(L[days[[k]],],paste(ranks$selected[k],"light |",lab[k],"| Separate vertical scales"))
  })
  # 9F. Selected event dates use identical scales.
  events <- c("2026-11-29","2026-12-02","2026-12-03","2026-12-05")
  savecsv(subset(daily,date %in% events),"9F_events")
  fig("9F_events",c(2,2),function(){
    for(d in events) clockplot(L[days[[d]],],paste("Light at 2 m |",d),range(0,L[unlist(days[events]),]))
  })
  # 9G-H. Equal weights within forest or aspect. No independent plot replication.
  W <- rbind("S-C minus N-C"=c(-1,0,1,0),"S-D minus N-D"=c(0,-1,0,1),
    "N-C minus N-D"=c(1,-1,0,0),"S-C minus S-D"=c(0,0,1,-1),
    "South minus North"=c(-1,-1,1,1)/2,"Conifer minus deciduous"=c(1,-1,1,-1)/2,
    "Interaction (D - C)"=c(1,-1,-1,1))
  vars <- c("day_mean","day_median","day_peak","peak_lux","lux_h_day","lux_h_24h","day_mean_drop_one_max")
  contrasts <- leave <- effects <- list()
  for(v in vars){
    z <- M(v)%*%t(W)
    omit <- t(sapply(1:n,function(i) colMeans(z[-i,])))
    contrasts[[v]] <- data.frame(metric=v,date=rep(dates,7),contrast=rep(rownames(W),each=n),value=c(z))
    leave[[v]] <- data.frame(metric=v,excluded_date=rep(dates,7),contrast=rep(rownames(W),each=n),mean_remaining=c(omit))
    effects[[v]] <- data.frame(metric=v,contrast=rownames(W),estimate=colMeans(z),median=apply(z,2,median),
      day_SD=apply(z,2,sd),positive=colSums(z>1e-8),negative=colSums(z< -1e-8),ties=colSums(abs(z)<=1e-8),
      without_Dec05=omit[match("2026-12-05",dates),],omit_min=apply(omit,2,min),omit_max=apply(omit,2,max),
      most_influential=dates[apply(abs(sweep(omit,2,colMeans(z))),2,which.max)])
  }
  savecsv(bind(contrasts),"9G_daily_contrasts")
  savecsv(bind(effects),"9G_effects")
  savecsv(bind(leave),"9H_leave_one_date_out")
  fig("9G_daytime_contrasts",c(2,1),function(){
    z <- M("day_mean")%*%t(W)
    for(k in list(c(1,2,5),c(3,4,6))){
      matplot(1:n,z[,k],type="n",ylim=range(0,z[,k]),xaxt="n",ylab="Difference (lux)",xlab="")
      title(main="Daily daytime contrasts | 08:00 to before 16:00",line=2.2)
      axis(1,1:n,lab);abline(h=0,lty=2,col="grey50")
      matlines(1:n,z[,k],type="o",lty=1,pch=16:18,lwd=2,col=c(pal[1:2],"#BB4800"))
      legend("top",rownames(W)[k],lwd=2,col=c(pal[1:2],"#BB4800"),bty="n",horiz=TRUE,inset=c(0,-.085),xpd=NA)
    }
  })
  # Screen repeated maxima and high plateaus without assuming an instrument limit.
  qc <- bind(lapply(1:4,function(k){
    y <- L[,k]; r <- rle(y)
    data.frame(plot=P[k],serial=meta$serial[k],n=length(y),zeros=sum(y==0),maximum=max(y),
      max_count=sum(y==max(y)),first_max_CET=st[which.max(y)],longest_run_at_max=max(r$lengths[r$values==max(y)]),
      repeated_flat_runs_above_90pct_max=sum(r$lengths>=2 & r$values>=.90*max(y)),
      max_20_to_04=max(y[hr>=20|hr<4]))
  }))
  savecsv(qc,"9H_QC")
  high <- bind(lapply(1:4,function(k){
    y <- L[,k]; ix <- which(y>=.9*max(y))
    data.frame(plot=P[k],CET=st[ix],previous=c(NA,head(y,-1))[ix],lux=y[ix],next_lux=c(tail(y,-1),NA)[ix])
  }))
  savecsv(high,"9H_peak_neighbours")
  fig("9H_sensitivity",c(2,1),function(){
    dchart("peak_share_pct","Contribution of one maximum reading to each 24-hour total","Percent")
    a <- effects$day_mean
    par(mar=c(4,13,4,1))
    yy <- 7:1
    plot(a$estimate,yy,xlim=range(0,a$omit_min,a$omit_max,a$median,effects$day_mean_drop_one_max$estimate),
      yaxt="n",ylab="",xlab="Daytime contrast (lux)",type="n")
    title(main="Sensitivity to dates and individual peaks",line=2.2)
    axis(2,yy,a$contrast,tick=FALSE,cex.axis=.8)
    abline(v=0,lty=2,col="grey50")
    segments(a$omit_min,yy,a$omit_max,yy,lwd=4,col="#82ABC9")
    points(a$estimate,yy,pch=16);points(a$median,yy,pch=17,col=pal[1])
    points(effects$day_mean_drop_one_max$estimate,yy,pch=4,col=pal[3],lwd=2)
    legend("top",c("Omit one date","Mean","Median","Drop one peak per plot-day"),
      col=c("#82ABC9","black",pal[1],pal[3]),lty=c(1,0,0,0),pch=c(NA,16,17,4),horiz=TRUE,bty="n",xpd=NA,inset=c(0,-.09),cex=.8)
  })
  writeLines(c("Stage 9 | HOBO Pendant illuminance at 2 m. One sensor per plot. Times CET.",
    "Full record and QC include partial dates. Daily results use 27 Nov to 9 Dec 2026, 96 readings per date.",
    "Day = 08:00 through 15:45 (32 readings). Diurnal and event figures zoom to 06:00-18:00.",
    "Lux-hours = sum of 15-minute readings x 0.25 h. Daytime integral equals 8 times daytime mean.",
    "Lux measures illuminance, not solar energy or PAR. Sensor position and shade can affect observations.",
    "High/low dates use four-plot daytime means. These do not identify clear or cloudy weather.",
    "C = coniferous, D = deciduous. Interaction = (S-D minus N-D) minus (S-C minus N-C).",
    "Effects are means and medians of daily signed differences. SD describes variation across dates.",
    "Exclusion ranges are sensitivity checks, not confidence intervals. All valid peaks retained in main results.",
    "Drop-one-maximum comparison removes one highest daytime record per plot-day separately, leaving 31 per plot.",
    "QC uses relative 90% screen only. Verify instrument ceiling, orientation, obstruction and field notes before final reporting.",
    "Repeated values cannot establish clipping. One sensor per plot cannot establish spatial variability.",
    "Reminder for final review: clarify TOMST calibration before reporting VWC."),file.path(out,"README.txt"))
  print(ranks[pick,]);print(effects$day_mean[,c("contrast","estimate","median","positive","without_Dec05")])
  message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,daily=daily,effects=bind(effects),qc=qc))
}
stage9_results <- stage9()
