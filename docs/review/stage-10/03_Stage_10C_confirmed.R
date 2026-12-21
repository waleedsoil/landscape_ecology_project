review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 10C | Open group4.Rproj, then source this script. No repository writes.
stage10c <- function(){
  src <- "data/raw/soil/Horizon description.xlsx"
  if(!file.exists(src)) stop("Open group4.Rproj and source from the project root.")
  if(!requireNamespace("readxl",quietly=TRUE)){
    lib <- file.path(Sys.getenv("USERPROFILE"),"AppData","Local","R","win-library",
                     paste(R.version$major,sub("[.].*","",R.version$minor),sep="."))
    if(dir.exists(lib)) .libPaths(c(lib,.libPaths()))
  }
  if(!requireNamespace("readxl",quietly=TRUE)) stop("Install readxl in this R version first.")
  raw <- readxl::read_excel(src,sheet="Horizon description")
  stopifnot(identical(names(raw),c("site","replicate","litter","O-thickness","Average(litter+thickness)","observations")))
  names(raw) <- c("site","rep","litter_cm","O_cm","sheet","note")
  P <- c("N-C","N-D","S-C","S-D")
  pal <- c("#006B60","#3366BB","#C5540B","#883F83")
  # Fill down merged site identifiers only. Never fill a missing thickness.
  site <- trimws(raw$site)
  for(i in 2:length(site)) if(is.na(site[i]) || site[i]=="") site[i] <- site[i-1]
  plotid <- sub("^([NS])([CD])$","\\1-\\2",site)
  stopifnot(nrow(raw)==16,all(plotid %in% P),all(raw$rep %in% 1:4),
    !anyDuplicated(paste(plotid,raw$rep)))
  for(a in list(raw$litter_cm,raw$O_cm)){
    if(!is.numeric(a) || any(!is.na(a)&(!is.finite(a)|a<0))) stop("Review invalid thickness values.")
  }
  x <- data.frame(id=paste0(site,raw$rep),plot=plotid,replicate=raw$rep,
    litter_cm=raw$litter_cm,O_cm=raw$O_cm,field_note=raw$note)
  x <- x[order(match(x$plot,P),x$replicate),]
  rownames(x) <- NULL
  x$paired <- complete.cases(x[c("litter_cm","O_cm")])
  x$coverage <- ifelse(x$paired,"Both",ifelse(!is.na(x$litter_cm),"Litter only",ifelse(!is.na(x$O_cm),"O only","Neither")))
  check <- "Existing project table unavailable"
  ref <- "output/tables/soil_horizon.csv"
  if(file.exists(ref)){
    r <- read.csv(ref)
    j <- match(paste(x$plot,x$replicate),paste(r$plot,r$replicate))
    stopifnot(nrow(r)==16,!anyNA(j),isTRUE(all.equal(x$litter_cm,r$litter_cm[j])),
      isTRUE(all.equal(x$O_cm,r$o_cm[j])))
    check <- "All 16 locations and layer values, including blanks, match the project table."
  }
  root <- Sys.getenv("STAGE10C_EXPORT",unset=file.path(review_home,"Stage_10C_Litter_O"))
  out <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Cannot create new results folder.")
  savecsv <- function(z,n) write.csv(z,file.path(out,paste0(n,".csv")),row.names=FALSE,na="")
  bind <- function(z) do.call(rbind,z)
  M <- function(a) if(any(!is.na(a))) mean(a,na.rm=TRUE) else NA_real_
  savecsv(x,"01_location_records")
  # Field confirmation: litter and O were measured separately.
  audit <- data.frame(id=x$id,plot=x$plot,litter_cm=x$litter_cm,O_cm=x$O_cm,
    total_cm=x$litter_cm+x$O_cm)
  savecsv(audit[x$paired,],"02_complete_pairs")
  S <- bind(lapply(P,function(p){
    a <- x[x$plot==p,]
    val <- unique(na.omit(raw$sheet[plotid==p]))
    if(length(val)>1) stop("Check workbook summary entries.")
    data.frame(plot=p,n_litter=sum(!is.na(a$litter_cm)),n_O=sum(!is.na(a$O_cm)),n_pairs=sum(a$paired),
      neither=sum(a$coverage=="Neither"),mean_litter=M(a$litter_cm),mean_O=M(a$O_cm),
      sheet_value=if(length(val)) val else NA_real_,
      sum_separate_means=M(a$litter_cm)+M(a$O_cm),mean_paired_sums=M(a$litter_cm+a$O_cm))
  }))
  S$sheet_minus_separate <- S$sheet_value-S$sum_separate_means
  S$paired_minus_separate <- S$mean_paired_sums-S$sum_separate_means
  if(any(abs(S$sheet_minus_separate)>1e-7,na.rm=TRUE)) warning("Workbook summary differs from sum of component means.")
  savecsv(S,"03_coverage_and_sum_audit")
  vars <- c("litter_cm","O_cm")
  labels <- c("Litter","O-horizon")
  stats <- bind(lapply(vars,function(v) bind(lapply(P,function(p){
    y <- na.omit(x[[v]][x$plot==p]);n <- length(y)
    data.frame(layer=v,plot=p,n=n,missing=4-n,mean=M(y),median=median(y),SD=sd(y),
      minimum=if(n) min(y) else NA_real_,maximum=if(n) max(y) else NA_real_,
      IQR=if(n>1) IQR(y) else NA_real_)
  }))))
  savecsv(stats,"04_layer_statistics")
  W <- rbind("S-C minus N-C"=c(-1,0,1,0),"S-D minus N-D"=c(0,-1,0,1),
    "N-C minus N-D"=c(1,-1,0,0),"S-C minus S-D"=c(0,0,1,-1),
    "South minus North"=c(-1,-1,1,1)/2,"Conifer minus deciduous"=c(1,-1,1,-1)/2,
    "Interaction (D - C)"=c(1,-1,-1,1))
  # Ignore absent plots only when their contrast weight is zero.
  cn <- function(a) apply(W,1,function(w) sum(a[w!=0]*w[w!=0]))
  rng <- function(z,f) if(all(is.na(z))) NA_real_ else f(z,na.rm=TRUE)
  averages <- function(v,keep=1:16) sapply(P,function(p) M(x[[v]][intersect(which(x$plot==p),keep)]))
  combos <- expand.grid(rep(list(1:4),4));names(combos) <- paste0("omit_",gsub("-","",P))
  results <- one <- multi <- groups <- list()
  for(v in vars){
    base <- cn(averages(v))
    one_m <- t(sapply(1:16,function(i) cn(averages(v,(1:16)[-i]))))
    alt <- t(sapply(1:nrow(combos),function(i){
      rm_idx <- seq(0,12,4)+as.integer(unlist(combos[i,]))
      cn(averages(v,(1:16)[-rm_idx]))
    }))
    one[[v]] <- data.frame(layer=v,omit=x$id,measurement_present=!is.na(x[[v]]),one_m,check.names=FALSE)
    multi[[v]] <- data.frame(layer=v,combos,alt,check.names=FALSE)
    results[[v]] <- data.frame(layer=v,contrast=rownames(W),estimate_cm=base,
      median_contrast=cn(stats$median[stats$layer==v]),
      single_valid=colSums(!is.na(one_m)),single_min=apply(one_m,2,rng,f=min),single_max=apply(one_m,2,rng,f=max),
      valid_of_256=colSums(!is.na(alt)),unavailable=colSums(is.na(alt)),
      minimum=apply(alt,2,rng,f=min),maximum=apply(alt,2,rng,f=max),
      negative=colSums(alt< -1e-9,na.rm=TRUE),positive=colSums(alt>1e-9,na.rm=TRUE),
      tied=colSums(abs(alt)<=1e-9,na.rm=TRUE))
    groups[[v]] <- bind(lapply(list(North=1:2,South=3:4,Coniferous=c(1,3),Deciduous=c(2,4)),function(k){
      vals <- x[[v]][x$plot %in% P[k]]
      data.frame(layer=v,plots=paste(P[k],collapse=" + "),n=sum(!is.na(vals)),
        equal_plot_mean=mean(averages(v)[k]),pooled_sample_mean=M(vals))
    }))
  }
  E <- bind(results)
  savecsv(bind(groups),"05_equal_plot_vs_pooled")
  savecsv(E,"06_contrasts_and_sensitivity")
  savecsv(bind(one),"07_omit_one_location")
  savecsv(bind(multi),"08_omit_one_per_plot")
  # H1 asks about highest N-C and lowest S-D. H2 asks for greater O under conifers.
  H <- data.frame(prediction=c("H1 NC highest O","H1 SD lowest O","H2 C-D North","H2 C-D South","H2 C-D equal plot"),
    margin_cm=c(S$mean_O[1]-max(S$mean_O[-1]),min(S$mean_O[-4])-S$mean_O[4],cn(S$mean_O)[c(3,4,6)]))
  H$observed_direction <- ifelse(H$margin_cm>0,"agrees",ifelse(H$margin_cm<0,"opposite","tie"))
  savecsv(H,"09_H1_H2_descriptive_only")
  fig <- function(name,panels,draw){
    png(file.path(out,paste0(name,".png")),width=3200,height=2000,res=215)
    on.exit(dev.off())
    par(mfrow=panels,mar=c(4.5,5,4,1),mgp=c(2.9,.8,0),las=1)
    draw()
  }
  fig("A_coverage",c(1,1),function(){
    plot.new();plot.window(c(.45,4.55),c(.45,4.9),xaxs="i",yaxs="i")
    title("Recorded layer thickness by location (cm)",line=2)
    for(k in 1:4){
      text(k,4.67,paste("Sample",k),font=2)
      text(.43,5-k,P[k],pos=2,xpd=NA,font=2)
    }
    fmt <- function(y) ifelse(is.na(y),"missing",as.character(y))
    for(i in 1:16){
      a <- x$replicate[i];b <- 5-match(x$plot[i],P)
      rect(a-.47,b-.44,a+.47,b+.44,border=NA,col=if(x$paired[i])"#CBE9DE" else "#EFF1F5")
      text(a,b+.13,paste("Litter",fmt(x$litter_cm[i])))
      text(a,b-.13,paste("O layer",fmt(x$O_cm[i])))
    }
    mtext("Green cells have both measurements. Missing values are unknown.",1,line=1)
  })
  top <- max(x$litter_cm,x$O_cm,na.rm=TRUE)*1.3
  fig("B_layer_variation",c(1,2),function(){
    for(i in 1:2){
      b <- stats[stats$layer==vars[i],]
      plot(1:4,b$mean,type="n",xlim=c(.55,4.45),ylim=c(0,top),xaxt="n",xlab="Plot",ylab="Thickness (cm)")
      title(labels[i],line=2);mtext("Samples in colour | Black diamond = mean | Bars = +/- 1 SD",3,line=.6,cex=.75)
      axis(1,1:4,paste0(P," (n=",b$n,")"),cex.axis=.82);abline(h=seq(0,top,2),col="grey92")
      points(rep(1:4,each=4)+rep(c(-.24,-.11,.11,.24),4),x[[vars[i]]],col=rep(pal,each=4),pch=16,cex=1.5)
      k <- which(b$SD>0)
      if(length(k)) arrows(k,b$mean[k]-b$SD[k],k,b$mean[k]+b$SD[k],angle=90,length=.08,code=3,lwd=2)
      points(1:4,b$mean,pch=18,cex=1.8)
    }
  })
  fig("C_aspect_forest",c(1,2),function(){
    for(i in 1:2){
      u <- matrix(averages(vars[i]),2,byrow=TRUE)
      matplot(1:2,u,type="l",lty=1:2,col=pal[1:2],lwd=3,xlim=c(.8,2.2),ylim=c(0,top),xaxt="n",
        main=labels[i],xlab="Aspect",ylab="Mean thickness (cm)")
      axis(1,1:2,c("North","South"));legend("top",c("Coniferous","Deciduous"),col=pal[1:2],lty=1:2,lwd=2,horiz=TRUE,bty="n")
      nn <- matrix(stats$n[stats$layer==vars[i]],2,byrow=TRUE)
      for(j in 1:2){
        points(1:2,u[,j],pch=ifelse(nn[,j]==1,1,16),col=pal[j],cex=1.5)
        text(1:2,u[,j],paste0("n=",nn[,j]),pos=ifelse(u[,j]==apply(u,1,max),3,1),col=pal[j],cex=.85)
      }
      mtext("Open circle = one measurement",3,line=.3,cex=.8)
    }
  })
  fig("D_combined_thickness",c(1,1),function(){
    par(mar=c(5,5,5,1))
    plot(1:4,S$sum_separate_means,type="n",xlim=c(.55,4.45),ylim=c(0,21),xaxt="n",xlab="",ylab="Thickness (cm)")
    axis(1,1:4,paste0(P,"  (pairs: ",S$n_pairs,")"))
    title("Combined litter and O-horizon thickness",line=2.7)
    mtext("Measured totals require both layers at the same location",3,line=1.1)
    abline(h=seq(0,18,3),col="grey92")
    for(k in 1:4){
      z <- audit[audit$plot==P[k] & x$paired,]
      if(nrow(z)){
        points(rep(k-.16,nrow(z)),z$total_cm,col="#006B60",pch=16,cex=1.25)
        text(k-.16,z$total_cm,paste(z$id,z$total_cm),pos=2,cex=.8)
        points(k,S$mean_paired_sums[k],pch=18,cex=1.9)
        text(k,S$mean_paired_sums[k],S$mean_paired_sums[k],pos=3,font=2)
      } else text(k,5,"No complete pairs",col="#516171")
      points(k+.16,S$sum_separate_means[k],pch=1,col="#A44B0D",cex=1.6,lwd=2)
      text(k+.16,S$sum_separate_means[k],S$sum_separate_means[k],pos=4,col="#A44B0D")
    }
    legend("top",legend=c("Location total","Mean of paired totals","Sum of separate means"),pch=c(16,18,1),
      col=c("#006B60","black","#A44B0D"),horiz=TRUE,bty="n")
    mtext("The two summaries use different sets of locations where measurements are missing.",side=1,line=2.5)
  })
  fig("E_sensitivity",c(2,1),function(){
    par(mar=c(4,13,4,1))
    for(i in 1:2){
      a <- results[[vars[i]]]; b <- 7:1
      plot(a$estimate_cm,b,type="n",xlim=range(0,E$minimum,E$maximum,na.rm=TRUE),yaxt="n",ylab="",xlab="Difference (cm)")
      axis(2,b,paste0(a$contrast,"  [",a$valid_of_256,"]"),tick=FALSE,cex.axis=.77)
      abline(v=0,lty=2,col="grey50")
      segments(a$minimum,b,a$maximum,b,lwd=5,col="#81B9CB");points(a$estimate_cm,b,pch=16)
      title(labels[i],line=2)
      mtext("Black dot = estimate | Blue = range omitting one location per plot | Brackets = valid sets out of 256",3,line=.5,cex=.75)
    }
  })
  writeLines(c(check,"All measurements in cm. Blank cells are missing, never imputed as zero.",
    "Litter and O are primary separate outcomes. Field confirmation: the two layers were recorded separately.",
    "Only complete pairs have measured location totals. Workbook values are plot summaries, not extra samples.",
    "Separate means use all measured locations for each layer. Paired sums use locations with both values.",
    "SD and IQR unavailable for n=1. No estimate of spatial variability is possible from one observation.",
    "Primary contrasts weight plots equally, not by their available sample counts. Interaction = (S-D minus N-D) minus (S-C minus N-C).",
    "Omission tests remove whole locations including blanks. Missing required plot means invalidate a contrast.",
    "A zero-width range may reflect a single observed value. Valid sets can repeat the same observations.",
    "Ranges are not confidence intervals. No independent treatment replication or significance claims.",
    "Table 09 uses O alone. Positive margins agree with predictions. No ranking is definitive with sparse coverage.",
    "Thickness alone cannot establish decomposition rates. Check field records and photographs before final interpretation.",
    "Final reminder: clarify TOMST calibration before reporting VWC."),file.path(out,"README.txt"))
  message(check);print(S);print(H);message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,observations=x,summary=stats,coverage=S,contrasts=E,hypotheses=H))
}
stage10c_results <- stage10c()
