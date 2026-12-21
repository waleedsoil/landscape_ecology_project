run_13 <- function(){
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
 out <- file.path(home,"Stage_13",format(Sys.time(),"%Y%m%d_%H%M%S"))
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
 # 13A. Rows are dates, columns NC ND SC SD. Never join unmatched dates.
 interaction4 <- function(m){
   nc <- m[,1]; nd <- m[,2]; sc <- m[,3]; sd <- m[,4]
   n <- nd-nc; s <- sd-sc
   a <- sc-nc; b <- sd-nd
   stopifnot(isTRUE(all.equal(b-a,s-n,tolerance=1e-8)))
   data.frame(NC=nc,ND=nd,SC=sc,SD=sd,S_N_C=a,S_N_D=b,D_C_N=n,D_C_S=s,
    signed=clean(b-a),gap=clean(abs(s)-abs(n)),reversal=n*s<0)
 }
 daily <- rows(metrics,function(v)data.frame(metric=v,unit=units(v),date=dates,
     interaction4(matrix(D[[v]],ncol=4,byrow=TRUE))))
 put(daily,"13A_daily_interactions")
 summ <- function(x){
   y <- x[is.finite(x)]
   data.frame(n=length(y),mean=avg(y),median=median(y),SD=sd(y),positive=sum(y>0),negative=sum(y<0),ties=sum(y==0),lag1_rank=lag1(x))
 }
 # 13B. H1 gap question uses mean of daily absolute gaps; show period-mean alternative too.
 byVar <- split(daily,daily$metric)
 res <- rows(byVar,function(g){
  h <- g[is.finite(g$signed),]
  rows(c("signed","gap"),function(k){
   x <- g[[k]]
   loo <- sapply(seq_along(x),function(i)avg(x[-i]))
   data.frame(metric=g$metric[1],unit=g$unit[1],measure=k,summ(x),
    no_05=avg(x[g$date!="2026-12-05"]),no_08_09=avg(x[g$date<"2026-12-08"]),
    no_events=avg(x[g$date<"2026-12-08"&g$date!="2026-12-05"]),
    first_week=avg(x[1:7]),last_six=avg(x[8:13]),
    loo_low=if(sum(is.finite(x))>1)min(loo,na.rm=TRUE) else NA_real_,
    loo_high=if(sum(is.finite(x))>1)max(loo,na.rm=TRUE) else NA_real_,
    reversals=sum(h$reversal),gap_of_period_means=abs(avg(h$D_C_S))-abs(avg(h$D_C_N)))
  })
 })
 put(res,"13B_summary")
 put(rows(byVar,function(g)rows(1:13,function(i){
  h <- g[-i,]
  data.frame(metric=g$metric[1],omitted=dates[i],n=sum(is.finite(h$signed)),signed=avg(h$signed),gap=avg(h$gap))
 })),"13B_leave_one_day_out")
 # 13C. Single summaries for static observations and one wetting episode.
 static <- rows(split(S,S$metric),function(g){
  stopifnot(nrow(g)==4,setequal(g$plot,P));g <- g[match(P,g$plot),]
  data.frame(metric=g$metric[1],n_NC=g$n[1],n_ND=g$n[2],n_SC=g$n[3],n_SD=g$n[4],
   interaction4(matrix(g$average,nrow=1)))
 })
 put(static,"13C_static")
 E <- E[E$contrast=="South_North",]
 put(cbind(E[c("metric","multiplier")],interaction4(as.matrix(E[c("NC","ND","SC","SD")]))),"13C_wetting_event")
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
 slopes <- function(x,label,unit){
  plot(1:2,c(0,0),xlim=c(.8,2.2),ylim=rng(x),xaxt="n",type="n",main=label,xlab="",ylab=unit)
  axis(1,1:2,c("North","South"))
  if(anyNA(x)){text(1.5,mean(rng(x)),"Insufficient matched observations");return(invisible(NULL))}
  for(j in 1:2)lines(1:2,x[c(j,j+2)],type="b",col=pal[j],pch=15+j,lwd=2)
  legend("top",c("Coniferous","Deciduous"),horiz=TRUE,lty=1,col=pal[1:2],bty="n",cex=.7)
 }
 dots <- function(y,n){
  plot(1:13,y,ylim=rng(y,TRUE),xaxt="n",type="n",main=n,xlab="",ylab="")
  axis(1,1:13,substr(dates,9,10));abline(h=0,col=grey)
  if(!any(is.finite(y))){text(7,0,"No matched days");return(invisible(NULL))}
  segments(1:13,0,1:13,y,col=grey,lwd=2)
  points(1:13,y,col=ifelse(y>=0,pal[1],pal[3]),pch=ifelse(1:13==9,17,16))
  abline(h=avg(y),lty=2,col=ink)
 }
 pdfbook("13_interactions",function(){
  for(v in metrics){
   layoutpage(2,2); g <- byVar[[v]]; j <- is.finite(g$signed)
   for(i in 1:2){
    keep <- if(i==1)j else j & dates!="2026-12-05"
    x <- vapply(g[keep,c("NC","ND","SC","SD")],avg,numeric(1))
    slopes(x,paste(if(i==1)"All matched dates" else "Excluding Dec 05","| n =",sum(keep)),if(g$unit[1]=="pp")"%" else g$unit[1])
   }
   dots(g$signed,"Signed interaction | (SD - ND) - (SC - NC)")
   dots(g$gap,"Gap magnitude | abs(SD - SC) - abs(ND - NC)")
   titlepage(paste("13  / ",gsub("_"," ",v)),"Nov 27 to Dec 09 | dashed = mean, triangle = Dec 05. Positive gap means a larger southern forest difference.")
  }
  for(v in unique(static$metric)){
   if(v==static$metric[1])layoutpage(2,2)
   x <- unlist(static[static$metric==v,c("NC","ND","SC","SD")],use.names=FALSE)
   slopes(x,gsub("_"," ",v),"")
   if((match(v,static$metric)-1)%%4==0)titlepage("13  /  Static summaries","One value per stand. Field records only. Canopy methods provisional. Texture shares are sample percentages.")
  }
 })
 message(out)
}
run_13()
