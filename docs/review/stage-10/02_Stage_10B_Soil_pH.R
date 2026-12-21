review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 10B | Soil pH in distilled water. Open group4.Rproj, then source this file.
# Requires readxl. No changes to the repository or existing output folders.
stage10b <- function(){
  src <- "data/raw/soil/PH.xlsx"
  if(!file.exists(src)) stop("Open group4.Rproj and source from its project root.")
  if(!requireNamespace("readxl",quietly=TRUE)){
    lib <- file.path(Sys.getenv("USERPROFILE"),"AppData","Local","R","win-library",
                     paste(R.version$major,sub("[.].*","",R.version$minor),sep="."))
    if(dir.exists(lib)) .libPaths(c(lib,.libPaths()))
  }
  if(!requireNamespace("readxl",quietly=TRUE)) stop("Install readxl in this R version first.")
  raw <- readxl::read_excel(src,sheet="Sheet1")
  stopifnot(all(c("Sample ID","Depth (cm)","Soil pH") %in% names(raw)))
  P <- c("N-C","N-D","S-C","S-D")
  pal <- c("#006B60","#3366BB","#C5540B","#883F83")
  ids <- paste0(rep(gsub("-","",P),each=4),1:4)
  id <- toupper(trimws(raw[["Sample ID"]]))
  d <- as.numeric(raw[["Depth (cm)"]])
  ph <- as.numeric(raw[["Soil pH"]])
  key <- paste(id,d)
  expected <- paste(rep(ids,2),rep(c(5,15),each=16))
  if(length(key)!=32 || anyDuplicated(key) || !setequal(key,expected) || !all(is.finite(ph)&ph>=0&ph<=14))
    stop("Check IDs, depth codes, duplicates and missing or invalid pH. Expected 16 complete pairs.")
  ix <- match(expected,key)
  y <- matrix(ph[ix],16,2,dimnames=list(ids,c("upper","lower")))
  depth <- c("0-5 cm","5-15 cm")
  x <- data.frame(id=ids,plot=rep(P,each=4),replicate=rep(1:4,4),
      aspect=rep(c("North","South"),each=8),forest=rep(c("Coniferous","Deciduous"),each=4,times=2),
      upper=y[,1],lower=y[,2],delta=round(y[,2]-y[,1],10),row.names=NULL)
  x$direction <- ifelse(x$delta>0,"Higher at depth",ifelse(x$delta<0,"Lower at depth","Tie"))
  ref <- "output/tables/soil_ph.csv"
  check <- "Existing project table unavailable"
  if(file.exists(ref)){
    z <- read.csv(ref)
    rk <- paste(z$plot,z$replicate,z$depth)
    pos <- match(paste(x$plot,x$replicate,rep(depth,each=16)),rk)
    stopifnot(length(rk)==32,!anyDuplicated(rk),!anyNA(pos),all(abs(z$ph[pos]-c(y))<1e-8))
    check <- "All 32 measurements match the project pH table."
  }
  root <- Sys.getenv("STAGE10B_EXPORT",unset=file.path(review_home,"Stage_10B_Soil_pH"))
  out <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Cannot create new results directory.")
  savecsv <- function(z,n) write.csv(z,file.path(out,paste0(n,".csv")),row.names=FALSE)
  bind <- function(z) do.call(rbind,z)
  savecsv(x,"01_paired_samples")
  sets <- c(setNames(lapply(P,function(p) which(x$plot==p)),P),
    list(North=1:8,South=9:16,Coniferous=which(x$forest=="Coniferous"),
         Deciduous=which(x$forest=="Deciduous"),All=1:16))
  vars <- c("upper","lower","delta")
  titles <- c("0-5 cm","5-15 cm","Depth change (lower minus upper)")
  summaries <- bind(lapply(names(sets),function(g) bind(lapply(vars,function(v){
    a <- x[[v]][sets[[g]]]
    data.frame(group=g,metric=v,n=length(a),mean=mean(a),median=median(a),SD=sd(a),
      minimum=min(a),maximum=max(a),range_pH=diff(range(a)),IQR=IQR(a))
  }))))
  savecsv(summaries,"02_descriptive_statistics")
  # Conditional sign checks within plots only. Exclude exact ties at reported precision.
  # Independence of soil locations is an assumption, so treat p-values as exploratory.
  signs <- bind(lapply(P,function(g){
    a <- x$delta[sets[[g]]]; n <- sum(a!=0)
    data.frame(plot=g,mean_change=mean(a),median_change=median(a),higher=sum(a>0),lower=sum(a<0),
      tied=sum(a==0),n_nonzero=n,exact_two_sided_p=if(n) binom.test(sum(a>0),n,p=.5)$p.value else NA_real_)
  }))
  signs$holm_p <- p.adjust(signs$exact_two_sided_p,method="holm")
  savecsv(signs,"03_paired_depth_sign_checks")
  # Equal-weight contrasts of plot means. No sample-number pairing between plots.
  W <- rbind("S-C minus N-C"=c(-1,0,1,0),"S-D minus N-D"=c(0,-1,0,1),
    "N-C minus N-D"=c(1,-1,0,0),"S-C minus S-D"=c(0,0,1,-1),
    "South minus North"=c(-1,-1,1,1)/2,"Conifer minus deciduous"=c(1,-1,1,-1)/2,
    "Interaction (D - C)"=c(1,-1,-1,1))
  plotstats <- function(v,keep=1:16,fun=mean) sapply(P,function(p) fun(x[[v]][intersect(sets[[p]],keep)]))
  combos <- expand.grid(rep(list(1:4),4))
  names(combos) <- paste0("omit_",gsub("-","",P))
  results <- one <- multi <- list()
  for(v in vars){
    base <- c(W%*%plotstats(v))
    single <- t(sapply(1:16,function(i) c(W%*%plotstats(v,(1:16)[-i]))))
    alt <- t(sapply(1:256,function(i){
      rm_idx <- seq(0,12,4)+as.integer(unlist(combos[i,]))
      c(W%*%plotstats(v,(1:16)[-rm_idx]))
    }))
    colnames(single) <- colnames(alt) <- rownames(W)
    one[[v]] <- data.frame(metric=v,omit=ids,single,check.names=FALSE)
    multi[[v]] <- data.frame(metric=v,combos,alt,check.names=FALSE)
    results[[v]] <- data.frame(metric=v,contrast=rownames(W),estimate=base,
      contrast_of_plot_medians=c(W%*%plotstats(v,fun=median)),
      without_SC2=single[match("SC2",ids),],single_min=apply(single,2,min),single_max=apply(single,2,max),
      three_per_plot_min=apply(alt,2,min),three_per_plot_max=apply(alt,2,max),
      negative_of_256=colSums(alt< -1e-9),positive_of_256=colSums(alt>1e-9),ties_of_256=colSums(abs(alt)<=1e-9))
  }
  E <- bind(results)
  stopifnot(max(abs(results$lower$estimate-results$upper$estimate-results$delta$estimate))<1e-9)
  savecsv(E,"04_contrasts_and_sensitivity")
  savecsv(bind(one),"05_omit_one_location")
  savecsv(bind(multi),"06_omit_one_per_plot")
  # H2 predicts a negative conifer-minus-deciduous contrast, more negative at 0-5 cm.
  h2 <- data.frame(aspect=c("North","South","Equal-weight mean"),
    upper_C_minus_D=results$upper$estimate[c(3,4,6)],lower_C_minus_D=results$lower$estimate[c(3,4,6)])
  h2$upper_minus_lower <- h2$upper_C_minus_D-h2$lower_C_minus_D
  savecsv(h2,"07_H2_by_aspect")
  fig <- function(n,panels,draw){
    png(file.path(out,paste0(n,".png")),width=3200,height=2080,res=215)
    on.exit(dev.off())
    par(mfrow=panels,mar=c(4.5,5,4,1),las=1,mgp=c(2.9,.8,0),fg="#24394A")
    draw()
  }
  lim <- range(y)+c(-.11,.12)
  fig("A_paired_depths",c(2,2),function(){
    for(k in 1:4){
      ii <- sets[[k]]
      plot(0,type="n",xlim=c(.75,2.25),ylim=lim,xaxt="n",xlab="Depth",ylab="pH in water",main=P[k])
      axis(1,1:2,depth);abline(h=seq(7,8.2,.2),col="grey92")
      matlines(1:2,t(y[ii,]),type="o",lty=1:4,pch=15:18,col=pal[k],lwd=2)
      legend("bottom",ids[ii],lty=1:4,pch=15:18,col=pal[k],horiz=TRUE,bty="n",cex=.8)
    }
  })
  fig("B_plot_variation",c(1,2),function(){
    for(i in 1:2){
      mu <- colMeans(matrix(y[,i],4));ss <- apply(matrix(y[,i],4),2,sd)
      plot(1:4,mu,type="n",ylim=range(lim,mu-ss,mu+ss),xaxt="n",xlab="Plot",ylab="pH in water")
      title(titles[i],line=2);mtext("Coloured points = samples | Black = mean +/- 1 SD",3,line=.5,cex=.78)
      axis(1,1:4,P);abline(h=seq(7,8.2,.2),col="grey91")
      points(rep(1:4,each=4)+rep(c(-.21,-.10,.10,.21),4),y[,i],col=rep(pal,each=4),pch=16,cex=1.4)
      arrows(1:4,mu-ss,1:4,mu+ss,length=.07,angle=90,code=3,lwd=2)
      points(1:4,mu,pch=18,cex=1.7)
    }
  })
  fig("C_depth_changes",c(1,1),function(){
    barplot(x$delta,names.arg=ids,col=rep(pal,each=4),border=NA,ylab="Change in pH units",
      main="Paired depth difference | 5-15 cm minus 0-5 cm",ylim=range(0,x$delta)+c(-.08,.08))
    abline(h=0);mtext("Positive bars indicate higher pH in the deeper sample.",3,line=.4)
  })
  fig("D_interaction",c(1,2),function(){
    for(i in 1:2){
      u <- matrix(plotstats(vars[i]),2,byrow=TRUE)
      matplot(1:2,u,type="o",ylim=range(plotstats("upper"),plotstats("lower"))+c(-.07,.08),
        xlim=c(.9,2.1),col=pal[1:2],lty=1:2,pch=16:17,lwd=3,xaxt="n",xlab="Aspect",ylab="Mean pH in water",main=titles[i])
      axis(1,1:2,c("North","South"))
      legend("top",c("Coniferous","Deciduous"),col=pal[1:2],lty=1:2,pch=16:17,horiz=TRUE,bty="n",cex=.82)
    }
  })
  fig("E_sensitivity",c(3,1),function(){
    par(mar=c(3,13,3,1))
    for(i in 1:3){
      a <- results[[i]]; b <- 7:1
      plot(a$estimate,b,type="n",yaxt="n",ylab="",xlab="",xlim=range(0,E$three_per_plot_min,E$three_per_plot_max,E$single_min,E$single_max))
      title(titles[i],line=1.5)
      axis(2,b,a$contrast,cex.axis=.78,tick=FALSE);abline(v=0,lty=2,col="grey50")
      segments(a$three_per_plot_min,b,a$three_per_plot_max,b,lwd=6,col="#A3C9DB")
      segments(a$single_min,b,a$single_max,b,lwd=2,col="#B54F15")
      points(a$estimate,b,pch=16)
      mtext("pH units | Black dot: estimate    Orange: omit one location    Blue: omit one per plot",1,line=1.65,cex=.77)
    }
  })
  writeLines(c(check,"pH measured in distilled water. Upper = 0-5 cm, lower = 5-15 cm. Delta = lower minus upper.",
    "All summaries are arithmetic on the pH scale. Use pH units, not percent changes.",
    "SD describes sample variation. Points at different depths are paired only within the same location.",
    "Two-sided exact sign checks exclude ties. They assume independent non-tied locations within each plot.",
    "Exploratory only: even 4 of 4 changes in one direction gives p = 0.125. Holm adjustment covers four checks.",
    "One plot per aspect and forest combination. No population-level inference on forest, aspect or interaction.",
    "Interaction = (S-D minus N-D) minus (S-C minus N-C). Forest contrast is conifer minus deciduous.",
    "For H2 a negative forest contrast indicates lower pH under conifers. Inspect both aspects separately.",
    "Sensitivity checks omit both depths together, retaining equal plot weights. Table 06 lists omitted replicate numbers.",
    "Ranges are not confidence intervals. All observations, including SC2, remain in primary estimates.",
    "Final reminder: clarify TOMST calibration before reporting VWC."),file.path(out,"README.txt"))
  message(check);print(signs);print(h2);message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,pairs=x,summary=summaries,sign_checks=signs,contrasts=E,H2=h2))
}
stage10b_results <- stage10b()
