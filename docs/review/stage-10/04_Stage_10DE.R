review_home <- Sys.getenv("REVIEW_HOME",file.path(path.expand("~"),"Microclimate_Analysis"))
# Stage 10D-E. Source once from group4.Rproj with readxl installed.
stage10de_run <- function(){
stage10de_folder <- file.path(Sys.getenv("STAGE10DE_EXPORT",unset=file.path(review_home,"Stage_10DE")),format(Sys.time(),"%Y%m%d_%H%M%S"))
if(!dir.create(stage10de_folder,recursive=TRUE,showWarnings=FALSE)) stop("Choose a new writable output folder.")
read_texture <- function(){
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
  x
}
read_ph <- function(){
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
  x
}
read_layers <- function(){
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
  x
}
# Reviewed notes from the labelled photo index, soil table revision 2f7e44f.
photos <- data.frame(id=c("NC1","NC2","NC3","NC4","ND1","ND2","ND3","ND4","SC1","SC2","SC3","SC4","SD1","SD2","SD3","SD4"),
source_stem=c("IMG_7574","IMG_7577","IMG_7581","IMG_7576","IMG_7564","IMG_7570","IMG_7568","IMG_7572","IMG_7536","IMG_7531","IMG_7530","IMG_7520","IMG_7559","IMG_7541","IMG_7546","IMG_7555"),
old_litter=c("6","6","4","3","10","8","7","7","-","2","-","4","6","5","9","7"),
old_O=c("8","4","8","6","6","10","-","-","-","-","6","-","-","-","4.5","-"),
visual_note=c("Pale fragments in the middle and lower face. A text overlay obscures a small area.","Dark fine material beneath loose leaves, with a gradual colour change.","Pale irregular patches and fragments toward the base, roots at left.","Large angular fragments beneath the leaf cover, with gaps between them.","A dark upper band meets a lighter brown face below.","Loose broad leaves over brown material with scattered pale flecks.","Uneven face with coarse fragments and a root near the ruler base.","Dark fibrous material above a smoother grey-brown patch on the left.","Leaf cover and exposed roots over a brown face. Both thickness entries are blank.","Fine roots cross a darker upper zone and lighter material below.","Fibrous surface cover and a thick horizontal root to the right.","Dark surface material and a pale patch left of the ruler.","Loose leaves and roots on the left, with a shadowed recess near the base.","Dark upper material and lighter patches lower on the face.","Roots visible along the right wall. The ruler sits at an angle to the face.","Uneven dark upper material and a lighter, granular lower face."))
# 10D. Link the reviewed photos to current measurements.
D <- file.path(stage10de_folder,"10D_profiles")
dir.create(D)
x <- read_texture()
b <- read_ph()
h <- read_layers()
ids <- x$sample_id
for(i in list(ids,b$id,h$id,photos$id)) stopifnot(length(i)==16,!anyDuplicated(i),setequal(i,ids))
b <- b[match(ids,b$id),]
h <- h[match(ids,h$id),]
photos <- photos[match(ids,photos$id),]
stopifnot(all(x$plot==b$plot),all(x$plot==h$plot))
z <- cbind(x,b[c("upper","lower","delta")],h[c("litter_cm","O_cm","field_note")],
           photos[c("source_stem","visual_note")])
z$paired_total_cm <- z$litter_cm+z$O_cm
fmt <- function(v) ifelse(is.na(v),"-",as.character(v))
z$index_agrees <- fmt(z$litter_cm)==photos$old_litter & fmt(z$O_cm)==photos$old_O
paths <- "docs/soil-profiles"
dir.create(file.path(D,"images"))
cards <- character()
escape <- function(x) gsub("<","&lt;",gsub("&","&amp;",fmt(x),fixed=TRUE),fixed=TRUE)
for(i in seq_along(ids)){
 f <- paste0(ids[i],".jpg")
 src <- file.path(paths,f)
 ok <- any(file.exists(src)) && file.copy(src[file.exists(src)][1],file.path(D,"images",f))
 z$photo_available[i] <- ok
 img <- if(ok) sprintf('<a href="images/%s"><img src="images/%s"></a>',f,f) else "Image unavailable"
 cards[i] <- paste0("<article><h2>",ids[i],"</h2>",img,"<p>",escape(z$texture[i]),
 " | pH upper / lower ",z$upper[i]," / ",z$lower[i],"</p>Litter ",fmt(z$litter_cm[i]),
 " cm | O ",fmt(z$O_cm[i])," cm<p>Field record: ",escape(z$field_note[i]),
 "</p>Photo review: ",escape(z$visual_note[i]),if(!z$index_agrees[i]) "<b> Recheck old index.</b>","</article>")
}
write.csv(z,file.path(D,"profiles.csv"),row.names=FALSE,na="")
writeLines(c('<!doctype html><meta charset="utf-8"><title>Soil profiles</title><style>body{font:16px/1.5 system-ui;background:#edf3ef;color:#143e37;margin:3%}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:16px}article{padding:18px;background:white}img{width:100%;height:310px;object-fit:contain}</style>',
 "<h1>Soil profiles</h1>Click a photo to enlarge. A dash means unrecorded. Thicknesses come from field measurements. Photo notes are qualitative. <main>",cards,"</main>"),file.path(D,"index.html"))
# 10E. Compare methods without pooling or converting percentages.
E <- file.path(stage10de_folder,"10E_canopy")
dir.create(E)
a <- read.csv("data/raw/glama/openness.csv")
s <- read.csv("data/raw/glama/sky_fraction.csv")
P <- c("NC","ND","SC","SD")
for(v in list(a$plot,s$plot)) stopifnot(length(v)==4,setequal(v,P))
m <- merge(a,s,by="plot")
m <- m[match(P,m$plot),]
V <- as.matrix(m[c("canopy_openness_pct","sky_pct","sky_pct_t100","sky_pct_t140","sky_pct_t180")])
stopifnot(all(is.finite(V)),all(V>=0 & V<=100))
colnames(V) <- c("Openness","Sky Otsu","Sky 100","Sky 140","Sky 180")
rownames(V) <- P
m$sky_minus_openness_pp <- V[,2]-V[,1]
m$fixed_range_pp <- apply(V[,3:5],1,function(x) diff(range(x)))
K <- rbind("South - North"=c(-.5,-.5,.5,.5),"Deciduous - Coniferous"=c(-.5,.5,-.5,.5),
 "D - C north"=c(-1,1,0,0),"D - C south"=c(0,0,-1,1),"Interaction (south - north)"=c(1,-1,-1,1))
write.csv(round(K%*%V,3),file.path(E,"contrasts_percentage_points.csv"))
draw <- function(name,fun){
 png(file.path(E,name),width=1650,height=1050,res=155)
 on.exit(dev.off())
 fun()
}
pal <- c("#006B60","#3366BB","#C5540B","#883F83")
draw("canopy.png",function(){
 par(mfrow=c(1,2),mar=c(4,4,4,1))
 matplot(1:4,V[,1:2],type="p",col=c("#156156","#B04516"),pch=c(16,17),cex=1.5,
 xaxt="n",xlab="Plot",ylab="Percent",main="Canopy estimates",ylim=c(0,75))
 axis(1,1:4,P)
 legend("bottomleft",col=c("#156156","#B04516"),pch=c(16,17),legend=colnames(V)[1:2],bty="n")
 matplot(c(100,140,180),t(V[,3:5]),type="b",lty=1,pch=15:18,col=pal,
 xlab="Fixed threshold",ylab="Sky fraction (%)",main="Threshold sensitivity",ylim=c(20,70))
 legend("bottomleft",P,col=pal,pch=15:18,horiz=TRUE,bty="n")
})
logfile <- "output/master/loggers_15min.csv"
if(file.exists(logfile)){
 l <- read.csv(logfile)
 l <- l[l$instrument=="HOBO Pendant",]
 l$p <- gsub("-","",l$plot)
 l$day <- substr(l$datetime_CET,1,10)
 l$time <- substr(l$datetime_CET,12,16)
 dates <- as.character(seq(as.Date("2026-11-27"),as.Date("2026-12-09"),by="day"))
 times <- sprintf("%02d:%02d",rep(8:15,each=4),rep(c(0,15,30,45),8))
 daily <- expand.grid(p=P,day=dates,stringsAsFactors=FALSE)
 daily$lux <- vapply(seq_len(nrow(daily)),function(i){
   w <- l[l$p==daily$p[i]&l$day==daily$day[i]&l$time %in% times,]
   if(nrow(w)!=32 || !setequal(w$time,times) || any(!is.finite(w$light_2m_lux))) return(NA_real_)
   mean(w$light_2m_lux)
 },numeric(1))
 write.csv(daily,file.path(E,"daily_lux.csv"),row.names=FALSE)
 good <- dates[apply(matrix(is.finite(daily$lux),4),2,all)]
 stopifnot(length(good)>1)
 lux <- function(days) sapply(P,function(p) mean(daily$lux[daily$p==p & daily$day %in% days]))
 m$days <- length(good)
 m$lux <- lux(good)
 m$lux_without_Dec5 <- lux(setdiff(good,"2026-12-05"))
 draw("light_context.png",function(){
  par(mfrow=c(1,2),mar=c(5,5,4,1))
  for(j in 1:2){
   plot(V[,j],m$lux,xlab=paste(colnames(V)[j],"(%)"),ylab="08:00-16:00 CET mean lux",
    main="Daylight by plot",col=pal,pch=16,xlim=range(V[,j])+c(-4,5),
    ylim=range(m$lux,m$lux_without_Dec5)+c(-400,200))
   segments(V[,j],m$lux,V[,j],m$lux_without_Dec5,col=pal)
   points(V[,j],m$lux_without_Dec5,col=pal,pch=1)
   text(V[,j],m$lux,P,pos=4,col=pal)
   legend("bottomleft",c("Shared complete days","Without 5 Dec"),pch=c(16,1),bty="n",cex=.8)
  }
 })
}
write.csv(m,file.path(E,"canopy.csv"),row.names=FALSE)
writeLines(c("One plot per combination. Contrasts describe these four plots only.",
 "Interaction = (SD - SC) - (ND - NC). All canopy differences are percentage points.",
 "Openness and sky fraction are separate estimates. Verify method and photo identity before ecological interpretation.",
 "Thresholds are repeat calculations, not independent samples. Daylight is contextual, not a simultaneous canopy measurement.",
 "No volumetric water content was estimated. Hand texture classes alone do not provide a calibration."),file.path(E,"notes.txt"))
message("Photos: ",sum(z$photo_available),"/16. Index matches: ",sum(z$index_agrees),"/16. Paired layers: ",sum(is.finite(z$paired_total_cm)))
print(m)
message("Stages 10D and 10E complete: ",stage10de_folder)
if(interactive() && .Platform$OS.type=="windows") shell.exec(normalizePath(stage10de_folder))
invisible(list(folder=stage10de_folder,D=z,E=m))
}
stage10de_results <- stage10de_run()
