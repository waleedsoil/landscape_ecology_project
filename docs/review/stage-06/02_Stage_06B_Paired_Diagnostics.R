review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Open this file in RStudio and click Source. No repository files are written.
# Uses the most recent local Stage 04 and 06 folders. Inputs are recorded below.
stage6b <- function() {
  base <- file.path(review_home)
  latest <- function(folder,filename) {
    dirs <- sort(list.dirs(file.path(base,folder),recursive=FALSE,full.names=TRUE))
    dirs <- dirs[grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}$",basename(dirs))]
    if (!length(dirs)) stop("Missing local run for ",folder)
    path <- file.path(tail(dirs,1),filename)
    if (!file.exists(path)) stop("Missing input: ",path)
    path
  }
  inputs <- c(latest("Stage_04_Daily_Temperature","02_plot_days.csv"),
              latest("Stage_06_Thermal_Buffering","02_daily_attenuation.csv"))
  x <- read.csv(inputs[1])
  b <- read.csv(inputs[2])
  dates <- as.character(seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day"))
  plots <- c("N-C","N-D","S-C","S-D")
  ids <- c("t_1m","t_air15","t_surface","t_soil","t_2m")
  heights <- c("Air +1 m","Air +15 cm","Near surface +2 cm","Soil -6 cm","Pendant +2 m")
  seg <- c("1 m to 15 cm","15 cm to 2 cm","2 cm to soil","1 m to soil")
  stopifnot(nrow(x)==260,nrow(b)==208,all(x$n_sensors==ifelse(x$variable=="t_2m",1,3)))
  # Put the four stands on the same row for each of the 13 dates.
  align <- function(df,field) {
    key <- paste(df$date,df$plot)
    wanted <- as.vector(outer(dates,plots,paste))
    stopifnot(length(key)==52,!anyDuplicated(key),setequal(key,wanted))
    v <- df[[field]][match(wanted,key)]
    stopifnot(length(v)==52,all(is.finite(v)))
    matrix(v,13,4,dimnames=list(dates,plots))
  }
  items <- list()
  add <- function(label,unit,v) {
    nc <- v[,1]; nd <- v[,2]; sc <- v[,3]; sd <- v[,4]
    d <- cbind(Aspect=((sc-nc)+(sd-nd))/2,Forest=((nc-nd)+(sc-sd))/2,
               Interaction=(sd-nd)-(sc-nc),South_North_C=sc-nc,South_North_D=sd-nd,
               Conifer_Deciduous_N=nc-nd,Conifer_Deciduous_S=sc-sd)
    d[abs(d)<1e-9] <- 0
    items[[length(items)+1]] <<- list(label=label,unit=unit,d=d,v=v)
  }
  fields <- c("mean_C_avg","max_C_avg","min_C_avg","range_K_avg","below_zero_h_avg")
  names4 <- c("Daily mean","Daily maximum","Daily minimum","Daily range","Time below zero")
  ranges <- list()
  for(i in 1:5) {
    z <- x[x$variable==ids[i],]
    ranges[[i]] <- align(z,fields[4])
    for(j in 1:5) add(paste(heights[i],names4[j],sep=" | "),
                      if(j==5) "hours" else "deg C",align(z,fields[j]))
  }
  # All current daily reference amplitudes pass the Stage 6 denominator guard.
  for(i in 1:4) {
    z <- b[b$segment==seg[i],]
    u <- ranges[[c(1,2,3,1)[i]]]; l <- ranges[[c(2,3,4,4)[i]]]
    a <- align(z,"attenuation_K"); pct <- align(z,"buffering_pct")
    stopifnot(all(u>=0.5),max(abs(align(z,"upper_K")-u))<1e-7,
              max(abs(align(z,"lower_K")-l))<1e-7,
              max(abs(a-(u-l)))<1e-7,max(abs(pct-100*(u-l)/u))<1e-7)
    add(paste(seg[i],"Attenuation",sep=" | "),"deg C",a)
    add(paste(seg[i],"Buffering",sep=" | "),"percentage points",pct)
  }
  out <- file.path(Sys.getenv("STAGE6B_EXPORT",unset=file.path(base,"Stage_06B_Paired_Diagnostics")),
                   format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE)) stop("Cannot create new folder")
  save_csv <- function(d,file) write.csv(d,file.path(out,file),row.names=FALSE,na="")
  ac <- function(y) if(diff(range(y))<1e-9) rep(NA_real_,6) else
    as.numeric(acf(y,lag.max=6,plot=FALSE)$acf)[-1]
  daily <- stats <- omit <- list()
  for(item in items) {
    daily[[item$label]] <- data.frame(measure=item$label,unit=item$unit,date=dates,
                                       item$v,item$d,check.names=FALSE)
    for(k in colnames(item$d)) {
      y <- item$d[,k]
      key <- data.frame(measure=item$label,unit=item$unit,contrast=k)
      loo <- (sum(y)-y)/12
      shift <- loo-mean(y)
      omit[[length(omit)+1]] <- data.frame(key,omitted_date=dates,mean_remaining=loo,change=shift)
      constant <- diff(range(y))<1e-9
      sw <- if(constant) c(NA_real_,NA_real_) else {
        s <- shapiro.test(y); c(unname(s$statistic),s$p.value)
      }
      stats[[length(stats)+1]] <- data.frame(key,n_days=length(y),mean_difference=mean(y),
        sd_between_days=sd(y),median_difference=median(y),q25=unname(quantile(y,.25)),
        q75=unname(quantile(y,.75)),IQR=IQR(y),minimum=min(y),maximum=max(y),
        positive=sum(y>0),zero=sum(y==0),negative=sum(y<0),distinct_values=length(unique(y)),
        shapiro_W=sw[1],shapiro_p_diagnostic=sw[2],lag1_acf=ac(y)[1],
        most_influential_dates=if(constant) NA_character_ else
          paste(dates[abs(abs(shift)-max(abs(shift)))<1e-9],collapse=" / "),
        mean_without_Dec05=loo[dates=="2026-12-05"],lowest_12day_mean=min(loo),
        highest_12day_mean=max(loo),diagnostic=if(constant) "constant" else
          if(anyDuplicated(y)>0) "ties present" else "exploratory")
    }
  }
  a <- do.call(rbind,daily); s <- do.call(rbind,stats); o <- do.call(rbind,omit)
  stopifnot(nrow(a)==429,nrow(s)==231,nrow(o)==3003,all(s$positive+s$zero+s$negative==13))
  save_csv(a,"01_daily_paired_differences.csv")
  save_csv(s,"02_statistics_and_diagnostics.csv")
  save_csv(o,"03_leave_one_day_out.csv")
  choices <- c(4,16,19,33)
  focus <- s[s$measure %in% vapply(items[choices],function(i)i$label,"") &
               s$contrast %in% c("Aspect","Forest","Interaction"),]
  save_csv(focus,"04_key_comparisons.csv")
  writeLines(c("Inputs",basename(inputs),"",
    "Aspect = south minus north, averaged equally across forests.",
    "Forest = coniferous minus deciduous, averaged equally across aspects.",
    "Interaction = (S-D minus N-D) minus (S-C minus N-C).",
    "SD is across the 13 daily differences. It is not a standard error.",
    "Each omitted date is a sensitivity check. All days remain in the primary mean.",
    "Temperature differences in deg C are numerically identical to K differences.",
    "Shapiro-Wilk assesses distribution shape only. Constant series have blank diagnostics.",
    "Autocorrelation is exploratory with 13 consecutive dates. Ties and dependence limit interpretation.",
    "One stand per combination. No landscape significance tests or confidence intervals.",
    "Pendant is supplementary. Peak lags are unresolved and excluded."),file.path(out,"READ_ME.txt"))
  ink <- c("#12685B","#92441A","#494379")
  date_axis <- function() axis(1,at=seq(1,13,2),labels=format(as.Date(dates)[seq(1,13,2)],"%d %b"),cex.axis=.82)
  draw <- function(y,title,unit,col) {
    plot(1:13,y,type="o",pch=16,xaxt="n",xlab="",ylab=unit,main=title,col=col,
         ylim=range(c(0,y))+c(-1,1)*max(.001,diff(range(c(0,y)))*.1),las=1)
    date_axis(); abline(h=0,col="grey50"); abline(h=mean(y),col=col,lty=2)
    points(9,y[9],pch=21,bg="#F8AD31",cex=1.5)
  }
  overview <- function() {
    old <- par(mfrow=c(2,2),mar=c(3,5,3,1),oma=c(2,0,3,0))
    on.exit(par(old))
    for(j in seq_along(choices)) {
      item <- items[[choices[j]]]; k <- c(1,1,2,2)[j]
      draw(item$d[,k],paste(item$label,c("S - N","C - D")[k],sep="  /  "),item$unit,ink[k])
    }
    mtext("Daily differences across the four monitored stands",outer=TRUE,side=3,font=2,cex=1.2)
    mtext("Orange = 5 Dec   |   Dashed = 13-day mean   |   S - N: south minus north   |   C - D: coniferous minus deciduous",outer=TRUE,side=1)
  }
  png(file.path(out,"05_key_contrasts.png"),width=3600,height=2250,res=250)
  tryCatch(overview(),finally=dev.off())
  pdf(file.path(out,"06_distribution_checks.pdf"),width=16,height=10)
  tryCatch({
    par(mfrow=c(3,4),mar=c(3.3,4,2.7,1),oma=c(2,0,3,0))
    for(item in items) {
      for(k in 1:3) {
        y <- item$d[,k]; col <- ink[k]
        draw(y,colnames(item$d)[k],item$unit,col)
        if(diff(range(y))<1e-9) {
          for(h in 1:3) {plot.new();text(.5,.5,"Constant difference")}
        } else {
          hist(y,main="Daily distribution",col=col,xlab=item$unit,breaks="Sturges")
          qqnorm(y,main="Normal Q-Q",pch=16,col=col);qqline(y)
          plot(1:6,ac(y),type="h",lwd=4,col=col,ylim=c(-1,1),
               xlab="Lag (days)",ylab="Correlation",main="Autocorrelation");abline(h=0)
        }
      }
      mtext(paste(item$label," | 13 matched dates"),side=3,outer=TRUE,font=2,cex=1.4)
      mtext("Aspect = S - N   |   Forest = C - D   |   Interaction = (S-D minus N-D) minus (S-C minus N-C)   |   Orange = 5 Dec   |   Dashed = mean",
            outer=TRUE,side=1)
    }
  },finally=dev.off())
  if(interactive()) {overview();if(.Platform$OS.type=="windows") shell.exec(normalizePath(out))}
  message("Saved to ",out)
  invisible(list(daily=a,statistics=s,sensitivity=o,focus=focus,folder=out))
}
stage6b_results <- stage6b()
