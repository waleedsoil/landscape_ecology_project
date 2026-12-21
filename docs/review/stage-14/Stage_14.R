run_14 <- function(){
 home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
 input <- c("12A_plot_days","12I_static_summary","12I_canopy_sources","12H_event_median_contrasts","11B_forest_15min","11A_weather_CET","11F_sensor_traces")
 paths <- file.path("docs","review",paste0("stage-",substr(input,1,2)),paste0(input,".csv"))
 stopifnot(all(file.exists(paths)))
 names(paths) <- input
 getcsv <- function(n) read.csv(paths[[n]],stringsAsFactors=FALSE)
 D <- getcsv(input[1]); S <- getcsv(input[2]); can <- getcsv(input[3]); E <- getcsv(input[4])
 Tm <- getcsv(input[5]); W <- getcsv(input[6]); wet <- getcsv(input[7])
 P <- c("N-C","N-D","S-C","S-D")
 dates <- format(seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day"))
 D <- D[order(D$date,match(D$plot,P)),]
 stopifnot(identical(D$date,rep(dates,each=4)),identical(D$plot,rep(P,13)),nrow(W)==328,!anyDuplicated(W$CET),
   nrow(Tm)==4*1309,!anyDuplicated(Tm[c("plot","CET")]),sum(S$n[S$metric=="o_horizon_cm"])==8)
 out <- file.path(home,"Stage_14",format(Sys.time(),"%Y%m%d_%H%M%S"))
 if(!dir.create(out,recursive=TRUE,showWarnings=FALSE))stop("Choose a writable output folder or retry in one second.")
 put <- function(x,n)write.csv(x,file.path(out,paste0(n,".csv")),row.names=FALSE,na="")
 put(data.frame(input=basename(paths),md5=unname(tools::md5sum(paths))),"inputs_used")
 rows <- function(x,f)do.call(rbind,lapply(x,f))
 avg <- function(x)if(any(is.finite(x)))mean(x[is.finite(x)]) else NA_real_
 rho <- function(x,y){
  ok <- is.finite(x+y)
  if(sum(ok)<4||length(unique(x[ok]))<2||length(unique(y[ok]))<2)return(NA_real_)
  cor(x[ok],y[ok],method="spearman")
 }
 lag1 <- function(x)rho(head(x,-1),tail(x,-1))
 clean <- function(x){x[is.finite(x)&abs(x)<1e-9] <- 0;x}
 units <- function(v)ifelse(grepl("pct",v),"pp",ifelse(v=="light_lux_h","lux h",sub(".*_","",v)))
 metrics <- names(D)[3:(match("cloud",names(D))-1)]
 stopifnot(length(metrics)==43)
 static <- read.csv("docs/review/stage-13/13C_static.csv")
 # 14A. Exact clock joins only. No assigned station data between reports.
 Tm$date <- substr(Tm$CET,1,10);Tm$clock <- substr(Tm$CET,12,16)
 Tm <- Tm[Tm$date%in%dates,];Tm <- Tm[order(Tm$plot,Tm$CET),]
 Tm$day <- as.integer(substr(Tm$clock,1,2))%in%8:15
 stopifnot(all(table(Tm$plot,Tm$date)==96),nrow(Tm)==4992)
 for(p in P){
  g <- Tm[Tm$plot==p,]
  stopifnot(all(diff(as.numeric(as.POSIXct(g$CET,tz="Europe/Berlin")))==900),
    max(abs(tapply(g$lux[g$day],g$date[g$day],mean)-D$light_lux[D$plot==p]))<1e-6)
 }
 Tm$raw_change_1h <- unlist(lapply(split(Tm$raw,factor(Tm$plot,levels=P)),function(x)c(rep(NA_real_,4),diff(x,lag=4))),use.names=FALSE)
 W <- W[c("CET","cloud_oktas","air_C","RH_pct","VPD_kPa","precip_mm","wind_ms")]
 names(W)[-1] <- paste0("station_",names(W)[-1])
 exact <- merge(Tm,W,by="CET")
 stopifnot(nrow(exact)==1248)
 put(exact,"14A_station_exact_hour")
 put(Tm,"14A_forest_15min")
 # 14B. Daily rank relationships within stands. Partial-day event windows are excluded by construction.
 xy <- list(c("light_lux","air1m_max_C"),c("light_lux","surface_max_C"),c("light_lux","surface_range_K"),
 c("light_lux","RH_day_pct"),c("light_lux","VPD_day_kPa"),c("air1m_range_K","soil6cm_range_K"),
 c("surface_range_K","soil6cm_range_K"),c("precip_by_report_mm","moisture_change_counts"),
 c("VPD_day_kPa","moisture_change_counts"),c("cloud","light_lux"),c("station_C","air1m_mean_C"),
 c("station_C","soil6cm_mean_C"),c("wind_ms","air1m_range_K"),c("RH_day_pct","VPD_day_kPa"))
 dr <- rows(P,function(p)rows(xy,function(pair){
  g <- D[D$plot==p,];x <- g[[pair[1]]];y <- g[[pair[2]]]
  calc <- function(j)rho(x[j],y[j])
  j <- dates!="2026-12-05"; dry <- dates<"2026-12-08"
  loo <- sapply(seq_along(x),function(i)calc(-i))
  data.frame(plot=p,x=pair[1],y=pair[2],n=sum(is.finite(x+y)),distinct_x=length(unique(x)),rho=rho(x,y),
   no_05=calc(j),no_08_09=calc(dry),no_events=calc(j&dry),rho_day_to_day_changes=rho(diff(x),diff(y)),
   lag1_x=lag1(x),lag1_y=lag1(y),loo_min=if(any(is.finite(loo)))min(loo,na.rm=TRUE) else NA_real_,
   loo_max=if(any(is.finite(loo)))max(loo,na.rm=TRUE) else NA_real_)
 }))
 put(dr,"14B_daily_spearman")
 # 14C. Exploratory lag profiles. Within SAME day and stand. No overnight shifts.
 # Remove date and time-of-day means on a complete time grid for each subset.
 pairs <- list(c("lux","air_C"),c("lux","near_C"),c("lux","surface_C"),c("lux","RH_pct"),
 c("lux","VPD_kPa"),c("surface_C","soil_C"),c("air_C","soil_C"),c("air_C","RH_pct"),
 c("air_C","VPD_kPa"),c("VPD_kPa","raw_change_1h"))
 subsets <- list(all=dates,no_05=dates[dates!="2026-12-05"],no_08_09=dates[1:11],no_events=dates[c(1:8,10:11)])
 profile <- function(g,pair,sel){
   islight <- pair[1]=="lux"
   z <- g[g$date%in%sel & (!islight|g$day),]
   len <- if(islight)32 else 96
   x <- matrix(z[[pair[1]]],nrow=len); y <- matrix(z[[pair[2]]],nrow=len)
   resid2 <- function(m){
     a <- sweep(m,1,rowMeans(m,na.rm=TRUE));sweep(a,2,colMeans(a,na.rm=TRUE))
   }
   xx <- resid2(x); yy <- resid2(y)
   shifts <- if(pair[2]=="soil_C")seq(-24,24,4) else seq(-12,12,2)
   rows(shifts,function(s){
    i <- which(1:len+s>0 & 1:len+s<=len);j <- i+s
    a <- c(x[i,]); b <- c(y[j,]); ar <- c(xx[i,]);br <- c(yy[j,])
    perday <- sapply(seq_len(ncol(x)),function(d)rho(xx[i,d],yy[j,d]))
    data.frame(x=pair[1],y=pair[2],lag_minutes=s*15,n_pairs=sum(is.finite(a+b)),days=ncol(x),
     raw_rho=rho(a,b),adjusted_rho=rho(ar,br),median_daily_rho=median(perday,na.rm=TRUE),
     positive_days=sum(perday>0,na.rm=TRUE),negative_days=sum(perday<0,na.rm=TRUE),
     rank_persistence_x=rho(c(xx[-len,]),c(xx[-1,])),rank_persistence_y=rho(c(yy[-len,]),c(yy[-1,])))
   })
 }
 lp <- rows(P,function(p){
  g <- Tm[Tm$plot==p,]
  rows(names(subsets),function(k)rows(pairs,function(z)data.frame(plot=p,subset=k,profile(g,z,subsets[[k]]))))
 })
 put(lp,"14C_lag_profiles")
 put(lp[lp$lag_minutes==0,],"14C_simultaneous")
 # 14D. Local event timing. No subtraction of clock times across different days.
 dec <- Tm[Tm$date=="2026-12-05"&Tm$day,]
 put(rows(P,function(p)rows(c("lux","air_C","surface_C","soil_C","RH_pct","VPD_kPa"),function(v){
   g <- dec[dec$plot==p,]; y <- g[[v]]; val <- if(v=="RH_pct")min(y) else max(y)
   i <- which(y==val)[1]
   data.frame(plot=p,metric=v,extreme=val,first_CET=g$clock[i],ties=sum(y==val),
    edge=i%in%c(1,nrow(g)),minutes_from_light_peak=15*(i-which.max(g$lux)))
 })),"14D_Dec05_timing")
 before <- wet[wet$CET=="2026-12-09 16:00",]; after <- wet[wet$CET=="2026-12-09 17:00",]
 pulse <- merge(before,after,by=c("plot","serial"),suffixes=c("_16","_17"))
 stopifnot(nrow(pulse)==12,!anyDuplicated(pulse$serial))
 pulse$rise_counts <- pulse$raw_17-pulse$raw_16
 put(pulse,"14D_Dec09_pulse")
 # 14E. Plot-level only, no pseudo-replication of static measurements.
 env <- data.frame(plot=P)
 for(v in unique(S$metric)){
  g <- S[S$metric==v,];env[[v]] <- g$average[match(P,g$plot)]
 }
 for(v in c("light_lux","surface_max_C","air1m_range_K","soil6cm_max_C","soil6cm_range_K","air1m_to_soil6cm_buffer_pct","air1m_to_soil6cm_atten_K","RH_day_pct","VPD_day_kPa")){
  env[[v]] <- sapply(P,function(p)avg(D[[v]][D$plot==p]))
 }
 env$light_no05 <- sapply(P,function(p)avg(D$light_lux[D$plot==p & D$date!="2026-12-05"]))
 env$O_n <- static[static$metric=="o_horizon_cm",2:5] |> unlist(use.names=FALSE)
 env$litter_n <- unlist(static[static$metric=="litter_cm",2:5],use.names=FALSE)
 env$canopy_review <- ifelse(P=="S-C","confirm identity with Waleed","one image; method review pending")
 put(env,"14E_plot_context")
 can$otsu_minus_open_pp <- can$sky_pct-can$canopy_openness_pct
 can$fixed_spread_pp <- apply(can[c("sky_pct_t100","sky_pct_t140","sky_pct_t180")],1,function(x)diff(range(x)))
 put(can,"14E_canopy_audit")
 factors <- c("litter_cm","o_horizon_cm","ph_water_0_5cm","ph_water_5_15cm","canopy_openness_pct","sky_pct","sky_pct_t100","sky_pct_t140","sky_pct_t180",grep("^sample_share",names(env),value=TRUE))
 put(rows(factors,function(f)rows(c("light_lux","light_no05","air1m_to_soil6cm_buffer_pct","air1m_to_soil6cm_atten_K","soil6cm_range_K"),function(v)
  data.frame(x=f,y=v,plots=sum(is.finite(env[[f]]+env[[v]])),rho_four_plots=rho(env[[f]],env[[v]])))),"14E_four_plot_exploration")
 # Figures
 pal <- c("#007261","#3659B8","#C55708","#89277F"); ink <- "#193448"; grey <- "#8796A2"
 pdfbook <- function(name,fun){
   pdf(file.path(out,paste0(name,".pdf")),width=11.7,height=8.3,useDingbats=FALSE)
   on.exit(dev.off());par(col.main=ink,fg=ink,col.axis=ink,col.lab=ink);fun()
 }
 layoutpage <- function(n,m)par(mfrow=c(n,m),mar=c(3.2,4.4,2.1,1.3),oma=c(.5,1,4,1),bty="l")
 titlepage <- function(n,s){
   mtext(n,outer=TRUE,side=3,line=1.6,font=2,cex=1.25,adj=0,col=ink)
   mtext(s,outer=TRUE,side=3,line=.1,cex=.83,adj=0,col=ink)
 }
 rng <- function(x,zero=FALSE){
  a <- x[is.finite(x)];if(zero)a <- c(0,a)
  if(!length(a))return(c(0,1))
  r <- range(a);r+c(-1,1)*if(diff(r)>0)diff(r)*.12 else .5
 }
 pdfbook("14B_daily_scatter",function(){
  for(pair in xy){
   layoutpage(2,2)
   for(p in P){
    z <- D[D$plot==p,];x <- z[[pair[1]]];y <- z[[pair[2]]]
    plot(x,y,main=paste(p," | Spearman rho",round(rho(x,y),2)),xlab="",ylab=pair[2],pch=16,
        col=ifelse(dates=="2026-12-05",pal[3],ifelse(dates>="2026-12-08",pal[2],pal[1])),xlim=rng(D[[pair[1]]]),ylim=rng(D[[pair[2]]]))
    mtext(pair[1],side=1,line=2)
   }
   titlepage(paste(pair[1]," vs ",pair[2]),"13 days per stand. Orange = Dec 05, blue = Dec 08-09. Overlap is possible. VPD contains temperature and RH.")
  }
 })
 pdfbook("14C_time_shifts",function(){
  for(pair in pairs){
   layoutpage(2,2)
   for(p in P){
    z <- lp[lp$plot==p & lp$x==pair[1] & lp$y==pair[2],]
    a <- z[z$subset=="all",]; b <- z[z$subset=="no_05",]
    plot(a$lag_minutes,a$raw_rho,ylim=c(-1,1),type="l",lwd=2,col=grey,main=p,xlab="",ylab="Spearman rho")
    abline(h=0,v=0,lty=3);lines(a$lag_minutes,a$adjusted_rho,col=pal[1],lwd=2)
    lines(b$lag_minutes,b$adjusted_rho,col=pal[3],lty=2,lwd=2)
    mtext("Minutes | positive = second variable later",side=1,line=2)
   }
   titlepage(paste(pair[1]," / ",pair[2]),"Grey = raw | teal = date and clock means removed | orange = adjusted without Dec 05. Diagnostic shifts, not causal delays.")
  }
 })
 pdfbook("14D_events",function(){
  layoutpage(4,1)
  for(v in c("lux","air_C","surface_C","soil_C","RH_pct","VPD_kPa","near_C","cloud")){
    if(v=="cloud"){
     a <- exact[exact$plot==P[1]&exact$date=="2026-12-05",]
     plot(0:23,a$station_cloud_oktas,type="b",pch=16,main="Regional cloud cover (oktas)",xlab="",ylab="",col=ink)
    }else{
     y <- sapply(P,function(p)Tm[Tm$plot==p & Tm$date=="2026-12-05",v])
     matplot((0:95)/4,y,type="l",lty=1,lwd=2,col=pal,main=v,xlab="",ylab="")
     legend("topright",P,lty=1,col=pal,horiz=TRUE,bty="n",cex=.7)
    }
    if(v%in%c("lux","RH_pct"))titlepage("05 December  /  Local time (CET)","Plot means at 15-minute intervals. Cloud cover is hourly at DWD station 01691.")
  }
  layoutpage(5,1)
  w <- W[substr(W$CET,1,10)%in%dates[12:13],]
  plot(0:47,w$station_precip_mm,type="h",lwd=3,col=pal[2],main="Precipitation (mm at report hour)",xlab="",ylab="",xlim=c(0,48))
  for(p in P){
   a <- wet[wet$plot==p & substr(wet$CET,1,10)%in%dates[12:13],]
   a <- a[order(a$serial,a$CET),];stopifnot(nrow(a)==576)
   matplot((0:191)/4,matrix(a$change,ncol=3),type="l",lty=1,lwd=2,col=pal[1:3],xlim=c(0,48),main=paste(p,"change in counts"),xlab="",ylab="")
   abline(v=c(2,24,41),lty=3);legend("bottomright",legend=as.character(unique(a$serial)),lty=1,col=pal[1:3],horiz=TRUE,bty="n",cex=.75)
  }
  titlepage("08-09 December  /  Hours since Dec 08 midnight","Changes from sensor-specific baseline. Guides at first wet report, midnight and Dec 09 17:00. Panel scales differ.")
 })
 pdfbook("14E_plot_context",function(){
  for(y in c("air1m_to_soil6cm_buffer_pct","soil6cm_range_K","light_lux","light_no05")){
   layoutpage(2,3)
   for(x in c("litter_cm","o_horizon_cm","ph_water_0_5cm","sky_pct","canopy_openness_pct","sample_share_pct_Sandy clay loam")){
    plot(env[[x]],env[[y]],col=pal,pch=16,main=gsub("_"," ",x),xlim=rng(env[[x]]),ylim=rng(env[[y]]),ylab="",xlab="")
    text(env[[x]],env[[y]],P,pos=3,cex=.8)
   }
   titlepage(paste("Vertical axis  / ",y),"Four stands only. O measurements: NC 4, ND 2, SC 1, SD 1. One canopy image each. Confirm S-C identity and methods.")
  }
 })
 message(out)
}
run_14()
