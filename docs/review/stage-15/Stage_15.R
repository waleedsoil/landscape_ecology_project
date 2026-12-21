# Stage 15A-H | Goettingen winter campaign | Base R only
# Source this file once. Rebuilds the synthesis from reviewed CSVs, not raw sensors.
# Fixed versions protect campaign-specific interpretation from stale inputs.
stage15 <- function(script_dir){
 root <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
 hashes <- c("12G_all_effects.csv"="d12bf4e6fbd2f4ab03924bbb6074e039",
"12H_circular_block_percentiles.csv"="645415ab98dd4a1b3b98c85f4a6f534e",
"12H_remove_one_sensor.csv"="54d655a330c0a2c7369c442f568c1a39",
"12H_time_and_weather.csv"="60a58f3229e6709dac11b5ff18bfd308",
"12I_static_summary.csv"="f4f79836ddee9db3eb063a348e72711a",
"12I_static_contrasts.csv"="a9702300e1e1fde39dfe5c8670fd84a1",
"12A_Stage11_DWD01691.csv"="193113bb62b35a2259e0031aa579d179",
"13B_summary.csv"="64a3856aa6e9c06faf6c29bec2bd5570",
"14B_daily_spearman.csv"="97e03482dc5b4bd8cad85bf8c82c0091",
"14C_lag_profiles.csv"="7d1cf885ad108ee3c2a8b0f964a34979",
"14E_four_plot_exploration.csv"="19a6d76d4f119907bbaf90dfbacbee7e",
"12A_plot_days.csv"="0f443a130121524a9829bb4bacc1caa3",
"12C_aspect_by_day.csv"="74f90ae7df8d853a9518fcc4245f6b29",
"12D_forest_by_day.csv"="b7ae6a7bc08ec35eb6e29a4160751267",
"14D_Dec09_pulse.csv"="3da7f255e5da81bf2e6762050ffc43db",
"13C_wetting_event.csv"="a2394dc1dc4e031c47a6dc626f493414",
"14E_canopy_audit.csv"="2eeec30eeb5083863049b4e61cf612ab")
 files <- names(hashes)
 sources <- file.path("docs","review",paste0("stage-",substr(files,1,2)),files)
 stopifnot(all(file.exists(sources)))
 bad <- unname(tools::md5sum(sources))!=unname(hashes)
 if(any(bad))stop("Reviewed files changed. Check interpretations before updating the snapshot: ",paste(files[bad],collapse=", "))
 names(sources)<-files
 read <- function(prefix){
  f <- sources[startsWith(files,prefix)]; stopifnot(length(f)==1)
  read.csv(f,stringsAsFactors=FALSE,check.names=FALSE)
 }
 G <- read("12G"); B <- read("12H_circular"); R <- read("12H_remove"); Tm <- read("12H_time")
 S <- read("12I_static_summary"); Sc <- read("12I_static_contrasts"); W <- read("12A_Stage")
 I <- read("13B_s"); A <- read("14B"); L <- read("14C_l"); F <- read("14E_four")
 P <- read("12A_plot_days"); D <- rbind(read("12C_"),read("12D_"))
 stopifnot(nrow(P)==52,nrow(W)==13,length(unique(D$date))==13,nrow(G)==258,nrow(I)==86,
   sum(S$n[S$metric=="o_horizon_cm"])==8,sum(W$class=="Clear")==0)
 out <- file.path(Sys.getenv("STAGE15_EXPORT",root),"Stage_15",format(Sys.time(),"%Y%m%d_%H%M%S"))
 if(!dir.create(out,recursive=TRUE,showWarnings=FALSE))stop("Check output permissions or retry in one second.")
 put <- function(x,n)write.csv(x,file.path(out,paste0(n,".csv")),row.names=FALSE,na="")
 rows <- function(x,f)do.call(rbind,lapply(x,f))
 put(data.frame(input=files,md5=unname(hashes)),"15A_sources")
 # A. Scientific predictions and interpretive judgements for this specific campaign.
 # Categories are evidence descriptions. They are not scores or tests.
 map <- read.delim(text='id|prediction|metric|expected|kind|assessment|reason
H1a|More southern daytime light|light_lux|1|daily|Supported|Both forests brighter in the south. Dec 5 strongly increases the mean. One Pendant per plot at 2 m.
H1b|Higher southern air maximum at 1 m|air1m_max_C|1|daily|Partial|The positive mean becomes small when Dec 5 is omitted.
H1c|Higher southern surface maximum|surface_max_C|1|daily|Supported|Both forest types show higher southern maxima. One day differs.
H1d|Higher southern soil maximum at 6 cm|soil6cm_max_C|1|daily|Supported|All dates agree. Strong persistence and unusually cool NC limit attribution.
H1e|Larger southern air range at 1 m|air1m_range_K|1|daily|Partial|Almost no mean difference after removing Dec 5.
H1f|Larger southern surface range|surface_range_K|1|daily|Opposite|The observed mean is smaller. Dec 5 is an important exception.
H1g|Larger southern soil range|soil6cm_range_K|1|daily|Mixed|Small opposite mean. Sensor removal can reverse the sign.
H1h|Lower southern mean RH|RH_mean_pct|-1|daily|Supported|Full-day mean is primary. Daytime RH agrees. Temperature also affects RH.
H1i|Lower southern soil water content|soil_water|-1|uncalibrated|Unresolved|Uncalibrated counts do not establish water content across soils.
H1j|Stronger aspect effects on clear days|weather|1|weather|Unresolved|No complete clear day. Dec 5 was an intermediate day with clearing.
H1k|Larger daily forest gaps in the south|gap|1|interaction|Mixed|Light and some atmospheric gaps were larger in the south. Soil maxima showed the opposite every day.
H1l|Thicker northern O horizon|o_horizon_cm|-1|field|Partial|Available means favour north. Only one O record per southern stand.
H1m|NC has thickest O horizon|o_horizon_cm|1|highest|Opposite|ND had the largest observed mean. Missing observations limit the ranking.
H1n|SD has thinnest O horizon|o_horizon_cm|1|lowest|Partial|Smallest recorded mean, based on one SD observation.
H2a|Thicker coniferous O horizon|o_horizon_cm|1|field|Mixed|Equal overall means and opposite slope contrasts. Eight measurements.
H2b|Lower coniferous pH at 0-5 cm|ph_water_0_5cm|-1|field|Mixed|Nearly zero mean contrast masks higher NC and lower SC pH within slopes.
H2c|Lower coniferous pH at 5-15 cm|ph_water_5_15cm|-1|field|Mixed|Small contrasts of opposite signs. Negligible overall difference.
H2d|Less coniferous daytime light|light_lux|-1|daily|Supported|Both slopes agree. Dec 5 weakens the contrast. One Pendant per plot at 2 m.
H2e|Smaller coniferous air range at 1 m|air1m_range_K|-1|daily|Partial|Mainly a southern difference. Near-ground air agrees on both slopes.
H2f|Smaller coniferous surface range|surface_range_K|-1|daily|Mixed|Small opposite mean changes direction under some sensor omissions.
H2g|Smaller coniferous soil range|soil6cm_range_K|-1|daily|Opposite|Larger coniferous soil range on every date. Both slopes agree.
H2h|Drier coniferous topsoil|soil_water|-1|uncalibrated|Unresolved|Wetting responses do not establish calibrated water content.',sep="|",quote="",stringsAsFactors=FALSE)
 map$hypothesis <- substr(map$id,1,2)
 map$contrast <- ifelse(map$hypothesis=="H1","South_North","Conifer_Deciduous")
 map$contrast[map$kind=="highest"] <- "NC minus largest other mean"
 map$contrast[map$kind=="lowest"] <- "smallest other mean minus SD"
 map$contrast[map$kind=="interaction"] <- "absolute daily D-C gap south minus north"
 map$contrast[map$kind=="weather"] <- "clear versus cloudy"
 stopifnot(nrow(map)==22,!anyDuplicated(map$id))
 put(map,"15A_predictions")
 # B-C. Carry original units and actual paired denominators through to reporting.
 overall <- c("South_North","Conifer_Deciduous")
 getrow <- function(x,v,k)x[x$metric==v & x$contrast==k,,drop=FALSE]
 cmp <- function(k)if(k==overall[1])c("S_N_conifer","S_N_deciduous") else c("C_D_north","C_D_south")
 metricset <- unique(G$metric)
 scenarios <- c("all","without_Dec05","without_Dec08_09","without_both")
 daily <- rows(overall,function(k)rows(metricset,function(v){
  g <- getrow(G,v,k); z <- getrow(D,v,k); h <- getrow(Tm,v,k); r <- getrow(R,v,k)
  b <- getrow(B,v,k); loo <- h$average[startsWith(h$scenario,"omit_")]
  if(g$n>0)stopifnot(abs(mean(z$delta,na.rm=TRUE)-g$average)<1e-7)
  if(g$n==13)stopifnot(g$positive+g$negative+g$ties==13)
  eligible <- !grepl("lux|air2m",v)
  valid <- r$mean_after[eligible & is.finite(r$mean_after)&r$n==g$n]
  # Retain exact-zero ties as a separate outcome.
  data.frame(g,within_1=getrow(G,v,cmp(k)[1])$average,within_2=getrow(G,v,cmp(k)[2])$average,
    no05=h$average[h$scenario==scenarios[2]],no08_09=h$average[h$scenario==scenarios[3]],
    neither=h$average[h$scenario==scenarios[4]],loo_low=if(g$n==13)min(loo) else NA_real_,
    loo_high=if(g$n==13)max(loo) else NA_real_,
    sensor_low=if(length(valid))min(valid) else NA_real_,sensor_high=if(length(valid))max(valid) else NA_real_,
    block2_low=b$lower[b$block_days==2],block2_high=b$upper[b$block_days==2],
    block3_low=b$lower[b$block_days==3],block3_high=b$upper[b$block_days==3],
    block4_low=b$lower[b$block_days==4],block4_high=b$upper[b$block_days==4])
 }))
 put(daily,"15C_daily_robustness")
 interactions <- I[I$measure=="gap",]
 signed <- I[I$measure=="signed",];signed <- signed[match(interactions$metric,signed$metric),]
 interactions$signed_mean <- signed$mean; interactions$signed_no05 <- signed$no_05
 interactions$gap_direction <- ifelse(interactions$n==0,"unresolved",ifelse(interactions$mean>0,"south larger",ifelse(interactions$mean<0,"north larger","equal")))
 put(interactions,"15B_H1k_daily_gaps")
 put(S,"15B_static_denominators")
 field <- S[S$metric=="o_horizon_cm",]
 o <- setNames(field$average,field$plot)
 result <- rows(seq_len(nrow(map)),function(i){
  m <- map[i,]; v <- m$metric; k <- m$contrast
  x <- data.frame(estimate=NA_real_,unit="",basis="",n_days=NA_integer_,SD=NA_real_,median=NA_real_,agree=NA_integer_,oppose=NA_integer_,ties=NA_integer_,
   within_1=NA_real_,within_2=NA_real_,dz=NA_real_,aligned_dz=NA_real_,lag1=NA_real_,no05=NA_real_,no08_09=NA_real_,neither=NA_real_,
   block3_low=NA_real_,block3_high=NA_real_,sensor_low=NA_real_,sensor_high=NA_real_,source="")
  if(m$kind=="daily"){
   a <- getrow(daily,v,k);stopifnot(nrow(a)==1,a$n==13)
   x$estimate <- a$average; x$unit <- a$unit; x$n_days <- a$n
   x$basis <- "13 matched days, four stands"
   same <- intersect(names(x),names(a)); x[same] <- a[same]
   x$agree <- if(m$expected>0)a$positive else a$negative
   x$oppose <- a$n-a$ties-x$agree
   x$aligned_dz <- a$dz*m$expected
   x$source <- "12C/D, 12G, 12H"
  } else if(m$kind%in%c("field","highest","lowest")){
   ss <- S[S$metric==v,]; x$basis <- paste(paste(ss$plot,ss$n),collapse=", ")
   x$unit <- if(v=="o_horizon_cm")"cm" else "pH"
   if(m$kind=="field"){
    x$estimate <- getrow(Sc,v,k)$estimate
    x$within_1 <- getrow(Sc,v,cmp(k)[1])$estimate
    x$within_2 <- getrow(Sc,v,cmp(k)[2])$estimate
   } else if(m$kind=="highest")x$estimate <- o["N-C"]-max(o[names(o)!="N-C"]) else x$estimate <- min(o[names(o)!="S-D"])-o["S-D"]
   x$source <- "12I original field data"
  } else if(m$kind=="weather"){
   x$basis <- paste(sum(W$class=="Clear"),"clear,",sum(W$class=="Intermediate"),"intermediate,",sum(W$class=="Cloudy"),"cloudy")
   x$source <- "Stage 11 weather via 12A"
  } else if(m$kind=="interaction"){
   x$basis <- "See 15B_H1k by outcome";x$source <- "13B"
  } else {x$basis <- "12 uncalibrated TOMST sensors"; x$source <- "12A, 13C and 14D"}
  x$observed <- if(is.na(x$estimate))"see qualification" else if(abs(x$estimate)<1e-9)"tie" else if(x$estimate*m$expected>0)"predicted sign" else "opposite sign"
  cbind(m,x)
 })
 put(result,"15B_evidence_matrix")
 stopifnot(all(result$agree[result$kind=="daily"]+result$oppose[result$kind=="daily"]+result$ties[result$kind=="daily"]==13))
 # D. Preserve exceptions, even when a period mean agrees.
 exceptions <- rows(which(map$kind=="daily"),function(i){
   x <- getrow(D,map$metric[i],map$contrast[i]);x$id <- map$id[i]
   x$pattern <- ifelse(x$delta==0,"tie",ifelse(x$delta*map$expected[i]<0,"opposite","agrees"))
   x
 })
 put(exceptions[exceptions$pattern!="agrees",],"15D_exceptions_by_date")
 put(result[result$assessment!="Supported",],"15D_qualifications")
 put(data.frame(scenario=c("main","strict","relaxed"),do.call(rbind,lapply(W[c("class","strict","relaxed")],function(x)
    as.numeric(table(factor(x,levels=c("Clear","Intermediate","Cloudy")))))),row.names=NULL) |> setNames(c("rule","clear","intermediate","cloudy")),"15C_weather_rules")
 # E. Retain the difference between correlations, timing windows and possible mechanisms.
 put(A,"15E_daily_associations");put(F,"15E_four_stand_context")
 lagrows <- L[L$lag_minutes>=0 & ((L$x=="surface_C"&L$y=="soil_C")|(L$x=="air_C"&L$y=="soil_C")|(L$x=="lux"&L$y%in%c("air_C","surface_C","RH_pct","VPD_kPa"))),]
 lag <- rows(split(lagrows,lagrows[c("plot","subset","x","y")],drop=TRUE),function(g){
   j <- if(g$y[1]=="RH_pct")which.min(g$adjusted_rho) else which.max(g$adjusted_rho)
   g[j,]
 })
 put(lag,"15E_nonnegative_alignment")
 put(read("14D_Dec09"),"15E_secondary_wetting")
 put(read("13C_wetting"),"15E_wetting_event")
 put(read("14E_canopy"),"15E_canopy_review")
 mechanisms <- data.frame(path=c("Light and RH","Light and VPD","Surface to soil","Moisture event","Litter and soil range","Canopy and light"),
   observation=c("Brighter days had lower RH in all stands","Brighter days had higher VPD in all stands","Strongest adjusted alignment at 2-3 h across stands",
    "All 12 sensors rose between 16 and 17 CET on Dec 9","Thicker plot litter coincided with smaller soil ranges","Sky fraction and measured light rankings align better without Dec 5"),
   alternative=c("Shared weather conditions and temperature","VPD includes both RH and temperature","Smooth autocorrelated series and shared forcing",
    "Station report time differs from local throughfall","Texture, moisture, depth and stand differences","Solar direction, aspect and image processing"),
   scope=c("13 days per stand","13 days per stand","Tested shifts only","One episode, raw counts","Four stands","One photograph per stand, SC identity pending"))
 put(mechanisms,"15E_mechanisms")
 # F. Graphs. No score, vote count or re-testing.
 ink <- "#193448"; teal <- "#006D68"; rust <- "#B44827"; navy <- "#3357A3"
 colors <- c(Supported=teal,Partial="#996200",Mixed="#665895",Opposite=rust,Unresolved="#576570")
 fmt <- function(y)ifelse(is.finite(y),sprintf("%+.3g",y),"-")
 draw <- function(name,h,fun){
   png(file.path(out,paste0(name,".png")),width=1900,height=h,res=155)
   on.exit(dev.off());par(fg=ink,col.axis=ink,col.main=ink,col.lab=ink,bty="l",family="sans")
   fun()
 }
 headfig <- function(a,b){
  mtext(a,outer=TRUE,side=3,line=1.85,font=2,cex=1.27,adj=0,col=ink)
  mtext(b,outer=TRUE,side=3,line=.25,cex=.83,adj=0,col=ink)
 }
 labels <- c("Light","Air maximum","Surface maximum","Soil maximum","Air range","Surface range","Soil range","Mean RH","Light","Air range","Surface range","Soil range")
 y <- result[result$kind=="daily",]; stopifnot(nrow(y)==length(labels))
 labs <- paste(y$id,labels); pos <- rev(seq_len(nrow(y)))
 draw("15F1_evidence",1700,function(){
  par(mar=c(1,1,1,1),oma=c(.5,1,4,1))
  plot.new();plot.window(xlim=c(0,100),ylim=c(0,24),xaxs="i",yaxs="i")
  headfig("01   Evidence by prediction","Observed S - N for H1 and C - D for H2. H1m and H1n show rank margins. Agreement counts refer to matched days.")
  text(c(1,8,50,65,81),23.25,c("ID","Prediction","Estimate","Agree / days","Assessment"),adj=0,font=2,col=ink)
  for(i in 1:nrow(result)){
    z <- result[i,];j <- 23-i
    rect(0,j-.46,99,j+.46,col=if(i%%2)"#EFF4F6" else "#F9FAFB",border=NA)
    if(i==15)segments(0,j+.5,99,j+.5,col=ink)
    x <- if(is.finite(z$estimate))paste(fmt(z$estimate),z$unit) else "-"
    agree <- if(is.na(z$agree))"-" else paste(z$agree,"/",z$n_days)
    text(c(1,8,50,65),j,c(z$id,z$prediction,x,agree),adj=0,cex=.89,col=ink)
    rect(79,j-.41,99,j+.41,col=colors[z$assessment],border=NA)
    text(89,j,z$assessment,col="white",font=2,cex=.88)
  }
 })
 draw("15F2_aligned_effects",1200,function(){
  par(mar=c(4,12,1,2),oma=c(.8,1,4,1))
  lo <- pmin(y$block3_low*y$expected,y$block3_high*y$expected)/y$SD
  hi <- pmax(y$block3_low*y$expected,y$block3_high*y$expected)/y$SD
  plot(y$aligned_dz,pos,xlim=range(lo,hi)+c(-.35,.35),ylim=c(.5,12.5),yaxt="n",type="n",ylab="",xlab="Opposite direction     <     Aligned dz     >     Predicted direction")
  abline(h=pos,col="#E2E9EC");abline(v=0,lty=2);abline(h=4.5,col=ink)
  axis(2,pos,labs,las=1,tick=FALSE,cex.axis=.82)
  segments(lo,pos,hi,pos,lwd=2,col="#748895")
  points(y$aligned_dz,pos,pch=19,col=ifelse(y$aligned_dz>0,teal,rust),cex=1.5)
  headfig("02   Direction and consistency","Mean daily contrast / observed SD, oriented to the prediction. Bars show exploratory 3-day block percentiles divided by fixed SD.")
 })
 draw("15F3_event_sensitivity",1300,function(){
  par(mar=c(2,1,1,1),oma=c(.5,1,4,1))
  plot.new();plot.window(xlim=c(0,100),ylim=c(0,14),xaxs="i",yaxs="i")
  headfig("03   How weather events change the contrasts","Original signs. Teal agrees with the prediction, rust is opposite. Each row has its own units. Dates are in December.")
  text(1,13.4,"Metric",font=2,adj=0)
  text(c(40,56,72,88),13.4,c("All 13","No 5th","No 8-9th","Neither"),font=2)
  for(i in seq_len(nrow(y))){
   text(1,pos[i],paste0(labs[i]," (",y$unit[i],")"),adj=0,cex=.86)
   z <- as.numeric(unlist(y[i,c("estimate","no05","no08_09","neither")]))
   for(j in 1:4){
    x <- 24+16*j
    rect(x-7.7,pos[i]-.46,x+7.7,pos[i]+.46,col=if(z[j]*y$expected[i]>0)teal else if(z[j]==0)"#657583" else rust,border=NA)
    text(x,pos[i],fmt(z[j]),col="white",font=2)
   }
  }
  segments(0,4.5,96,4.5)
 })
 heights <- c("air2m","air1m","air15cm","surface","soil6cm")
 depth <- c("2 m | Pendant","1 m | Pro v2","15 cm | TOMST","Surface","-6 cm | TOMST")
 vertical <- rows(c("_max_C","_range_K"),function(s)rows(overall,function(k){
   z <- daily[daily$contrast==k,]; z <- z[match(paste0(heights,s),z$metric),]
   data.frame(level=depth,z[c("metric","contrast","average","no05","no08_09","neither","positive","negative","ties")])
 }))
 put(vertical,"15F4_vertical_values")
 draw("15F4_vertical",1280,function(){
  par(mfrow=c(2,2),mar=c(3,8.5,2.1,1),oma=c(1,1,4,1))
  for(s in c("_max_C","_range_K"))for(k in overall){
   z <- vertical[vertical$contrast==k & endsWith(vertical$metric,s),]
   r <- range(c(0,z$average,z$no05))
   plot(z$average,5:1,xlim=r+c(-1,1)*diff(r)*.12,ylim=c(.7,5.4),xlab="",ylab="",yaxt="n",type="n",
    main=paste(if(k==overall[1])"S - N" else "C - D",if(s=="_max_C")" | daily max (C)" else " | daily range (K)"))
   abline(h=1:5,col="#E3ECEF");abline(v=0,lty=3);axis(2,5:1,depth,tick=FALSE,las=1,cex.axis=.85)
   lines(z$average,5:1,type="b",lwd=2,pch=16,col=teal)
   lines(z$no05,5:1,type="b",lwd=2,pch=1,lty=2,col=rust)
  }
  headfig("04   Temperature by measurement level","Teal = all days. Dashed rust = excluding Dec 5. Original signs. Vertical spacing is schematic. Sensors and exposures differ by height.")
 })
 # G-H. Stand-specific interpretation and discussion.
 put(result[c("id","hypothesis","prediction","contrast","expected","estimate","unit","basis","agree","oppose","ties","observed","assessment","reason")],"15H_assessment")
 notes <- c("Stage 15 | Goettingen winter monitoring | 27 November - 9 December 2026",
 "H1. Southern stands were brighter on 12 of 13 days, and maximum soil temperature was higher on all 13. The mean air range contrast fell from 0.221 K to 0.025 K without Dec 5. Daily surface and soil ranges did not generally follow the predicted southern increase.",
 "H2. Coniferous stands received less light, and the 15 cm air range was smaller on both slopes. At 1 m the northern comparison reversed slightly. The soil range was 0.111 K larger on average in conifers, opposite to the prediction on every date.",
 "Interaction. The absolute daily forest gap in light was larger in the south on 12 dates (mean difference +596 lux). Averaging stand values before taking gaps gives -70 lux. The SC light event reversed forest ordering on Dec 5. Maximum soil temperature gaps were larger in the north on all dates.",
 "Mechanisms. Across dates, light tracked lower RH and higher VPD. VPD contains RH and temperature. Adjusted surface and soil temperatures aligned most closely with soil 2-3 hours later. Autocorrelation and broad peaks preclude precise heat-transfer timing. Litter insulation is plausible, but only four stands were observed.",
 "Limits. One stand per combination. Days are repeated observations. No complete clear day. Pendant light was recorded at 2 m. Confirm S-C canopy identity and processing with Waleed. The O horizon has only 4, 2, 1, 1 recorded samples. Clarify remaining blanks. No photographic estimates were used. Resolve TOMST calibration before quantitative water content comparisons.")
 writeLines(notes,file.path(out,"15G_interpretation.txt"))
 writeLines(c("Open Stage15.html. The narrative and categories are explicit scientific judgements for the fixed, verified snapshot.",
 "Supported = observed descriptive agreement. Partial = limited coverage or event/subgroup dependence. Opposite = observed pattern reversed, subject to recorded limitations. Mixed = component directions differ, negligible average or fragile sign. Unresolved = inadequate evidence.",
 "No hypothesis votes, scores or new tests. The full-day RH and 1 m air outcomes are primary summaries here. Other heights, daytime RH and VPD are contextual. Each forest has equal weight.",
 "Within_1 and within_2: H1 uses S-N in conifers then deciduous. H2 uses C-D on north then south. Percent differences are percentage points. H1m = NC minus highest other O. H1n = lowest other O minus SD.",
 "The gap interaction uses |SD-SC| minus |ND-NC| per day. Signed uses (SD-SC)-(ND-NC), reversing the C-D order. Gaps of period means are separate. Do not compare unlike units.",
 "15C retains Stage 12 independent-date reference tests and Holm values only for audit. Serial dependence can invalidate conventional intervals and tests. The 2-4 day circular bootstrap summaries are exploratory, not stand-level confidence intervals.",
 "No sensor removal range for a single Pendant or unavailable pairs. Raw counts cannot compare water content between soils. Missing values are blank. All data remain local.",
 "Stage 14 alignment selects the strongest expected association among nonnegative shifts. Compare original full shifts for alternatives. Do not infer causation.",
 capture.output(sessionInfo())),file.path(out,"READ_ME.txt"))
 esc <- function(x)gsub(">","&gt;",gsub("<","&lt;",gsub("&","&amp;",x,fixed=TRUE),fixed=TRUE),fixed=TRUE)
 tab <- function(x){
   vals <- lapply(x,function(v)if(is.numeric(v))ifelse(is.finite(v),sprintf("%.4g",v),"&mdash;") else esc(v))
   c("<div><table><thead><tr>",paste0("<th>",names(x),"</th>",collapse=""),"</tr></thead><tbody>",
    vapply(seq_len(nrow(x)),function(i)paste0("<tr>",paste0("<td>",vapply(vals,function(v)v[i],character(1)),"</td>",collapse=""),"</tr>"),character(1)),"</tbody></table></div>")
 }
 blocks <- c('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Stage 15 | Evidence</title>',
 '<style>body{background:#edf4f3;color:#193448;font:17px/1.5 system-ui;margin:auto;max-width:1120px;padding:3%}section,details{padding:18px;background:white;margin:20px 0;border-radius:12px}summary{cursor:pointer;font-weight:bold}img{width:100%}div{overflow:auto}td,th{padding:8px;text-align:left}th{background:#193448;color:white}tr:nth-child(even){background:#eff6f5}table{border-collapse:collapse;font-size:15px}p{max-width:88ch}a{color:#006D68}</style>',
 '<h1>G&ouml;ttingen | Winter microclimate</h1><p>27 November &ndash; 9 December 2026 &middot; 4 stands &middot; 13 days</p>',
 '<section><h2>H1 and H2 are partly supported in the monitored stands</h2>',paste0("<p>",esc(notes[2:3]),"</p>"),
 '<p>Both hypotheses contain several predictions. The assessments are descriptive judgements. No single score or general forest-level test is warranted.</p></section>',
 '<img alt="Evidence overview" src="15F1_evidence.png">')
 for(k in c("H1","H2")) blocks <- c(blocks,paste0("<details open><summary>",k," &middot; Evidence and exceptions</summary>"),
  tab(result[result$hypothesis==k,c("id","prediction","estimate","unit","basis","assessment","reason")]),"</details>")
 blocks <- c(blocks,'<section><h2>Robustness</h2><img src="15F2_aligned_effects.png" alt="Aligned daily effects"><img src="15F3_event_sensitivity.png" alt="Omission comparisons"><img src="15F4_vertical.png" alt="Temperature by height"></section>',
 '<section><h2>Does the forest gap increase in the south?</h2>',paste0("<p>",esc(notes[4]),"</p>"),
 '<p>Daily gap = |SD - SC| minus |ND - NC|. The signed column instead uses (SD - SC) minus (ND - NC).</p>',
 tab(interactions[interactions$metric%in%unique(c(y$metric,"RH_day_pct","air15cm_range_K")),c("metric","unit","mean","positive","negative","ties","no_05","signed_mean","gap_of_period_means")]),"</section>",
 '<section><h2>Environmental relationships</h2>',paste0("<p>",esc(notes[5]),"</p>"),tab(mechanisms),paste0("<p>",esc(notes[6]),"</p></section>"),
 '<a href="15B_evidence_matrix.csv">Full evidence matrix</a> | <a href="15C_daily_robustness.csv">Robustness checks</a> | <a href="READ_ME.txt">Methods and scope</a>')
 writeLines(blocks,file.path(out,"Stage15.html"))
 message("Saved to ",out)
 if(interactive() && .Platform$OS.type=="windows")shell.exec(normalizePath(out))
 invisible(list(folder=out,evidence=result,interaction=interactions,robustness=daily))
}
stage15_results <- stage15(tryCatch(dirname(normalizePath(sys.frame(1)$ofile)),error=function(e)getwd()))
