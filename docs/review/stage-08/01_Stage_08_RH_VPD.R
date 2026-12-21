review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 8 | HOBO Pro v2, 1 m | Open group4.Rproj and source this file.
# Base R. No packages, internet or previous analysis objects needed.
stage8 <- function() {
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
  root <- Sys.getenv("STAGE8_EXPORT",unset=file.path(review_home,"Stage_08_RH_VPD"))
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
  plotlines <- function(xx,y,ticks,lab,title,yl,cols,keys,xl,lim=range(y),dots=FALSE){
    matplot(xx,y,type="n",xaxt="n",xlab=xl,ylab=yl,main=title,ylim=lim)
    axis(1,ticks,lab,cex.axis=.82)
    matlines(xx,y,type=if(dots)"o" else "l",pch=16,cex=.65,lwd=2,col=cols,lty=1)
    legend("top",inset=c(0,-.106),xpd=NA,bty="n",legend=keys,horiz=TRUE,col=cols,lwd=2,cex=.8)
  }
  stats <- function(y) data.frame(mean_value=colMeans(y),min_value=apply(y,2,min),
    max_value=apply(y,2,max),amplitude=apply(y,2,function(z) diff(range(z))),temporal_SD=apply(y,2,sd))
  sensor <- plots <- curves <- averages <- dispersions <- list()
  for(i in 1:2){
    y <- values[[i]]
    varname <- names(values)[i]
    a <- sapply(idx,function(k) rowMeans(y[,k]))
    s <- sapply(idx,function(k) apply(y[,k],1,sd))
    averages[[i]] <- a
    dispersions[[i]] <- s
    sensor[[i]] <- bind(lapply(dates,function(d) data.frame(variable=varname,date=d,meta,stats(y[days[[d]],]))))
    plots[[i]] <- bind(lapply(dates,function(d){
      j <- days[[d]]
      data.frame(variable=varname,date=d,plot=P,stats(a[j,]),mean_spatial_SD=colMeans(s[j,]))
    }))
    curves[[i]] <- bind(lapply(1:4,function(k){
      z <- sapply(days,function(j) a[j,k])
      data.frame(variable=varname,plot=P[k],time_CET=substr(st[days[[1]]],12,16),
        mean_value=rowMeans(z),between_day_SD=apply(z,1,sd),n_days=ncol(z))
    }))
    ticks <- which(substr(st,12,16)=="00:00")
    figure(paste0("0",i+2,"_",varname,"_sensors"),c(2,2),function(){
      for(k in 1:4) plotlines(seq_along(st),y[,idx[[k]]],ticks,format(grid[ticks],"%d %b",tz=tz),
        paste(P[k]," | HOBO Pro v2 at 1 m"),units[i],colors[1:3],paste("Rep",1:3),"Local date (CET)",range(y))
    })
  }
  savecsv(bind(sensor),"05_daily_sensors")
  daily <- bind(plots)
  savecsv(daily,"06_daily_plots")
  savecsv(bind(curves),"07_diurnal")
  savecsv(bind(lapply(1:4,function(k) data.frame(CET=st,plot=P[k],RH_pct=averages[[1]][,k],
    RH_SD_pp=dispersions[[1]][,k],VPD_kPa=averages[[2]][,k],VPD_SD_kPa=dispersions[[2]][,k]))),"08_plot_15min")
  figure("09_full_period",c(2,1),function(){
    for(i in 1:2) plotlines(seq_along(st),averages[[i]],ticks,format(grid[ticks],"%d %b",tz=tz),
      "Plot means | Three sensors per plot",units[i],colors,P,"Local date (CET)")
  })
  figure("10_daily",c(2,2),function(){
    for(i in 1:2) for(v in c("mean_value","amplitude")){
      z <- matrix(plots[[i]][[v]],ncol=4,byrow=TRUE)
      plotlines(1:13,z,1:13,labels,if(v=="amplitude")"Daily maximum minus minimum" else "Daily mean",
        if(i==1 && v=="amplitude")"RH range (percentage points)" else units[i],colors,P,"Complete day (CET)",dots=TRUE)
    }
  })
  figure("11_diurnal",c(2,1),function(){
    for(i in 1:2) plotlines((0:95)/4,matrix(curves[[i]]$mean_value,ncol=4),seq(0,22,2),sprintf("%02d:00",seq(0,22,2)),
      "Average daily cycle | 13 complete days",units[i],colors,P,"Local time (CET)")
  })
  # Days selected by across-plot mean VPD, not by precipitation or soil moisture.
  means <- rowMeans(matrix(plots[[2]]$mean_value,ncol=4,byrow=TRUE))
  pick <- c(which.min(means),which.max(means))
  selected <- data.frame(condition=c("Lowest mean VPD","Highest mean VPD"),date=dates[pick],VPD_kPa=means[pick],
    RH_pct=rowMeans(matrix(plots[[1]]$mean_value,ncol=4,byrow=TRUE))[pick])
  savecsv(selected,"12_selected_days")
  figure("13_low_high_VPD",c(2,2),function(){
    for(i in 1:2) for(k in 1:2) plotlines((0:95)/4,averages[[i]][days[[pick[k]]],],seq(0,22,2),seq(0,22,2),
      paste(selected$condition[k],"|",selected$date[k]),units[i],colors,P,"Hour (CET)",range(averages[[i]][unlist(days[pick]),]))
  })
  writeLines(c("Stage 8 | HOBO Pro v2 air at 1 m. RH in percent, RH differences in percentage points, VPD in kPa.",
    "VPD = 0.6108 exp(17.27 T/(237.3 + T)) (1 - RH/100) using paired 15-minute readings before averaging.",
    "FAO-56 chapter 3 https://www.fao.org/4/x0490e/x0490e07.htm",
    "Liquid-water convention at all temperatures. Near saturation small differences require caution.",
    "Full series includes partial days. Daily and typical cycles use 13 complete days of 96 readings each.",
    "Daily plot range uses the plot mean series. Spatial SD is across sensors, temporal SD across readings.",
    "Diurnal table SD is across days at the same clock time. Extreme days are illustrative only.",
    "VPD measures atmospheric demand, not actual water loss. Four plots, one per combination.",
    "Final reminder: review TOMST calibration with the team before considering VWC. Keep soil moisture in raw counts."),
    file.path(out,"README.txt"))
  print(selected)
  message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,selected=selected,daily=daily))
}
stage8_results <- stage8()
