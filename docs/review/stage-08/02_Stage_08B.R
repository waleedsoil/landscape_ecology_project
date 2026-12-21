review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 8B | HOBO Pro v2, 1 m | Open group4.Rproj and source this file.
# Base R. No packages, internet or previous analysis objects needed.
stage8b <- function() {
  src <- "output/master/loggers_15min.csv"
  if(!file.exists(src)) stop("Open group4.Rproj and run source() from the project root.")
  x <- read.csv(src,colClasses=c(serial="character"))
  x <- subset(x,instrument=="HOBO Pro v2")
  tz <- "Europe/Berlin"
  at <- function(x) as.POSIXct(x,format="%Y-%m-%d %H:%M",tz=tz)
  grid <- seq(at("2026-11-26 18:00"),at("2026-12-10 09:00"),by="15 min")
  st <- format(grid,"%Y-%m-%d %H:%M",tz=tz)
  P <- c("N-C","N-D","S-C","S-D")
  colors <- c("#006B60","#3366BB","#CC5500","#8A428E")
  meta <- unique(x[c("plot","replicate","serial")])
  meta <- meta[order(match(meta$plot,P),meta$replicate),]
  stopifnot(nrow(meta)==12,!anyNA(meta),!anyDuplicated(meta$serial),
    setequal(meta$plot,P),setequal(meta$replicate,1:3),all(table(meta$plot,meta$replicate)==1),
    nrow(x)==12*length(grid),all(x$datetime_CET %in% st),!anyDuplicated(x[c("serial","datetime_CET")]))
  x <- x[order(match(x$serial,meta$serial),match(x$datetime_CET,st)),]
  temp <- x$air_temp_1m_C
  rh <- x$rel_humidity_1m_pct
  if(!all(is.finite(temp)&is.finite(rh)&rh>=0&rh<=100)) stop("Review invalid temperature or RH. No readings clipped.")
  # FAO-56 chapter 3, saturation over liquid water even below zero.
  # https://www.fao.org/4/x0490e/x0490e07.htm
  es <- 0.6108*exp(17.27*temp/(237.3+temp))
  vpd <- es*(1-rh/100)
  stopifnot(all(is.finite(vpd)),all(vpd>=0),all(vpd<=es))
  readings <- data.frame(x[c("datetime_CET","plot","replicate","serial")],
    temp_C=temp,RH_pct=rh,es_kPa=es,ea_kPa=es*rh/100,VPD_kPa=vpd)
  days <- Filter(function(j) length(j)==96,split(seq_along(st),substr(st,1,10)))
  dates <- names(days)
  stopifnot(length(days)==13)
  labels <- format(as.Date(dates),"%d %b")
  idx <- lapply(P,function(p) which(meta$plot==p))
  mat <- function(v) matrix(v,ncol=12)
  values <- list(RH_pct=mat(rh),VPD_kPa=mat(vpd))
  units <- c("RH (%)","Air VPD (kPa)")
  bind <- function(z) do.call(rbind,z)
  qc <- data.frame(meta,n=length(grid),min_RH=apply(mat(rh),2,min),max_RH=apply(mat(rh),2,max),
    below_zero_C=colSums(mat(temp)<0),RH_at_least_99=colSums(mat(rh)>=99))
  root <- Sys.getenv("STAGE8B_EXPORT",unset=file.path(review_home,"Stage_08B_Atmosphere"))
  out <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Cannot create new output folder. Check location and permissions.")
  savecsv <- function(z,n) write.csv(z,file.path(out,paste0(n,".csv")),row.names=FALSE)
  savecsv(qc,"01_QC")
  savecsv(readings,"02_sensor_15min")
  figure <- function(n,panels,draw){
    png(file.path(out,paste0(n,".png")),width=3200,height=2100,res=215)
    on.exit(dev.off())
    par(mfrow=panels,mar=c(4.2,5.1,3.8,1),las=1,mgp=c(2.9,.8,0))
    draw()
  }
  # Periods use the same local calendar date. Night includes early and late hours.
  hr <- as.numeric(substr(st,12,13))+as.numeric(substr(st,15,16))/60
  day <- hr>=8 & hr<16
  windows <- list(Full=rep(TRUE,length(st)),Day=day,Night=!day)
  complete <- unlist(days,use.names=FALSE)
  Y <- list(temp_C=mat(temp),RH_pct=mat(rh),es_kPa=mat(es),ea_kPa=mat(es*rh/100),VPD_kPa=mat(vpd))
  U <- c("Temperature (C)","RH (%)","Saturation pressure (kPa)","Actual pressure (kPa)","VPD (kPa)")
  A <- lapply(Y,function(y) sapply(idx,function(k) rowMeans(y[,k])))
  stopifnot(max(abs(A$es_kPa-A$ea_kPa-A$VPD_kPa))<1e-10)
  avg <- function(j) as.data.frame(lapply(A,function(a) colMeans(a[j,,drop=FALSE])))
  daily <- bind(lapply(dates,function(d) bind(lapply(names(windows),function(w){
    j <- days[[d]]; j <- j[windows[[w]][j]]
    data.frame(date=d,period=w,plot=P,n_intervals=length(j),avg(j))
  }))))
  savecsv(daily,"03_daily_by_period")
  whole <- bind(lapply(names(windows),function(w) data.frame(period=w,plot=P,avg(complete[windows[[w]][complete]]))))
  savecsv(whole,"04_period_means")
  dt <- sapply(days,function(j) mean(A$temp_C[j,]))
  ev <- c(which.max(dt),which.min(dt),match("2026-12-05",dates))
  events <- dates[ev]
  evlab <- c("Warmest","Coldest","5 Dec event")
  select <- data.frame(date=dates,mean_C=dt,event="")
  select$event[ev] <- evlab
  savecsv(select,"05_event_selection")
  profiles <- bind(lapply(events,function(d) bind(lapply(1:4,function(k){
    j <- days[[d]]
    data.frame(CET=st[j],plot=P[k],as.data.frame(lapply(A,function(a) a[j,k])))
  }))))
  savecsv(profiles,"06_event_profiles")
  savecsv(subset(profiles,CET=="2026-12-05 14:15"),"07_Dec05_1415")
  # Linear contrasts, columns N-C, N-D, S-C, S-D.
  W <- rbind("S-C minus N-C"=c(-1,0,1,0),"S-D minus N-D"=c(0,-1,0,1),
    "N-C minus N-D"=c(1,-1,0,0),"S-C minus S-D"=c(0,0,1,-1),
    "South minus North"=c(-1,-1,1,1)/2,"Conifer minus deciduous"=c(1,-1,1,-1)/2,
    "Interaction (D - C)"=c(1,-1,-1,1))
  combos <- expand.grid(rep(list(1:3),4))
  names(combos) <- P
  effects <- daily_fx <- scenarios <- list()
  for(w in names(windows)){
    j <- complete[windows[[w]][complete]]
    z <- daily[daily$period==w,]
    for(v in names(Y)){
      y <- matrix(z[[v]],ncol=4,byrow=TRUE)
      dif <- y%*%t(W)
      # Leave out one sensor per plot. All 81 possible sets, each retaining 8 sensors.
      mu <- colMeans(Y[[v]][j,,drop=FALSE])
      alt <- sapply(1:4,function(k){
        u <- mu[idx[[k]]]
        (sum(u)-u[combos[[k]]])/2
      })%*%t(W)
      key <- paste(w,v)
      daily_fx[[key]] <- data.frame(period=w,variable=v,date=rep(dates,7),
        contrast=rep(rownames(W),each=13),value=c(dif))
      scenarios[[key]] <- data.frame(period=w,variable=v,combos,alt,check.names=FALSE)
      drops <- sapply(1:12,function(k) colMeans(dif[-c(k,k+1),,drop=FALSE]))
      effects[[key]] <- data.frame(period=w,variable=v,contrast=rownames(W),estimate=colMeans(dif),
        median=apply(dif,2,median),day_SD=apply(dif,2,sd),positive_days=colSums(dif>0),
        negative_days=colSums(dif<0),omit_sensor_min=apply(alt,2,min),omit_sensor_max=apply(alt,2,max),
        direction_retained=colSums(sweep(sign(alt),2,sign(colMeans(dif)),"==")),
        omit_2days_min=apply(drops,1,min),omit_2days_max=apply(drops,1,max))
    }
  }
  E <- bind(effects)
  savecsv(E,"08_contrasts_and_sensitivity")
  savecsv(bind(daily_fx),"09_daily_contrasts")
  savecsv(bind(scenarios),"10_omitted_replicates")
  # VPD difference = saturation pressure difference minus actual vapour pressure difference.
  parts <- subset(E,variable=="VPD_kPa",select=c(period,contrast,estimate))
  names(parts)[3] <- "VPD_difference"
  parts$saturation_term <- E$estimate[E$variable=="es_kPa"]
  parts$actual_term <- -E$estimate[E$variable=="ea_kPa"]
  stopifnot(max(abs(parts$VPD_difference-parts$saturation_term-parts$actual_term))<1e-10)
  savecsv(parts,"11_VPD_components")
  lines4 <- function(xx,y,ticks,lab,title,unit,xlab,lim=range(y)){
    matplot(xx,y,type="n",xaxt="n",xlab=xlab,ylab=unit,main="",ylim=lim); title(main=title,line=2.15)
    axis(1,ticks,lab,cex.axis=.82)
    matlines(xx,y,lwd=2,col=colors,lty=1)
    legend("top",inset=c(0,-.085),xpd=NA,bty="n",legend=P,horiz=TRUE,col=colors,lwd=2,cex=.8)
  }
  figure("A_vapour_pressures",c(2,1),function(){
    t <- which(hr==0)
    for(i in 3:4) lines4(seq_along(st),A[[i]],t,format(grid[t],"%d %b",tz=tz),U[i],"kPa","Date (CET)",range(A[[3]],A[[4]]))
  })
  figure("B_day_night",c(2,2),function(){
    for(i in c(2,5)){
      v <- daily[[names(Y)[i]]]
      for(w in c("Day","Night")) lines4(1:13,matrix(v[daily$period==w],ncol=4,byrow=TRUE),1:13,
        labels,if(w=="Day") "Day | 08:00 to before 16:00" else "Night | Remaining hours",U[i],"Local date (CET)",range(v))
    }
  })
  profile <- function(i,k,lim){
    j <- days[[events[k]]]
    lines4(hr[j],A[[i]][j,],seq(0,22,2),seq(0,22,2),if(k==3) "5 Dec | Dashed line at 14:15" else paste(evlab[k],"|",labels[ev[k]]),U[i],"Hour (CET)",lim)
  }
  figure("C_warm_cold",c(2,2),function(){
    for(i in c(2,5)) for(k in 1:2) profile(i,k,range(A[[i]][unlist(days[events[1:2]]),]))
  })
  figure("D_Dec05",c(2,2),function(){
    j <- days[[events[3]]]
    for(i in c(1,2,4,5)){
      profile(i,3,range(A[[i]][j,]))
      abline(v=14.25,lty=2,col="grey40")
    }
  })
  figure("E_VPD_balance",c(2,1),function(){
    for(w in c("Day","Night")){
      d <- parts[parts$period==w,]
      y <- t(as.matrix(d[,c("saturation_term","actual_term","VPD_difference")]))
      par(mar=c(5,5,4,1))
      barplot(y,beside=TRUE,col=colors[c(3,2,1)],names.arg=c("Aspect C","Aspect D","Forest N","Forest S","Aspect","Forest","Interaction"),
        main="",
        ylab="kPa",cex.names=.78,ylim=range(c(0,y))*1.12)
      title(main=paste(w,"| VPD contrast = saturation term + negative actual term"),line=2.2); abline(h=0)
      legend("top",legend=c("Saturation term","Negative actual term","Net VPD"),fill=colors[c(3,2,1)],
        horiz=TRUE,bty="n",inset=c(0,-.08),xpd=NA,cex=.8)
      mtext("Aspect = South - North | Forest = Conifer - Deciduous | Interaction = Aspect D - Aspect C",1,line=2.3,cex=.78)
    }
  })
  figure("F_contrast_ranges",c(2,2),function(){
    par(mar=c(4.5,11,3.8,1))
    for(v in c("RH_pct","VPD_kPa")){
      allv <- E[E$variable==v & E$period!="Full",]
      lim <- range(0,allv$omit_sensor_min,allv$omit_sensor_max,allv$omit_2days_min,allv$omit_2days_max)
      for(w in c("Day","Night")){
        d <- allv[allv$period==w,];y <- 7:1
        plot(d$estimate,y,type="n",xlim=lim,ylim=c(.5,7.5),yaxt="n",ylab="",
          xlab=if(v=="RH_pct") "RH difference (percentage points)" else "VPD difference (kPa)",
          main=""); title(main=paste(w,"| Contrasts and sensitivity ranges"),line=2.15)
        axis(2,y,d$contrast,cex.axis=.74,tick=FALSE)
        abline(v=0,lty=2,col="grey50")
        segments(d$omit_sensor_min,y+.1,d$omit_sensor_max,y+.1,col=colors[2],lwd=3)
        segments(d$omit_2days_min,y-.1,d$omit_2days_max,y-.1,col=colors[3],lwd=3)
        points(d$estimate,y,pch=16)
        legend("top",legend=c("Full estimate","Sensor exclusions","Day exclusions"),
          col=c("black",colors[2:3]),pch=c(16,NA,NA),lty=c(0,1,1),inset=c(0,-.08),xpd=NA,bty="n",horiz=TRUE,cex=.69)
      }
    }
  })
  writeLines(c("HOBO Pro v2, 1 m. Project local time CET. 13 complete days for summaries.",
    "Day = [08:00,16:00), using the project light window. Night = other hours of that date, not astronomical darkness.",
    "Temperature and RH paired before averaging. Saturation over liquid water even below zero.",
    "https://www.fao.org/4/x0490e/x0490e07.htm",
    "RH differences in percentage points, pressure differences in kPa, temperature differences in degrees C.",
    "VPD balance is an arithmetic decomposition, not causal attribution. Near saturation use caution.",
    "Warm and cold selected by network daily mean at 1 m. 5 Dec is a prespecified example. Dashed line at 14:15.",
    "Contrast signs: South minus North, conifer minus deciduous. Interaction = south-north in D minus south-north in C.",
    "Sensitivity ranges omit one sensor per plot (81 sets) or two consecutive days (12 sets). Not confidence intervals.",
    "Table 10 plot columns identify omitted replicates. Four plots, no independent replication per combination.",
    "Final reminder: clarify TOMST calibration before reporting VWC. Soil moisture remains in raw counts."),file.path(out,"README.txt"))
  print(select[ev,]);print(subset(E,contrast=="South minus North" & variable %in% c("RH_pct","VPD_kPa"),
    select=c(period,variable,estimate,direction_retained)))
  message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,means=whole,contrasts=E,components=parts))
}
stage8b_results <- stage8b()
