review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 10A | Soil texture by hand feel. Open group4.Rproj, then source this file.
# Reads the original workbook and logger IDs. Writes only to a new results directory.
stage10a <- function() {
  src <- "data/raw/soil/Texture.xlsx"
  logsrc <- "output/master/loggers_15min.csv"
  if(!all(file.exists(c(src,logsrc)))) stop("Open group4.Rproj and source the script from the project root.")
  if(!requireNamespace("readxl",quietly=TRUE)){
    lib <- file.path(Sys.getenv("USERPROFILE"),"AppData","Local","R","win-library",
                     paste(R.version$major,sub("[.].*","",R.version$minor),sep="."))
    if(dir.exists(lib)) .libPaths(c(lib,.libPaths()))
  }
  if(!requireNamespace("readxl",quietly=TRUE)) stop("Install readxl in this R version first.")
  raw <- readxl::read_excel(src,sheet="Sheet1",col_types="text")
  stopifnot(all(c("Sample ID","Soil texture") %in% names(raw)))
  plots <- c("N-C","N-D","S-C","S-D")
  classes <- c("Sandy clay loam","Sandy clay","Silty clay","Silty clay loam","Silt loam")
  cols <- c("#E9B354","#AE512F","#70558E","#4577A0","#218374")
  id <- toupper(trimws(raw[["Sample ID"]]))
  tex <- trimws(raw[["Soil texture"]])
  wanted <- paste0(rep(gsub("-","",plots),each=4),1:4)
  if(length(id)!=16 || anyDuplicated(id) || !setequal(id,wanted) || !all(tex %in% classes))
    stop("Review sample IDs and texture classes. Expected NC, ND, SC, SD with samples 1 through 4.")
  id_order <- match(wanted,id)
  x <- data.frame(sample_id=id[id_order],plot=rep(plots,each=4),replicate=rep(1:4,4),
      aspect=rep(c("North","South"),each=8),forest=rep(c("Coniferous","Deciduous"),each=4,times=2),
      texture=tex[id_order],stringsAsFactors=FALSE)
  # Field confirmation: 1-3 are colocated with the corresponding TOMST numbers.
  # Sample 4 is an extra soil sample. No depth or calibration is inferred.
  z <- read.csv(logsrc,colClasses=c(serial="character"))
  m <- unique(subset(z,instrument=="TOMST TMS-4",select=c(plot,replicate,serial)))
  key <- function(d) paste(d$plot,d$replicate,sep="_")
  stopifnot(nrow(m)==12,!anyNA(m),!anyDuplicated(m$serial),!anyDuplicated(key(m)),
    setequal(key(m),key(x[x$replicate<=3,])))
  x$TOMST_serial <- m$serial[match(key(x),key(m))]
  x$matched <- !is.na(x$TOMST_serial)
  stopifnot(all(x$matched==(x$replicate<=3)))
  reference <- "output/tables/soil_texture.csv"
  check <- "Existing project table unavailable"
  if(file.exists(reference)){
    ref <- read.csv(reference,stringsAsFactors=FALSE)
    if(anyDuplicated(key(ref)) || !setequal(key(ref),key(x)) ||
       !identical(x$texture,as.character(ref$texture[match(key(x),key(ref))])))
        stop("Project table disagrees with workbook. Review the sample IDs and texture labels.")
    check <- "All 16 classifications match the existing project table."
  }
  counts <- function(d,group,lev) {
    t <- table(factor(d[[group]],levels=lev),factor(d$texture,levels=classes))
    matrix(as.integer(t),length(lev),dimnames=list(lev,classes))
  }
  all4 <- counts(x,"plot",plots)
  sites <- counts(x[x$matched,],"plot",plots)
  aspect <- counts(x,"aspect",c("North","South"))
  forest <- counts(x,"forest",c("Coniferous","Deciduous"))
  total <- matrix(colSums(all4),nrow=1,dimnames=list("All samples",classes))
  long <- function(t,scope) {
    data.frame(scope=scope,group=rep(rownames(t),each=ncol(t)),texture=rep(classes,nrow(t)),
      count=c(t(t)),n=rep(rowSums(t),each=ncol(t)),sample_percent=c(t(100*t/rowSums(t))))
  }
  freq <- rbind(long(total,"Overall"),long(all4,"Plot"),long(aspect,"Aspect"),
    long(forest,"Forest"),long(sites,"TOMST locations"))
  # Count unordered pairs with different classes. These pairs are not independent.
  hetero <- function(t,scope){
    n <- rowSums(t)
    pairs <- choose(n,2)
    different <- pairs-rowSums(choose(t,2))
    data.frame(scope=scope,plot=rownames(t),n=n,distinct_classes=rowSums(t>0),
      most_frequent=apply(t,1,function(y) paste(classes[y==max(y)],collapse=" / ")),
      max_count=apply(t,1,max),different_pairs=different,total_pairs=pairs,
      different_percent=100*different/pairs)
  }
  variability <- rbind(hetero(all4,"All soil samples"),hetero(sites,"TOMST locations"))
  coverage <- data.frame(plot=plots,all_classes=rowSums(all4>0),matched_classes=rowSums(sites>0),
    sample4_texture=x$texture[!x$matched],only_at_sample4=sapply(1:4,function(i){
      a <- classes[all4[i,]>0 & sites[i,]==0]
      if(length(a)) paste(a,collapse=", ") else "None"
    }))
  # Signed differences in percentage of samples assigned to each class.
  W <- rbind("S-C minus N-C"=c(-1,0,1,0),"S-D minus N-D"=c(0,-1,0,1),
    "N-C minus N-D"=c(1,-1,0,0),"S-C minus S-D"=c(0,0,1,-1),
    "South minus North"=c(-1,-1,1,1)/2,"Conifer minus deciduous"=c(1,-1,1,-1)/2)
  pp <- W%*%(100*all4/rowSums(all4))
  stopifnot(all(rowSums(pp)==0),sum(all4)==16,sum(sites)==12,all(rowSums(all4)==4))
  root <- Sys.getenv("STAGE10A_EXPORT",unset=file.path(review_home,"Stage_10A_Soil_Texture"))
  out <- file.path(root,format(Sys.time(),"%Y-%m-%d_%H-%M-%S"))
  if(!dir.create(out,recursive=TRUE,showWarnings=FALSE)) stop("Cannot create new results folder.")
  savecsv <- function(d,nm) write.csv(d,file.path(out,paste0(nm,".csv")),row.names=FALSE,na="")
  savecsv(x,"01_all_samples")
  savecsv(x[x$matched,],"02_TOMST_locations")
  savecsv(freq,"03_class_frequencies")
  savecsv(variability,"04_within_plot_variation")
  savecsv(coverage,"05_sample4_check")
  savecsv(data.frame(contrast=rownames(pp),pp,check.names=FALSE),"06_class_differences_percentage_points")
  fig <- function(name,draw) {
    png(file.path(out,paste0(name,".png")),width=3000,height=1800,res=215)
    on.exit(dev.off())
    par(mar=c(4.5,6,5,2),las=1,fg="#203647",col.axis="#203647",col.main="#203647")
    draw()
  }
  fig("A_sample_classes",function(){
    plot.new();plot.window(c(.45,4.55),c(.45,4.8),xaxs="i",yaxs="i")
    title("Hand-feel soil texture at each sampling location",line=2)
    for(i in 1:4){
      text(i,4.58,if(i<4) paste("TOMST",i) else "Soil only (4)",font=2)
      text(.43,5-i,plots[i],pos=2,xpd=NA,font=2)
    }
    for(i in 1:16){
      a <- x$replicate[i]; b <- 5-match(x$plot[i],plots);k <- match(x$texture[i],classes)
      rect(a-.48,b-.44,a+.48,b+.44,col=cols[k],border=NA)
      ink <- if(k==1)"#222222" else "white"
      text(a,b+.11,x$texture[i],font=2,col=ink,cex=1.04)
      text(a,b-.16,x$sample_id[i],col=ink,cex=.85)
    }
    mtext("Rows identify plots. Column order follows the field IDs and does not indicate distance.",1,line=1)
  })
  bars <- function(t,main,subtitle){
    par(mar=c(6,8,5,2))
    u <- 100*t/rowSums(t)
    y <- barplot(t(u[nrow(u):1,,drop=FALSE]),horiz=TRUE,axes=FALSE,xlim=c(0,100),
      col=cols,border="white",space=.45,cex.names=1)
    axis(1,seq(0,100,25),paste0(seq(0,100,25),"%"),tick=FALSE)
    for(i in 1:nrow(t)){
      a <- nrow(t)+1-i;mid <- cumsum(u[a,])-u[a,]/2
      for(k in which(t[a,]>0)) text(mid[k],y[i],paste0(t[a,k],"/",sum(t[a,])),
        col=if(k==1)"#222222" else "white",font=2)
    }
    title(main,line=2.3);mtext(subtitle,side=3,line=.6)
    legend("bottom",legend=classes,fill=cols,border=NA,bty="n",horiz=TRUE,inset=c(0,-.19),xpd=NA,cex=.85)
  }
  fig("B_plot_frequencies",function() bars(all4,"Texture classes by plot","Each segment shows a count out of four soil samples."))
  fig("C_aspect_forest",function() bars(rbind(aspect,forest),"Texture classes by aspect and forest type",
    "Each sample appears once in the aspect comparison and once in the forest comparison."))
  fig("D_sample_coverage",function(){
    par(mfrow=c(1,2),mar=c(5,5,5,1),oma=c(2,0,2,0))
    for(k in 1:2){
      y <- if(k==1) variability$distinct_classes else variability$different_percent
      v <- matrix(y,2,byrow=TRUE)
      pos <- barplot(v,beside=TRUE,names.arg=plots,col=c("#24506B","#208771"),border=NA,
        ylim=c(0,if(k==1)5 else 130),axes=FALSE,ylab=if(k==1)"Number of classes" else "Pairs (%)",
        main=if(k==1)"Distinct texture classes" else "Sample pairs with different classes")
      axis(2,if(k==1)0:4 else seq(0,100,25))
      text(pos,v,if(k==1)c(v) else paste0(c(matrix(variability$different_pairs,2,byrow=TRUE)),"/",
        c(matrix(variability$total_pairs,2,byrow=TRUE))),pos=3,cex=.85)
      legend("top",legend=c("All four samples","Three TOMST locations"),fill=c("#24506B","#208771"),
        border=NA,bty="n",cex=.82)
    }
    mtext("Removing sample 4 changes the number of possible pairs from six to three.",side=1,outer=TRUE)
  })
  writeLines(c(check,"Hand-feel classifications from data/raw/soil/Texture.xlsx, Sheet1.",
    "N/S = north/south. C/D = coniferous/deciduous. Four samples per plot.",
    "Field confirmation: samples 1-3 correspond to TOMST locations 1-3. Sample 4 has no sensor assignment.",
    "Spatial matching does not establish depth matching. Verify horizon and depth before interpreting moisture.",
    "Percentages describe sample frequencies only. Sand, silt and clay fractions were not measured.",
    "Pair counts compare all unordered pairs in a plot and are descriptive. A changed class is one mismatch regardless of type.",
    "Each plot has four samples overall and three matched locations. Fewer samples can reduce class richness.",
    "One plot per aspect and forest combination. No treatment-level significance tests or causal claims.",
    "Keep TOMST in raw counts. Revisit calibration with the team before reporting VWC."),file.path(out,"README.txt"))
  print(all4); print(coverage);message(check);message("Saved to ",out)
  if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(out))
  invisible(list(folder=out,samples=x,frequencies=freq,variability=variability,coverage=coverage,contrasts=pp))
}
stage10a_results <- stage10a()
