review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 12A-J | Goettingen winter stands | Base R 4.6
# Open group4.Rproj and source once. No repository writes, downloads or installs.
# Reproducible station summary embedded from the verified Stage 11 run.
run12 <- function(){
 project <- getwd()
 project <- getwd()
 inputs <- file.path(project,c("output/master/loggers_15min.csv","output/master/soil_samples.csv","data/raw/glama/openness.csv","data/raw/glama/sky_fraction.csv"))
 if(!all(file.exists(inputs))) stop("Open group4.Rproj and check that both master CSVs and the GLAMA tables exist.")
 out <- file.path(Sys.getenv("STAGE12_EXPORT",file.path(review_home,"Stage_12")),format(Sys.time(),"%Y%m%d_%H%M%S"))
 if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Check output permissions or retry in one second.")
 put <- function(x,n)write.csv(x,file.path(out,paste0(n,".csv")),row.names=FALSE,na="")
 rows <- function(x,f) do.call(rbind,lapply(x,f))
 P <- c("N-C","N-D","S-C","S-D")
 K <- rbind(S_N_conifer=c(-1,0,1,0),S_N_deciduous=c(0,-1,0,1),South_North=c(-.5,-.5,.5,.5),
 C_D_north=c(1,-1,0,0),C_D_south=c(0,0,1,-1),Conifer_Deciduous=c(.5,-.5,.5,-.5))
 colnames(K) <- P
 put(data.frame(contrast=rownames(K),K,check.names=FALSE),"12A_weights")
 put(data.frame(input=basename(inputs),md5=unname(tools::md5sum(inputs))),"12A_inputs")
 weather <- read.csv(text='"date","cloud","clear_hours","precip_by_report_mm","station_C","station_max_C","RH_pct","VPD_kPa","wind_ms","class","strict","relaxed"
"2026-11-27",7.875,0,0,-0.341666666666667,0.6,74.875,0.150088825235338,2.70416666666667,"Cloudy","Cloudy","Cloudy"
"2026-11-28",7.875,0,0,-0.379166666666667,0.8,78.0833333333333,0.130702343465857,5.38333333333333,"Cloudy","Cloudy","Cloudy"
"2026-11-29",7.875,0,0,0.558333333333333,2.4,81.0833333333333,0.12243820656709,4.1875,"Cloudy","Cloudy","Cloudy"
"2026-11-30",8,0,2.3,1.74166666666667,3.5,93.75,0.0437500533406408,1.86666666666667,"Cloudy","Cloudy","Cloudy"
"2026-12-01",8,0,0,1.47083333333333,2.4,91.3333333333333,0.0597409987281542,3.675,"Cloudy","Cloudy","Cloudy"
"2026-12-02",8,0,0,3.31666666666667,4.5,84.2916666666667,0.12332243765616,4.2625,"Cloudy","Cloudy","Cloudy"
"2026-12-03",8,0,0,3.91666666666667,4.9,90.75,0.0739541179447015,1.11666666666667,"Cloudy","Cloudy","Cloudy"
"2026-12-04",7.875,0,0,4.79166666666667,6.1,89.75,0.0880181400558268,2.275,"Cloudy","Cloudy","Cloudy"
"2026-12-05",4.875,3,0,-0.00833333333333333,2.4,86.4166666666667,0.0855538386871598,2.7875,"Intermediate","Intermediate","Intermediate"
"2026-12-06",8,0,0,-2.86666666666667,-2.3,95.875,0.0204515492264043,1.27916666666667,"Cloudy","Cloudy","Cloudy"
"2026-12-07",7.875,0,0,-0.2375,1.6,91.875,0.0500998160269951,1.2375,"Cloudy","Cloudy","Cloudy"
"2026-12-08",7.875,0,10.3,2.2625,3.8,93.9583333333333,0.0428898513216203,2.81666666666667,"Cloudy","Cloudy","Cloudy"
"2026-12-09",7.875,0,6.7,3.75,7.6,91.9166666666667,0.0657286078475231,2.80833333333333,"Cloudy","Cloudy","Cloudy"')
 dates <- weather$date
 stopifnot(length(dates)==13,identical(dates,format(seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day"))))
 put(weather,"12A_Stage11_DWD01691")
 tz <- "Europe/Berlin"
 times <- seq(as.POSIXct("2026-11-26 18:00",tz=tz),by="15 min",length.out=1309)
 stamps <- format(times,"%Y-%m-%d %H:%M",tz=tz)
 days <- substr(stamps,1,10)
 daytime <- as.integer(substr(stamps,12,13)) %in% 8:15
 L <- read.csv(inputs[1],colClasses=c(serial="character"))
 L$t <- substr(L$datetime_CET,1,16)
 inst <- c("HOBO Pendant","HOBO Pro v2","TOMST TMS-4")
 fields <- list(c("air_temp_2m_C","light_2m_lux"),c("air_temp_1m_C","rel_humidity_1m_pct"),
 c("air_temp_15cm_C","surface_temp_C","soil_temp_6cm_C","soil_moisture_raw_counts"))
 stopifnot(!anyNA(L$serial),all(L$plot%in%P),all(L$instrument%in%inst))
 series <- split(L,L$serial)
 qc <- rows(series,function(g){
  i <- match(g$instrument[1],inst)
  data.frame(plot=g$plot[1],instrument=inst[i],serial=g$serial[1],replicate=g$replicate[1],n=nrow(g),missing=sum(!stamps%in%g$t),
   duplicates=sum(duplicated(g$t)),invalid=sum(!is.finite(as.matrix(g[fields[[i]]]))),consistent=length(unique(g$plot))==1 && length(unique(g$instrument))==1)
 })
 put(qc,"12A_sensor_QC")
 stopifnot(nrow(qc)==28,all(qc$consistent),all(qc$n==1309),all(qc$missing+qc$duplicates+qc$invalid==0),
 all(table(qc$plot,factor(qc$instrument,levels=inst))==matrix(rep(c(1,3,3),each=4),4)))
 series <- lapply(series,function(g)g[match(stamps,g$t),])
 # A. Per-sensor statistics before averaging, 96 samples per full day.
 daily <- rows(series,function(g){
  i <- match(g$instrument[1],inst)
  rows(dates,function(d){
   ix <- which(days==d); j <- daytime[ix]; stopifnot(length(ix)==96,sum(j)==32)
   z <- g[ix,]
   temp <- function(y,prefix)setNames(c(mean(y),max(y),min(y),diff(range(y))),paste0(prefix,c("_mean_C","_max_C","_min_C","_range_K")))
   if(i==1){
    u <- z$light_2m_lux[j]; stopifnot(all(u>=0))
    val <- c(temp(z$air_temp_2m_C,"air2m"),light_lux=mean(u),peak_lux=max(u),light_lux_h=sum(u)/4)
   } else if(i==2){
    a <- z$air_temp_1m_C; r <- z$rel_humidity_1m_pct
    stopifnot(all(r>=0 & r<=100))
    v <- .6108*exp(17.27*a/(237.3+a))*(1-r/100)
    val <- c(temp(a,"air1m"),RH_mean_pct=mean(r),RH_day_pct=mean(r[j]),RH_rest_pct=mean(r[!j]),RH_min_pct=min(r),
    VPD_mean_kPa=mean(v),VPD_day_kPa=mean(v[j]),VPD_rest_kPa=mean(v[!j]),VPD_max_kPa=max(v))
   } else {
    y <- z$soil_moisture_raw_counts
    val <- c(temp(z$air_temp_15cm_C,"air15cm"),temp(z$surface_temp_C,"surface"),temp(z$soil_temp_6cm_C,"soil6cm"),
     moisture_raw_counts=mean(y),moisture_change_counts=y[96]-y[1])
   }
   data.frame(date=d,plot=g$plot[1],serial=g$serial[1],metric=names(val),value=unname(val))
  })
 })
 put(daily,"12A_individual_days")
 # Stage 6 candidate lag: plot-mean traces, centred 45 min filter and local prominence.
 peak <- function(y,h,lo,hi,threshold){
   idx <- which(h>=lo & h<=hi)
   hits <- idx[vapply(idx,function(i){
    w <- y[(i-12):(i+12)]
    isTRUE(y[i]>=max(w)-1e-9 && y[i]-min(w[1:12])>=threshold && y[i]-min(w[14:25])>=threshold)
   },logical(1))]
   if(!length(hits)||diff(range(h[hits]))>1.5)return(NA_real_)
   best <- hits[y[hits]>=max(y[hits])-1e-9]
   h[best[ceiling(length(best)/2)]]
 }
 lagcalc <- function(p,omit=""){
  curve <- function(i,v){
   ids <- qc$serial[qc$plot==p & qc$instrument==inst[i] & qc$serial!=omit]
   as.numeric(stats::filter(rowMeans(sapply(ids,function(id)series[[id]][[v]])),rep(1/3,3),sides=2))
  }
  a <- curve(2,"air_temp_1m_C"); b <- curve(3,"soil_temp_6cm_C")
  rows(dates,function(d){
   h <- (seq_along(times)-match(paste(d,"00:00"),stamps))/4
   air <- peak(a,h,8,18,.5)
   rows(c(.10,.15),function(cut){
    soil <- peak(b,h,8,27,cut); lag <- soil-air
    valid <- is.finite(lag)&&lag>=0&&lag<=12
    data.frame(plot=p,date=d,cut=cut,air_hour=air,soil_hour=soil,lag_h=if(valid)lag else NA_real_,
    status=if(is.na(air))"air unresolved" else if(is.na(soil))"soil unresolved" else if(!valid)"outside window" else "candidate")
   })
  })
 }
 lagtab <- rows(P,lagcalc)
 put(lagtab,"12A_peak_screen")
 makeplot <- function(p,omit=""){
   g <- daily[daily$plot==p & daily$serial!=omit,]
   x <- sapply(split(g,g$metric),function(b)as.numeric(tapply(b$value,factor(b$date,levels=dates),mean)))
   rownames(x) <- dates
   for(seg in list(c("air1m","air15cm"),c("air15cm","surface"),c("surface","soil6cm"),c("air1m","soil6cm"))){
     a <- x[,paste0(seg[1],"_range_K")]; b <- x[,paste0(seg[2],"_range_K")]
     nm <- paste(seg,collapse="_to_")
     x <- cbind(x,a-b,ifelse(a>=.5,100*(a-b)/a,NA_real_))
     colnames(x)[(ncol(x)-1):ncol(x)] <- paste0(nm,c("_atten_K","_buffer_pct"))
   }
   l <- if(omit=="") lagtab[lagtab$plot==p,] else lagcalc(p,omit)
   cbind(x,lag_h=l$lag_h[l$cut==.10],lag_strict_h=l$lag_h[l$cut==.15])
 }
 X <- setNames(lapply(P,makeplot),P)
 metrics <- colnames(X[[1]])
 wide <- function(v,x=X) sapply(x,function(y)y[,v])
 put(rows(P,function(p)data.frame(date=dates,plot=p,X[[p]],weather[,-1])),"12A_plot_days")
 unit <- function(v)ifelse(grepl("_pct$",v),"pp",ifelse(v=="light_lux_h","lux h",sub(".*_","",v)))
 # B. Observed variation. All means give dates or sensors equal weight.
 stat <- function(y){
  y <- y[is.finite(y)]; n <- length(y)
  if(!n)return(data.frame(n=0,average=NA,median=NA,SD=NA,IQR=NA,min=NA,max=NA))
  data.frame(n=n,average=mean(y),median=median(y),SD=sd(y),IQR=IQR(y),min=min(y),max=max(y))
 }
 put(rows(P,function(p)rows(metrics,function(v)data.frame(plot=p,metric=v,stat(X[[p]][,v])))),"12B_plot_statistics")
 put(rows(split(daily,daily$serial),function(g)rows(split(g,g$metric),function(a)data.frame(serial=a$serial[1],plot=a$plot[1],metric=a$metric[1],stat(a$value)))),"12B_sensor_statistics")
 # C and D. Never let a missing unrelated plot erase a valid simple pair.
 calc <- function(m,k){
  w <- K[k,]; j <- w!=0
  z <- as.numeric(m[,j,drop=FALSE]%*%w[j]); z[abs(z)<1e-9] <- 0; z
 }
 keys <- rownames(K)
 pairs <- rows(metrics,function(v)rows(keys,function(k){
  m <- wide(v); w <- K[k,]; a <- w>0; b <- w<0
  data.frame(date=dates,metric=v,unit=unit(v),contrast=k,
   first=as.numeric(m[,a,drop=FALSE]%*%w[a]),second=as.numeric(m[,b,drop=FALSE]%*%(-w[b])),delta=calc(m,k))
 }))
 put(pairs[pairs$contrast%in%keys[1:3],],"12C_aspect_by_day")
 put(pairs[pairs$contrast%in%keys[4:6],],"12D_forest_by_day")
 groups <- split(pairs,list(pairs$metric,pairs$contrast),drop=TRUE)
 # E-G. Tests are reference calculations under independent dates, never stand-level inference.
 # Exclude calibrated-water interpretations, peak candidates and duplicate integrated light tests.
 safe <- function(expr)tryCatch(expr,error=function(e)NA_real_)
 info <- rows(groups,function(g){
  y <- g$delta; good <- is.finite(y); z <- y[good]; n <- length(z)
  nz <- z[z!=0]; ok <- n>=3 && sd(z)>1e-10
  sw <- if(ok)shapiro.test(z)$p.value else NA_real_
  x1 <- head(y,-1); x2 <- tail(y,-1); use <- is.finite(x1+x2)
  ac <- if(sum(use)>=4 && sd(x1[use])>0 && sd(x2[use])>0)cor(x1[use],x2[use]) else NA_real_
  can <- n==13 && ok && !grepl("^moisture|^lag|lux_h$",g$metric[1])
  tt <- if(can)t.test(z,mu=0,alternative="two.sided") else NULL
  wp <- if(can && length(nz))safe(suppressWarnings(wilcox.test(nz,mu=0,exact=TRUE)$p.value)) else NA_real_
  sp <- if(can && length(nz))binom.test(sum(nz>0),length(nz),.5)$p.value else NA_real_
  ranks <- rank(abs(nz))
  data.frame(metric=g$metric[1],unit=g$unit[1],contrast=g$contrast[1],stat(z),positive=sum(z>0),negative=sum(z<0),ties=sum(z==0),
   lag1=ac,Shapiro_p=sw,adjacent_pairs=sum(use),dz=if(ok)mean(z)/sd(z) else NA_real_,
   rank_biserial=if(length(nz))sum(sign(nz)*ranks)/sum(ranks) else NA_real_,
   se_iid=if(can)sd(z)/sqrt(n) else NA_real_,lower_iid=if(can)tt$conf.int[1] else NA_real_,upper_iid=if(can)tt$conf.int[2] else NA_real_,
   t_p=if(can)tt$p.value else NA_real_,signed_rank_p=wp,sign_p=sp,
   caution=if(!can)"descriptive only" else if(is.finite(ac)&&abs(ac)>=.4)"serial persistence flag" else "independence unverified")
 })
 put(info[c("metric","contrast","n","Shapiro_p","lag1","adjacent_pairs","caution")],"12E_diagnostics")
 for(method in c("t_p","signed_rank_p","sign_p")){
  # One conservative family per method across the six comparisons and eligible endpoints.
  info[[paste0(method,"_Holm")]] <- p.adjust(info[[method]],"holm")
 }
 put(info[c("metric","contrast","n","caution",grep("_p$|_Holm$",names(info),value=TRUE))],"12F_reference_tests_IID_only")
 put(info,"12G_all_effects")

 # H. Time sensitivity: omissions, weather rules and circular moving blocks.
 scenarios <- c(list(all=rep(TRUE,13),without_Dec05=dates!="2026-12-05",without_Dec08_09=dates<"2026-12-08",
    without_both=dates!="2026-12-05"&dates<"2026-12-08"),setNames(lapply(dates,function(d)dates!=d),paste0("omit_",dates)))
 for(rule in c("class","strict","relaxed"))for(cl in c("Clear","Intermediate","Cloudy"))
    scenarios[[paste(rule,cl,sep="_")]] <- weather[[rule]]==cl
 sensitivity <- rows(groups,function(g){
  y <- g$delta
  data.frame(metric=g$metric[1],contrast=g$contrast[1],scenario=names(scenarios),
    n=sapply(scenarios,function(j)sum(is.finite(y[j]))),
    average=sapply(scenarios,function(j)if(any(is.finite(y[j])))mean(y[j],na.rm=TRUE) else NA_real_),
    median=sapply(scenarios,function(j)median(y[j],na.rm=TRUE)))
 })
 put(sensitivity,"12H_time_and_weather")
 set.seed(12026)
 blocks <- rows(2:4,function(size){
  starts <- matrix(sample.int(13,3000*ceiling(13/size),replace=TRUE),nrow=3000)
  idx <- do.call(cbind,lapply(seq_len(ncol(starts)),function(j)outer(starts[,j]-1,0:(size-1),"+")%%13+1))[,1:13]
  rows(groups,function(g){
    y <- g$delta
    q <- if(all(is.finite(y)))quantile(rowMeans(matrix(y[idx],nrow=3000)),c(.025,.975)) else c(NA,NA)
    data.frame(metric=g$metric[1],contrast=g$contrast[1],block_days=size,lower=q[1],upper=q[2])
  })
 })
 put(blocks,"12H_circular_block_percentiles")
 # Rebuild means and derived variables after dropping each replicated sensor.
 dropped <- rows(qc$serial[qc$instrument!=inst[1]],function(id){
   p <- qc$plot[match(id,qc$serial)]
   x <- X; x[[p]] <- makeplot(p,id)
   z <- do.call(rbind,lapply(metrics,function(v){
    m <- wide(v,x)
    do.call(cbind,lapply(keys,function(k)calc(m,k)))
   }))
   # 13 dates per variable in metric order
   av <- sapply(seq_along(keys),function(j)colMeans(matrix(z[,j],13),na.rm=TRUE))
   n <- sapply(seq_along(keys),function(j)colSums(is.finite(matrix(z[,j],13))))
   ans <- data.frame(removed=id,plot=p,metric=rep(metrics,6),contrast=rep(keys,each=length(metrics)),n=c(n),mean_after=c(av))
   ans$change <- ans$mean_after-info$average[match(paste(ans$metric,ans$contrast),paste(info$metric,info$contrast))]
   ans
 })
 put(dropped,"12H_remove_one_sensor")
 # Event: Stage 11 first positive station report, through 09 Dec 23:45.
 onset <- match("2026-12-08 02:00",stamps); pre <- (onset-12):(onset-1)
 win <- onset:max(which(days=="2026-12-09"))
 event <- rows(qc$serial[qc$instrument==inst[3]],function(id){
   g <- series[[id]]; y <- g$soil_moisture_raw_counts; base <- median(y[pre]); pk <- win[which.max(y[win])]
   rows(1:3,function(mult){
    th <- max(1,mult*mad(y[pre])); a <- y[win]-base>=th; first <- which(head(a,-1)&tail(a,-1))[1]
    data.frame(plot=g$plot[1],serial=id,multiplier=mult,baseline=base,threshold=th,first_h=(first-1)/4,
     peak_h=(pk-onset)/4,peak_change_counts=y[pk]-base,end_minus_peak_counts=y[max(win)]-y[pk],
     end_slope_counts_per_h=if(pk<max(win))4*(y[max(win)]-y[pk])/(max(win)-pk) else NA_real_)
   })
 })
 put(event,"12H_event_sensors")
 simple <- function(y) data.frame(contrast=keys,estimate=sapply(keys,function(k)calc(matrix(y,nrow=1),k)))
 put(rows(1:3,function(m)rows(names(event)[6:10],function(v){
  x <- sapply(P,function(p)median(event[event$plot==p & event$multiplier==m,v],na.rm=TRUE))
  x <- unname(x); data.frame(metric=v,multiplier=m,NC=x[1],ND=x[2],SC=x[3],SD=x[4],simple(x))
 })),"12H_event_median_contrasts")
 # I. Single field records only. Use worksheet-derived master, never photographic estimates.
 soil <- read.csv(inputs[2]); stopifnot(nrow(soil)==16,all(table(soil$plot)==4),!anyDuplicated(soil[c("plot","replicate")]),
 sum(is.finite(soil$o_horizon_cm))==8,sum(is.finite(soil$litter_cm))==14)
 soil$pH_lower_minus_upper <- soil$ph_water_5_15cm-soil$ph_water_0_5cm
 soil$paired_sum_cm <- soil$litter_cm+soil$o_horizon_cm
 put(soil,"12I_field_only")
 tab <- table(factor(soil$plot,levels=P),soil$texture)
 put(data.frame(plot=P,unclass(tab),check.names=FALSE),"12I_texture_counts")
 op <- read.csv(inputs[3]); sky <- read.csv(inputs[4])
 stopifnot(nrow(op)==4,nrow(sky)==4,!anyDuplicated(op$plot),!anyDuplicated(sky$plot))
 can <- merge(op,sky,by="plot")
 can <- can[match(gsub("-","",P),can$plot),];stopifnot(nrow(can)==4,!anyNA(can))
 put(can,"12I_canopy_sources")
 static <- rows(c("ph_water_0_5cm","ph_water_5_15cm","pH_lower_minus_upper","litter_cm","o_horizon_cm","paired_sum_cm"),
   function(v)rows(P,function(p)data.frame(metric=v,plot=p,stat(soil[soil$plot==p,v]))))
 static <- rbind(static,rows(c("canopy_openness_pct","sky_pct","sky_pct_t100","sky_pct_t140","sky_pct_t180"),
   function(v)rows(1:4,function(j)data.frame(metric=v,plot=P[j],stat(can[[v]][j])))),
   rows(colnames(tab),function(v)rows(1:4,function(j)data.frame(metric=paste0("sample_share_pct_",v),plot=P[j],
      stat(100*as.numeric(soil$texture[soil$plot==P[j]]==v))))))
 put(static,"12I_static_summary")
 S <- rows(split(static,static$metric),function(g){
   g <- g[match(P,g$plot),]
   data.frame(metric=g$metric[1],NC_n=g$n[1],ND_n=g$n[2],SC_n=g$n[3],SD_n=g$n[4],simple(g$average))
 })
 put(S,"12I_static_contrasts")
 # J. Direction of a prediction is distinct from significance or causal evidence.
 prediction <- function(v,k){
  if(k=="South_North"){
    if(v=="light_lux"||grepl("^(air1m|surface|soil6cm)_(max_C|range_K)$",v))return(1)
    if(v%in%c("RH_day_pct","RH_mean_pct","o_horizon_cm"))return(-1)
  } else {
    if(v=="o_horizon_cm")return(1)
    if(v%in%c("ph_water_0_5cm","ph_water_5_15cm","light_lux")||grepl("_range_K$",v))return(-1)
  }
  NA_real_
 }
 overall <- keys[c(3,6)]
 J <- rows(overall,function(k){
  g <- info[info$contrast==k,]
  q <- sensitivity[sensitivity$contrast==k,]
  getavg <- function(z){a <- q[q$scenario==z,];a$average[match(g$metric,a$metric)]}
  J1 <- g[c("metric","unit","contrast","n","average","median","positive","negative","ties")]
  J1$no_Dec05 <- getavg("without_Dec05");J1$no_Dec08_09 <- getavg("without_Dec08_09")
  J1$omissions_same_sign <- sapply(g$metric,function(v){
    y <- q[q$metric==v & startsWith(q$scenario,"omit_"),"average"]
    if(anyNA(y)||g$n[g$metric==v]!=13) return(NA)
    all(sign(y)==sign(g$average[g$metric==v]))
  })
  a <- S[S$contrast==k,]
  J2 <- data.frame(metric=a$metric,unit=ifelse(grepl("pct",a$metric),"pp",ifelse(grepl("cm$",a$metric)&!startsWith(a$metric,"ph"),"cm","pH")),
   contrast=k,n=NA,average=a$estimate,median=NA,positive=NA,negative=NA,ties=NA,no_Dec05=NA,no_Dec08_09=NA,omissions_same_sign=NA)
  j <- rbind(J1,J2)
  j$hypothesis <- if(k==overall[1])"H1" else "H2"
  j$expected_sign <- sapply(j$metric,prediction,k=k)
  j$pattern <- ifelse(grepl("moisture",j$metric),"water content unresolved",ifelse(is.na(j$average),"insufficient pairs",
     ifelse(is.na(j$expected_sign),"context",ifelse(abs(j$average)<1e-9,"tie",ifelse(sign(j$average)==j$expected_sign,"agrees","opposite")))))
  j
 })
 put(J,"12J_hypothesis_patterns")

 # Visual review. Individual dates are visible. Blue = positive, rust = negative.
 blue <- "#006D80"; rust <- "#B54424"; ink <- "#193448"; muted <- "#7D909F"
 pal <- c("#006B60","#3366BB","#C5540B","#883F83")
 namesK <- c("South - North | C","South - North | D","South - North | overall",
             "C - D | North","C - D | South","C - D | overall")
 lim <- function(x){
   a <- range(c(0,x[is.finite(x)]))
   if(diff(a)==0)return(c(-1,1))
   a+c(-1,1)*diff(a)*.12
 }
 report <- function(file,fun){
   pdf(file.path(out,file),width=12,height=8.5,onefile=TRUE,useDingbats=FALSE)
   on.exit(dev.off())
   par(col.main=ink,fg=ink,col.axis=ink,col.lab=ink)
   fun()
 }
 header <- function(a,b){
   mtext(a,outer=TRUE,side=3,line=1.6,font=2,cex=1.25,adj=0,col=ink)
   mtext(b,outer=TRUE,side=3,line=.1,cex=.83,adj=0,col=ink)
 }
 report("12CDE_daily_atlas.pdf",function(){
  for(v in metrics){
   par(mfrow=c(3,3),oma=c(1,2,4,1),mar=c(3,4,2.4,1))
   m <- wide(v)
   for(i in 1:6){
    y <- calc(m,keys[i]); ok <- is.finite(y)
    plot(1:13,y,xlim=c(.6,13.4),ylim=lim(y),type="n",xaxt="n",bty="l",xlab="",ylab="",main=namesK[i])
    axis(1,1:13,substr(dates,9,10),cex.axis=.75);abline(h=0,col=muted)
    segments(1:13,0,1:13,y,lwd=2,col=ifelse(y>=0,blue,rust))
    points(1:13,y,pch=ifelse(1:13==9,17,16),col=ifelse(y>=0,blue,rust))
    if(any(ok))abline(h=mean(y[ok]),lty=2,col=ink) else text(7,0,"No matched days")
   }
   for(i in c(3,6)){
    a <- pairs[pairs$metric==v & pairs$contrast==keys[i],]
    j <- is.finite(a$delta)
    r <- range(c(a$first[j],a$second[j],if(!any(j))c(0,1)))
    plot(1:2,r,type="n",xaxt="n",xlim=c(.8,2.2),xlab="",ylab="",main="Paired dates",bty="l")
    axis(1,1:2,if(i==3)c("North","South") else c("Deciduous","Coniferous"))
    if(!any(j)){text(1.5,.5,"No matched days");next}
    segments(1,a$second[j],2,a$first[j],col=ifelse(a$delta[j]>=0,blue,rust))
    points(rep(1,sum(j)),a$second[j],pch=16);points(rep(2,sum(j)),a$first[j],pch=16)
   }
   plot(1:4,rep(0,4),ylim=if(any(is.finite(m)))range(m,na.rm=TRUE) else c(0,1),type="n",xaxt="n",bty="l",main="Daily values by stand",xlab="",ylab="",xlim=c(.5,4.5))
   axis(1,1:4,P)
   for(i in 1:4)if(any(is.finite(m[,i]))){
    boxplot(m[,i],at=i,add=TRUE,axes=FALSE,outline=FALSE,boxwex=.48,border=pal[i])
    points(i+seq(-.13,.13,length.out=13),m[,i],pch=16,col=pal[i])
   }
   header(gsub("_"," ",v),"Daily differences | Nov 27 to Dec 09 CET. Triangle = Dec 05. Dashed = mean. Missing peaks remain blank. C = coniferous, D = deciduous.")
   par(mfrow=c(2,3),oma=c(1,2,4,1),mar=c(4,4,3,1))
   for(i in c(3,6)){
    y <- calc(m,keys[i]); z <- y[is.finite(y)]
    if(length(z)<3 || sd(z)<1e-10){
      for(h in 1:3){plot.new();text(.5,.5,"Insufficient variation or pairs")};next
    }
    hist(z,main=namesK[i],xlab=paste("Difference",unit(v)),col=blue,border="white")
    qqnorm(z,main="Normal Q-Q",pch=16,col=blue);qqline(z,col=rust)
    plot(head(y,-1),tail(y,-1),pch=16,col=blue,xlab="Today",ylab="Tomorrow",main="Adjacent dates",xlim=range(z),ylim=range(z),bty="l")
    abline(0,1,lty=2,col=muted)
   }
   header(paste("Diagnostics |",gsub("_"," ",v)),"Top: South - North. Bottom: Coniferous - Deciduous. A normal-looking Q-Q plot cannot establish independent dates.")
  }
 })
 report("12I_soil_and_canopy.pdf",function(){
  par(mfrow=c(2,3),oma=c(1,2,4,1),mar=c(4,4,3,1))
  for(v in unique(static$metric)[1:6]){
   y <- soil[[v]]
   plot(1:4,rep(0,4),type="n",ylim=range(y,na.rm=TRUE),xlim=c(.5,4.5),xaxt="n",xlab="",ylab="",bty="l",main=v)
   axis(1,1:4,P)
   for(i in 1:4){
    a <- y[soil$plot==P[i]]; points(i+seq(-.15,.15,length.out=4),a,col=pal[i],pch=16)
    if(any(is.finite(a)))segments(i-.23,mean(a,na.rm=TRUE),i+.23,mean(a,na.rm=TRUE),lwd=2)
   }
  }
  header("Field samples | measured values only","Each dot is one recorded sample. Bars show available-case means. Paired sums require both layers at the same sample.")
  par(mfrow=c(1,2),mar=c(5,6,3,1))
  barplot(t(tab),col=hcl.colors(ncol(tab),"TealGrn"),legend.text=colnames(tab),args.legend=list(cex=.75,bty="n"),ylim=c(0,6.6),ylab="Sample count",main="Hand-feel classes")
  matplot(1:5,t(as.matrix(can[c("canopy_openness_pct","sky_pct","sky_pct_t100","sky_pct_t140","sky_pct_t180")])),type="b",col=pal,pch=15:18,lty=1,xaxt="n",xlab="",ylab="Percent",main="One image per stand",ylim=c(0,70))
  axis(1,1:5,c("Open","Otsu","100","140","180"))
  legend("bottom",P,col=pal,pch=15:18,horiz=TRUE,bty="n")
  header("Texture and canopy","Hand-feel frequencies are sample shares. The five canopy estimates are processing alternatives.")
 })
 main <- c("light_lux","air1m_max_C","air1m_range_K","air15cm_range_K","surface_max_C","surface_range_K","soil6cm_max_C","soil6cm_range_K","RH_day_pct","VPD_day_kPa","air1m_to_soil6cm_atten_K")
 labels <- c("Light","Air max","Air range","15 cm range","Surface max","Surface range","Soil max","Soil range","Day RH","Day VPD","Attenuation")
 draw <- function(n,fun){
  png(file.path(out,paste0(n,".png")),width=1900,height=1150,res=155)
  on.exit(dev.off());fun()
 }
 draw("12G_effects",function(){
  par(mfrow=c(1,2),mar=c(4,8,2,1),oma=c(1,1,4,1))
  for(k in overall){
   g <- info[info$contrast==k,]; g <- g[match(main,g$metric),]
   h <- blocks[blocks$contrast==k & blocks$block_days==3,]; h <- h[match(main,h$metric),]
   y <- rev(seq_along(main)); lo <- h$lower/g$SD; hi <- h$upper/g$SD
   plot(g$dz,y,xlim=lim(c(lo,hi,g$dz)),ylim=c(.5,max(y)+.5),yaxt="n",ylab="",xlab="Mean / SD of daily differences",bty="l",type="n",main=namesK[match(k,keys)])
   axis(2,y,labels,las=1,cex.axis=.77); abline(v=0,col=muted,lty=2)
   segments(lo,y,hi,y,col=muted,lwd=2);points(g$dz,y,pch=16,col=ifelse(g$dz>=0,blue,rust),cex=1.25)
  }
  header("Daily contrasts | standardised by observed temporal spread","Bars: exploratory 3-day block percentiles of means / fixed observed SD. They do not measure between-stand uncertainty.")
 })
 draw("12J_direction",function(){
  par(mar=c(5,10,3,2),oma=c(1,1,4,1))
  plot(1:6,1:6,type="n",xlim=c(.5,6.5),ylim=c(.5,length(main)+.5),xaxs="i",yaxs="i",axes=FALSE,xlab="",ylab="")
  for(i in seq_along(main))for(k in 1:6){
   g <- info[info$metric==main[i]&info$contrast==keys[k],]
   j <- length(main)+1-i; s <- (g$positive-g$negative)/g$n
   rect(k-.49,j-.48,k+.49,j+.48,col=colorRampPalette(c(rust,"#F1F4F4",blue))(101)[51+round(50*s)],border=NA)
   text(k,j,paste(g$positive,g$negative,g$ties,sep=" / "),col=if(abs(s)>.63)"white" else ink,cex=.88)
  }
  axis(1,1:6,c("S-N | C","S-N | D","S-N","C-D | N","C-D | S","C-D"),tick=FALSE)
  axis(2,rev(seq_along(main)),labels,las=1,tick=FALSE)
  header("Consistency across 13 matched days","Each cell: positive / negative / tied days. Teal favours positive differences, rust negative. Colour does not indicate significance.")
 })
 writeLines(c("STAGE 12 | 27 November to 9 December 2026 | CET","Start with 12J_direction.png and 12J_hypothesis_patterns.csv. See 12G_all_effects.csv for estimates.",
 "A: 28 loggers. Daily sensor metrics precede averaging. Day = [08,16), rest includes twilight. RH and buffering differences in percentage points.",
 "Temperatures in C, ranges/attenuation in K. VPD uses 0.6108 exp(17.27 T/(237.3+T)) (1-RH/100). Lux-hours = 0.25 times sum of daytime samples.",
 "B: SD is spread across dates. C/D: first minus second, equal plot weights. Overall requires four valid stands per date. Raw counts cannot establish volumetric content.",
 "Buffering = 100(upper range - lower range)/upper range when upper >= 0.5 K. Lag requires two distinct peaks, 0-12 h follow-up. Unresolved pairs remain missing.",
 "E/F: all tests are two-sided IID reference calculations only. No independence established. The |r| >= 0.4 alert is descriptive, not a test. Do not select by Shapiro p alone.",
 "Paired t and SE/95% t intervals assume independent, approximately normal differences. Exact signed rank assumes independent symmetric differences; exact binomial sign test requires independent signs. Both omit zeros.",
 "Holm within each test method across eligible metrics and six contrasts. Multiplicity correction cannot resolve serial dependence. No tests for raw counts, lag, lux-hours, incomplete or constant series.",
 "G: dz = mean/SD of paired daily differences. Rank biserial uses average absolute ranks after dropping zeros. No population inference from temporal repeats.",
 "H: 3000 circular block resamples per length 2/3/4; 2.5/97.5 percentiles for exploratory sensitivity only. Single-sensor omissions include unchanged metrics. One Pendant per plot cannot be omitted.",
 "Weather snapshot from Stage 11 DWD 01691 provisional reports. Clear/cloudy cutoffs 2/6, strict 1/7, relaxed 3/5. No clear day. Event reference Dec 8 02:00 CET, not local rainfall onset.",
 "Event uses 3-hour pre-report median, threshold max(1 count, multiplier x scaled MAD), two successive readings. End is Dec 9 23:45. End slope is net change after peak, not a drying rate.",
 "I: static n = available field points per stand or one image. O and litter separate. Texture shares are sample percentages, not particle composition. Canopy methods separate.",
 "J: agreements indicate observed direction only. Static n and daily sensitivity fields blank for static rows; consult 12I. H1 NC highest and SD lowest O can be checked in 12I_static_summary. Interaction deferred to 13.",
 "One stand per combination. Do not interpret dates or sensors as independent stands. No photo-derived horizon estimates used.",capture.output(sessionInfo())),file.path(out,"READ_ME.txt"))
 message("Stage 12 saved in ",out)
 if(interactive() && .Platform$OS.type=="windows")shell.exec(normalizePath(out))
 invisible(list(folder=out,effects=info,hypotheses=J,daily=pairs))
}
stage12_results <- run12()
