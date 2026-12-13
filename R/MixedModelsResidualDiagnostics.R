# Fast GLMM residual checks: reuse conditional data and fitted model frame.
.mmPlusResidualFrame <- function(model,d) {
  frame <- stats::model.frame(model)
  if(!length(d$index) || anyNA(d$index) || any(d$index<1L | d$index>nrow(frame)))
    stop(gettext("Unable to align residuals with fitted observations."))
  frame <- frame[d$index,,drop=FALSE]
  if(nrow(frame)!=d$n || !identical(as.character(rownames(frame)),as.character(d$row)))
    stop(gettext("Residual and model-frame row identifiers do not agree."))
  frame
}
.mmPlusResidualGroups <- function(model) {
  if (.mmPlusIsTMB(model)) {
    re <- lme4::VarCorr(model)$cond
    names(re)
  } else names(lme4::getME(model,"flist"))
}
.mmPlusResidualPredictors <- function(model,d,cap,seed) {
  frame <- .mmPlusResidualFrame(model,d)
  ff <- if(.mmPlusIsTMB(model)) lapply(c("cond","zi","disp"),function(k)
    tryCatch(stats::formula(model,component=k),error=function(e)NULL)) else list(stats::formula(model))
  # Only actual fitted predictors; exclude grouping variables, response and weights.
  vars <- unique(unlist(lapply(ff,function(f) {
    if(is.null(f)) return(character())
    all.vars(if(length(f)==3L) f[[3L]] else f[[2L]])
  }),use.names=FALSE))
  vars <- setdiff(intersect(vars,names(frame)),.mmPlusResidualGroups(model))
  vars <- vars[!startsWith(vars,".mmRE") & vars!=".mmPlusWeight"]
  if(!length(vars)) stop(gettext("No fitted predictor columns are available."))
  ans <- list()
  for(v in vars) {
    x <- frame[[v]]; r <- d$pearson
    if(!is.null(dim(x))) next
    ok <- is.finite(r) & !is.na(x)
    if(is.numeric(x)) ok <- ok & is.finite(x)
    x <- x[ok]; r <- r[ok]
    if(!length(r)) next
    if(is.numeric(x)) {
      cuts <- unique(as.numeric(stats::quantile(x,seq(0,1,length.out=21),names=FALSE)))
      b <- if(length(cuts)>1L) cut(x,cuts,include.lowest=TRUE,labels=FALSE) else rep(1L,length(x))
      a <- rowsum(cbind(n=rep(1,length(r)),x=x,r=r),b,reorder=TRUE)
      bins <- data.frame(n=a[,"n"],x=a[,"x"]/a[,"n"],residual=a[,"r"]/a[,"n"])
      ix <- .mmPlusSubset(length(r),cap,seed)
      ans[[v]] <- list(kind="predictorNumeric",label=v,points=data.frame(x=x[ix],residual=r[ix]),bins=bins)
    } else if(is.factor(x) || is.character(x) || is.logical(x)) {
      parts <- split(r,x,drop=TRUE)
      z <- do.call(rbind,lapply(names(parts),function(k) {
        a <- parts[[k]]; q <- stats::quantile(a,c(.25,.5,.75),names=FALSE)
        data.frame(level=k,n=length(a),mean=mean(a),lower=q[1],median=q[2],upper=q[3],stringsAsFactors=FALSE)
      }))
      ans[[v]] <- list(kind="predictorFactor",label=v,summary=z)
    }
  }
  if(!length(ans)) stop(gettext("No supported fitted predictor columns are available."))
  ans
}
.mmPlusDrawPredictor <- function(data) {
  if(data$kind=="predictorNumeric") {
    p <- ggplot2::ggplot(data$points,ggplot2::aes(x=x,y=residual))+
      ggplot2::geom_point(alpha=.35,size=1)+
      ggplot2::geom_line(data=data$bins,ggplot2::aes(x=x,y=residual),linewidth=.8)+
      ggplot2::geom_point(data=data$bins,ggplot2::aes(x=x,y=residual),size=1.5)
    caption <- gettext("Line and larger points: means in predictor bins, using all eligible observations.")
  } else {
    z <- data$summary
    z$level <- factor(z$level,levels=z$level)
    p <- ggplot2::ggplot(z,ggplot2::aes(x=level,y=median))+
      ggplot2::geom_pointrange(ggplot2::aes(ymin=lower,ymax=upper))+
      ggplot2::coord_flip()
    caption <- gettext("Points and bars: median and interquartile range; not confidence intervals.")
  }
  p+ggplot2::geom_hline(yintercept=0,linetype=2)+
    ggplot2::labs(x=data$label,y=gettext("Conditional Pearson residual"),caption=caption)+ggplot2::theme_bw()
}
.mmPlusResidualDependence <- function(model,d,mode="none",variable="",maxLag=10L) {
  frame <- .mmPlusResidualFrame(model,d)
  gnames <- .mmPlusResidualGroups(model)
  gnames <- intersect(gnames,names(frame))
  if(!length(gnames)) stop(gettext("Grouping columns could not be aligned with the fitted model frame."))
  if(!mode %in% c("none","row","variable")) stop(gettext("Unknown ordering mode."))
  # Explicitly selected order; never assume that the dataset is longitudinal.
  orderValue <- if(mode=="row") seq_len(nrow(frame)) else if(mode=="variable") {
    if(length(variable)!=1L || !nzchar(variable) || !variable %in% names(frame) || !is.numeric(frame[[variable]]))
      stop(gettext("Select a numeric order variable included in the fitted model frame."))
    frame[[variable]]
  } else NULL
  rows <- list(); lag <- list()
  for(g in gnames) {
    a <- .plusWithinGroupCorrelation(d$pearson,frame[[g]])
    rows[[g]] <- data.frame(group=g,groups=unname(a["groups"]),directedPairs=unname(a["pairs"]),correlation=unname(a["correlation"]))
    if(!is.null(orderValue)) lag[[g]] <- .plusLagCorrelation(d$pearson,frame[[g]],orderValue,maxLag)
  }
  list(summary=do.call(rbind,rows),lag=lag,mode=mode,variable=variable)
}
