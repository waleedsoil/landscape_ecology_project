review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 11A-I | Open group4.Rproj, source this file. Base R only.
stage11 <- function(){
 project <- getwd()
 src <- "output/master/loggers_15min.csv"
 if(!file.exists(src)) src <- file.path(project,src)
 if(!file.exists(src)) stop("Open group4.Rproj with the local master logger table available.")
 out <- file.path(Sys.getenv("STAGE11_EXPORT",file.path(review_home,"Stage_11")),format(Sys.time(),"%Y%m%d_%H%M%S"))
 if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Check output permissions or retry in one second.")
 put <- function(x,n) write.csv(x,file.path(out,paste0(n,".csv")),row.names=FALSE,na="")
 bind <- function(x,f) do.call(rbind,lapply(x,f))
 P <- c("N-C","N-D","S-C","S-D")
 col4 <- c("#007366","#305BB2","#C35400","#902979")
 dates <- format(seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day"))
 event <- "2026-12-05"
 tz <- "Europe/Berlin"
 times <- seq(as.POSIXct("2026-11-26 18:00",tz=tz),by="hour",length.out=328)
 stamp <- function(t) format(t,"%Y-%m-%d %H:%M",tz=tz)
 date <- function(t) substr(t,1,10)
 hour <- function(t) as.integer(substr(t,12,13))
 day <- function(t) hour(t)%in%8:15
 vpd <- function(t,h) 0.6108*exp(17.27*t/(237.3+t))*(1-h/100)
 # A. Original DWD recent archives. Preserve the exact input versions for this run.
 cache <- Sys.getenv("STAGE11_DWD","")
 products <- c(N="cloudiness",RR="precipitation",TU="air_temperature",FF="wind",SD="sun")
 w <- data.frame(CET=stamp(times),UTC=format(times,"%Y%m%d%H",tz="UTC"))
 audit <- list()
 if(!nzchar(cache)){
  # Study window from DWD CDC station 01691. Reread the archived reports when available.
  w <- read.csv("docs/review/stage-11/11A_weather_CET.csv")
  stopifnot(identical(w$CET,stamp(times)),all(w$UTC==format(times,"%Y%m%d%H",tz="UTC")))
 } else for(k in names(products)){
  f <- paste0("stundenwerte_",k,"_01691_akt.zip")
  url <- paste0("https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/",products[k],"/recent/",f)
  path <- file.path(out,f)
  stopifnot(file.copy(file.path(cache,f),path))
  n <- grep("^produkt.*txt$",unzip(path,list=TRUE)$Name,value=TRUE)
  stopifnot(length(n)==1)
  a <- read.csv(unz(path,n),sep=";",strip.white=TRUE,na.strings=c("-999","-999.0","-999.00"),check.names=FALSE)
  names(a) <- trimws(names(a))
  stopifnot(all(a$STATIONS_ID==1691))
  b <- a[a$MESS_DATUM %in% w$UTC,]
  q <- grep("^QN_",names(a),value=TRUE)[1]
  audit[[k]] <- data.frame(product=k,file=n,source=url,md5=unname(tools::md5sum(path)),expected=328,found=nrow(b),duplicates=sum(duplicated(b$MESS_DATUM)),flags=paste(unique(b[[q]]),collapse=";"))
  put(do.call(rbind,audit),"11A_station_audit")
  if(k=="SD") next
  if(nrow(b)!=328 || anyDuplicated(b$MESS_DATUM)) stop("Station coverage changed. Check 11A_station_audit before proceeding.")
  b <- b[match(w$UTC,b$MESS_DATUM),]
  w[[paste0("QN_",k)]] <- b[[q]]
  if(k=="N"){w$cloud_oktas <- b$V_N; w$cloud_method <- b$V_N_I}
  if(k=="TU"){w$air_C <- b$TT_TU; w$RH_pct <- b$RF_TU}
  if(k=="RR"){w$precip_mm <- b$R1; w$precip_indicator <- b$RS_IND}
  if(k=="FF") w$wind_ms <- b$F
 }
 w$VPD_kPa <- vpd(w$air_C,w$RH_pct)
 put(w,"11A_weather_CET")
 stopifnot(!anyNA(w),all(w$cloud_oktas%in%0:8),all(w$RH_pct>=0 & w$RH_pct<=100),all(w$precip_mm>=0),all(w$wind_ms>=0),all(abs(w$air_C)<65))
 # B-C. Rules use station observations only. Require all eight daytime reports.
 classify <- function(x,lo=2,hi=6) ifelse(x<=lo,"Clear",ifelse(x>=hi,"Cloudy","Intermediate"))
 weather <- bind(dates,function(d){
  a <- w[date(w$CET)==d,]; j <- day(a$CET)
  stopifnot(nrow(a)==24,sum(j)==8)
  data.frame(date=d,cloud=mean(a$cloud_oktas[j]),clear_hours=sum(a$cloud_oktas[j]<=2),precip_by_report_mm=sum(a$precip_mm),station_C=mean(a$air_C),station_max_C=max(a$air_C),RH_pct=mean(a$RH_pct),VPD_kPa=mean(a$VPD_kPa),wind_ms=mean(a$wind_ms))
 })
 weather$class <- classify(weather$cloud)
 weather$strict <- classify(weather$cloud,1,7)
 weather$relaxed <- classify(weather$cloud,3,5)
 put(weather,"11C_weather_classes")
 # Full sensor grid. Stop rather than silently drop incomplete replicates.
 l <- read.csv(src,colClasses=c(serial="character"))
 l$t <- substr(l$datetime_CET,1,16)
 inst <- list("HOBO Pendant"="light_2m_lux","HOBO Pro v2"=c("air_temp_1m_C","rel_humidity_1m_pct"),"TOMST TMS-4"=c("air_temp_15cm_C","surface_temp_C","soil_temp_6cm_C","soil_moisture_raw_counts"))
 ticks <- stamp(seq(times[1],times[328],by="15 min"))
 sensors <- split(l,l$serial)
 qc <- bind(sensors,function(a){
  i <- a$instrument[1]
  data.frame(serial=a$serial[1],plot=a$plot[1],instrument=i,n=nrow(a),duplicates=sum(duplicated(a$t)),missing=sum(!ticks%in%a$t),invalid=sum(!is.finite(as.matrix(a[inst[[i]]]))),consistent=length(unique(a$plot))==1 && length(unique(a$instrument))==1)
 })
 put(qc,"11A_sensor_QC")
 stopifnot(nrow(qc)==28,all(qc$n==1309),all(qc$consistent),all(qc$duplicates+qc$missing+qc$invalid==0),all(qc$plot%in%P))
 mats <- function(v,i){
  a <- l[l$instrument==i,]
  m <- sapply(P,function(p){
   b <- a[a$plot==p,]
   z <- do.call(cbind,lapply(split(b,b$serial),function(g) g[[v]][match(ticks,g$t)]))
   stopifnot(ncol(z)==if(i=="HOBO Pendant") 1 else 3)
   list(z)
  },simplify=FALSE)
  lapply(m,function(x)x[[1]])
 }
 light <- mats(inst[[1]],names(inst)[1])
 air <- mats(inst[[2]][1],names(inst)[2])
 rh <- mats(inst[[2]][2],names(inst)[2])
 vs <- Map(function(t,h){stopifnot(identical(colnames(t),colnames(h)),all(h>=0 & h<=100)); vpd(t,h)},air,rh)
 soil <- lapply(inst[[3]],function(v)mats(v,names(inst)[3]))
 M <- list(lux=light,air_C=air,RH_pct=rh,VPD_kPa=vs,near_C=soil[[1]],surface_C=soil[[2]],soil_C=soil[[3]],raw=soil[[4]])
 traces <- bind(P,function(p) data.frame(CET=ticks,plot=p,sapply(M,function(m)rowMeans(m[[p]]))))
 # Exact hour observations, not forward averages. Preserve all 15-min readings separately.
 joined <- merge(traces,w,by="CET",suffixes=c("_forest","_station"))
 stopifnot(nrow(joined)==4*328)
 put(joined,"11A_exact_hours")
 put(traces,"11B_forest_15min")
 # D. Calculate extrema and ranges on individual sensors before aggregation.
 daily <- bind(dates,function(d)bind(P,function(p){
  ix <- which(date(ticks)==d); j <- ix[day(ticks[ix])]
  stopifnot(length(ix)==96,length(j)==32)
  z <- data.frame(date=d,plot=p,lux=mean(light[[p]][j,]),RH_day=mean(rh[[p]][j,]),RH_min=mean(apply(rh[[p]][ix,],2,min)),VPD_day=mean(vs[[p]][j,]),VPD_max=mean(apply(vs[[p]][ix,],2,max)),raw_change=mean(soil[[4]][[p]][max(ix),]-soil[[4]][[p]][min(ix),]))
  for(v in c("air_C","near_C","surface_C","soil_C")){
   a <- M[[v]][[p]][ix,]; hi <- apply(a,2,max); lo <- apply(a,2,min)
   z[[paste0(v,"_max")]] <- mean(hi)
   z[[paste0(v,"_range_K")]] <- mean(hi-lo)
  }
  z$attenuation_K <- z$surface_C_range_K-z$soil_C_range_K
  z$peak_offset_h <- mean((apply(M$soil_C[[p]][ix,],2,which.max)-apply(M$surface_C[[p]][ix,],2,which.max))/4)
  z
 }))
 metrics <- names(daily)[-(1:2)]
 daily$class <- weather$class[match(daily$date,dates)]
 put(daily,"11D_daily_plot_metrics")
 put(bind(unique(daily$class),function(k)bind(P,function(p){
  b <- daily[daily$class==k & daily$plot==p,metrics]
  data.frame(class=k,plot=p,n=nrow(b),metric=metrics,average=colMeans(b),SD=sapply(b,sd),median=sapply(b,median))
 })),"11D_class_summary")
 # E. Peak times on plot-mean traces; preserve ties.
 e <- traces[date(traces$CET)==event,]
 put(e,"11E_Dec05_15min")
 put(bind(P,function(p)bind(names(M)[1:7],function(v){
  a <- e[e$plot==p & day(e$CET),]
  val <- if(v=="RH_pct") min(a[[v]]) else max(a[[v]])
  data.frame(plot=p,metric=v,extreme=val,first_CET=min(a$CET[a[[v]]==val]),ties=sum(a[[v]]==val))
 })),"11E_day_extremes")
 # F. Report-time precipitation. No assumption that the first wet report equals onsite onset.
 wet <- which(w$CET>="2026-12-08 00:00" & w$CET<"2026-12-10 00:00" & w$precip_mm>0)
 if(!length(wet)) stop("No positive precipitation reports for the event")
 onset <- match(w$CET[wet[1]],ticks)
 pre <- (onset-12):(onset-1)
 win <- onset:max(which(date(ticks)=="2026-12-09"))
 put(bind(P,function(p)bind(colnames(M$raw[[p]]),function(id){
  y <- M$raw[[p]][,id]
  base <- median(y[pre]); delta <- y-base
  g <- which(date(ticks)%in%c("2026-12-07","2026-12-08","2026-12-09","2026-12-10"))
  data.frame(plot=p,serial=id,CET=ticks[g],raw=y[g],change=delta[g])
 })),"11F_sensor_traces")
 response <- bind(P,function(p)bind(colnames(M$raw[[p]]),function(id){
  y <- M$raw[[p]][,id]; base <- median(y[pre])
  pk <- win[which.max(y[win])]
  bind(c(1,2,3),function(mult){
   threshold <- max(1,mult*mad(y[pre]))
   above <- y[win]-base>=threshold
   hit <- which(head(above,-1)&tail(above,-1))[1]
   data.frame(plot=p,serial=id,reference_CET=ticks[onset],baseline=base,MAD_factor=mult,threshold_counts=threshold,first_two_CET=ticks[win[hit]],offset_h=(hit-1)/4,peak_CET=ticks[pk],peak_change=y[pk]-base,end_minus_peak=y[max(win)]-y[pk],peak_at_end=pk==max(win))
  })
 }))
 put(response,"11F_response_sensitivity")
 put(data.frame(report_CET=w$CET[wet],mm=w$precip_mm[wet],previous_24_reports_mm=sapply(wet,function(i)sum(w$precip_mm[(i-24):(i-1)]))),"11F_wet_reports")
 # G. Common station times. Local air sensor at 1 m.
 b <- joined[date(joined$CET)%in%dates,]
 b$window <- ifelse(day(b$CET),"Day","Remaining")
 for(v in c("air_C","RH_pct","VPD_kPa")) b[[paste0(v,"_offset")]] <- b[[paste0(v,"_forest")]]-b[[paste0(v,"_station")]]
 put(b,"11G_offsets")
 offsets <- aggregate(b[grep("_offset$",names(b))],list(date=date(b$CET),plot=b$plot,window=b$window),mean)
 put(offsets,"11G_daily_offsets")
 put(bind(dates,function(d)bind(P,function(p){
  y <- b[b$plot==p & date(b$CET)==d,]
  data.frame(date=d,plot=p,station_range_K=diff(range(y$air_C_station)),forest_range_K=diff(range(y$air_C_forest)),station_minus_forest_K=diff(range(y$air_C_station))-diff(range(y$air_C_forest)))
 })),"11G_hourly_range_comparison")
 # H-I. Matched dates, equal plot weights, sign conventions in headings.
 contrast <- bind(metrics,function(v){
  y <- matrix(daily[[v]],ncol=4,byrow=TRUE)
  n <- y[,2]-y[,1]; s <- y[,4]-y[,3]
  data.frame(date=dates,metric=v,cloud=weather$cloud,station_C=weather$station_C,precip=weather$precip_by_report_mm,South_North=(y[,3]+y[,4]-y[,1]-y[,2])/2,D_C=(n+s)/2,D_C_North=n,D_C_South=s,interaction=s-n)
 })
 put(contrast,"11H_daily_contrasts")
 cols <- names(contrast)[6:10]
 loo <- bind(metrics,function(v)bind(cols,function(k){
  y <- contrast[contrast$metric==v,k]
  data.frame(metric=v,contrast=k,omitted=c("None",dates),estimate=c(mean(y),(sum(y)-y)/12),positive_days=sum(y>0),negative_days=sum(y<0))
 }))
 names(loo)[5:6] <- c("positive_full13","negative_full13")
 put(loo,"11I_leave_one_day_out")
 rho <- function(x,y) if(length(unique(x))<2 || length(unique(y))<2) NA_real_ else cor(x,y,method="spearman")
 assoc <- bind(metrics,function(v)bind(cols,function(k)bind(c("cloud","station_C","precip"),function(a){
  z <- contrast[contrast$metric==v,]; x <- z[[a]]; y <- z[[k]]; keep <- z$date!=event
  data.frame(metric=v,contrast=k,weather=a,distinct=length(unique(x)),rho=rho(x,y),rho_no_Dec05=rho(x[keep],y[keep]),lag1_rank=rho(head(y,-1),tail(y,-1)))
 })))
 put(assoc,"11I_exploratory_rank_correlations")
 # Figures with fixed plot colours, local time, genuine observation times.
 fig <- function(name,n,fun){
  png(file.path(out,paste0(name,".png")),width=1900,height=310*n+230,res=145)
  on.exit(dev.off())
  par(mfrow=c(n,1),mar=c(2.2,5,1.3,1),oma=c(1,0,2,0),las=1,cex.axis=.82)
  fun()
  mtext(gsub("_"," ",name),outer=TRUE,side=3,font=2,cex=1.1)
 }
 panel <- function(x,y,label,at,labs,colors=col4,type="l"){
  y <- as.matrix(y)
  matplot(x,y,type=type,lty=1,lwd=2,col=colors,xaxt="n",xlab="",ylab="",bty="l",ylim=if(type=="h")range(c(0,y)) else range(y))
  axis(1,at,labs); title(main=label,adj=0,cex.main=.9,line=.15)
  if(ncol(y)==4) legend("topright",P,col=col4,lty=1,lwd=2,horiz=TRUE,cex=.68,bg="white",box.lty=0)
 }
 ix <- which(hour(w$CET)==0)
 labs <- substr(w$CET[ix],6,10)
 fig("11B_Station_weather_CET",6,function(){
  for(v in c("cloud_oktas","air_C","RH_pct","VPD_kPa","wind_ms","precip_mm"))
   panel(1:328,w[[v]],v,ix,labs,"#20637C",if(v=="precip_mm")"h" else "l")
 })
 fig("11C_D_Matched_days",5,function(){
  panel(1:13,weather$cloud,"Daytime cloud (oktas)",1:13,substr(dates,6,10),"#20637C","b")
  for(v in c("lux","air_C_max","surface_C_range_K","VPD_day"))
   panel(1:13,matrix(daily[[v]],ncol=4,byrow=TRUE),v,1:13,substr(dates,6,10),type="b")
 })
 fig("11E_05_December_CET",7,function(){
  panel(0:23,w$cloud_oktas[date(w$CET)==event],"Station cloud (oktas)",seq(0,22,2),seq(0,22,2),"#20637C","b")
  for(v in c("lux","air_C","surface_C","soil_C","RH_pct","VPD_kPa"))
   panel((0:95)/4,matrix(e[[v]],ncol=4),v,seq(0,22,2),seq(0,22,2))
 })
 fig("11F_Station_precipitation_and_sensor_changes",5,function(){
  g <- which(ticks>="2026-12-07 12:00")
  x <- (g-onset)/4; at <- which(hour(ticks[g])%%6==0 & substr(ticks[g],15,16)=="00")
  lab <- substr(ticks[g][at],9,13)
  h <- which(w$CET>=ticks[min(g)])
  panel((match(w$CET[h],ticks)-onset)/4,w$precip_mm[h],"mm at report time | day hour CET",x[at],lab,"#20637C","h")
  for(p in P){
   y <- M$raw[[p]]
   panel(x,sweep(y[g,],2,apply(y[pre,],2,median)),paste(p,"change in counts"),x[at],lab)
   abline(v=0,lty=2);legend("topleft",colnames(y),col=col4[1:3],lty=1,horiz=TRUE,cex=.7,bg="white",box.lty=0)
  }
 })
 fig("11G_Forest_minus_station",4,function(){
  for(k in c("Day","Remaining"))for(v in c("air_C_offset","VPD_kPa_offset")){
   z <- offsets[offsets$window==k,]
   panel(1:13,sapply(P,function(p)z[z$plot==p,v]),paste(k,v),1:13,substr(dates,6,10));abline(h=0,lty=3)
  }
 })
 fig("11H_I_Light_contrasts_lux",3,function(){
  z <- contrast[contrast$metric=="lux",]
  for(k in c("South_North","D_C","interaction")){
   panel(1:13,z[[k]],k,1:13,substr(dates,6,10),"#20637C","b")
   abline(h=0,lty=3);points(9,z[[k]][9],pch=19,col="#D95715",cex=1.4)
  }
 })
 writeLines(c("Stage 11 | DWD 01691. Provisional regional proxy. See audit for original URLs, flags and archive versions.",
 "Cloud classes at 08-15 CET: mean <=2 clear, >=6 cloudy, otherwise intermediate. All eight required.",
 capture.output(print(table(weather$class))),"No replicated clear-vs-cloudy test with these dates. Afternoon clearing does not imply a clear day.",
 "Sunshine archive audited separately. No global radiation or sunshine substituted. Lux is illuminance at 2 m.",
 "Station and forest paired by exact CET timestamp. Precipitation sums use report dates; no shift to presumed onset.",
 "Day = 08:00 to before 16:00. Remaining includes twilight. Weather data are regional, not local throughfall.",
 "F: three hours before first positive Dec 8-9 station report form the baseline. Two consecutive samples above baseline by max(1 count, factor x scaled MAD).",
 "Offsets from report are exploratory, not infiltration delays. End minus peak is net change during a wet interval, not a drying rate.",
 "Raw counts only. No volumetric conversion. Daily raw change is last minus first within each sensor, then averaged.",
 "Peak offset = first soil maximum minus first surface maximum, hours within date; unstable with ties or small ranges. Not a causal lag.",
 "D-C = deciduous minus coniferous. Interaction = southern D-C minus northern D-C. Orange point = Dec 5.",
 "Repeated dates and one stand per combination. Spearman coefficients are descriptive; ties, serial dependence and a single clearing limit inference.",
 "No soil photographs or inferred O thicknesses used.",capture.output(sessionInfo())),file.path(out,"READ_ME.txt"))
 message("Stage 11 saved to ",out)
 if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
 invisible(list(folder=out,weather=weather,daily=daily,contrasts=contrast,sensitivity=loo))
}
stage11_results <- stage11()
