# glmmTMB-specific inference and model plots. GPL >= 2.
.mmTmbPostSummary <- function(box,key,title,object,level,comparison=FALSE,null=0,adjust='none') {
  # Preserve emmeans' reference-grid CI and test calculations (including
  # transformations and multiplicity adjustments), rather than reconstructing them.
  a <- as.data.frame(summary(object,infer=c(TRUE,comparison),level=level,null=null,adjust=adjust))
  a[] <- lapply(a,function(x) if(is.factor(x)) as.character(x) else x)
  if ('p.value' %in% names(a)) pcol <- 'p.value' else pcol <- character()
  a <- cbind(row=seq_len(nrow(a)),a)
  .mmPlusTable(box,key,title,a,pcols=pcol)
}
.mmTmbPostContrasts <- function(box,key,title,emm,options,what,level,response=FALSE) {
  selected <- if (what=='Means') options$contrasts else options$trendsContrasts
  adj <- if (what=='Means') options$marginalMeansPAdjustment else options$trendsPAdjustment
  if (is.null(adj)) adj <- 'holm'
  if (response) emm <- emmeans::regrid(emm,transform='response')
  contr <- list()
  # Accept numeric coefficients and simple fractions, not executable R text.
  coefficient <- function(x) {
    x <- trimws(as.character(x))
    if (grepl('^[+-]?[0-9.]+/[+-]?[0-9.]+$',x)) {
      p <- as.numeric(strsplit(x,'/',fixed=TRUE)[[1]])
      return(p[1]/p[2])
    }
    suppressWarnings(as.numeric(x))
  }
  for (c in selected) if (isTRUE(c$isContrast)) {
    z <- vapply(c$values,coefficient,numeric(1))
    if (any(!is.finite(z))) stop('Contrast coefficients must be finite numbers or simple fractions.')
    if (all(z==0)) next
    if (length(z)!=nrow(as.data.frame(emm))) stop('Contrast length does not match the reference-grid rows.')
    contr[[as.character(c$name)]] <- z
  }
  method <- if(length(contr)) contr else 'pairwise'
  ans <- emmeans::contrast(emm,method=method,adjust=adj)
  .mmTmbPostSummary(box,key,title,ans,level,TRUE,0,adj)
}
.mmTmbPostAt <- function(data,vars,sdMultiple) {
  a <- list()
  for(v in vars) if (is.numeric(data[[v]])) a[[v]] <- mean(data[[v]])+c(-1,0,1)*sdMultiple*stats::sd(data[[v]])
  a
}
.mmTmbDrawMeans <- function(data,x,estimate,lo,hi,group=NULL) {
  aes <- ggplot2::aes
  data$.x <- data[[x]]; data$.estimate <- data[[estimate]]; data$.lo <- data[[lo]]; data$.hi <- data[[hi]]
  data$.series <- if(length(group)) do.call(interaction,c(data[group],list(drop=TRUE,sep=' / '))) else factor('')
  p <- ggplot2::ggplot(data,aes(.x,.estimate,colour=.series,group=.series))+
    ggplot2::geom_point(position=ggplot2::position_dodge(width=.15))+
    ggplot2::geom_errorbar(aes(ymin=.lo,ymax=.hi),width=.1,position=ggplot2::position_dodge(width=.15))+
    ggplot2::labs(x=x,y=estimate,colour=paste(group,collapse=' / '))+ggplot2::theme_bw()
  if (is.numeric(data$.x)) p <- p+ggplot2::geom_line()
  if (!length(group)) p <- p+ggplot2::theme(legend.position='none')
  p
}
.mmTmbPostOutput <- function(jaspResults,o) {
  key <- 'mmTmbPost'
  vars <- as.character(unlist(o$marginalMeansTerms)); trendVars <- as.character(unlist(o$trendsVariables)); slope <- as.character(unlist(o$trendsTrendVariable))
  vars <- vars[nzchar(vars)]; trendVars <- trendVars[nzchar(trendVars)]; slope <- slope[nzchar(slope)]
  if ((!length(vars) && !length(slope)) || !is.null(jaspResults[[key]])) return(invisible(NULL))
  state <- jaspResults[['mmModel']]$object; m <- .mmPlusFullModel(jaspResults); data <- state$fitData
  box <- createJaspContainer(gettext('Estimated Marginal Means and Trends (glmmTMB)'))
  box$dependOn(optionsFromObject=jaspResults[['mmModel']],options=c('marginalMeansTerms','marginalMeansSd','marginalMeansCiLevel','marginalMeansComparison','marginalMeansComparisonWith','marginalMeansContrast','marginalMeansResponse','marginalMeansPAdjustment','contrasts','trendsVariables','trendsTrendVariable','trendsSd','trendsCiLevel','trendsComparison','trendsComparisonWith','trendsContrast','trendsContrasts','trendsPAdjustment','mmTmbEmmComponent','mmTmbEmmPlot'))
  jaspResults[[key]] <- box
  if (!.mmRankOK(m)) { .mmPlusDiagnosticMessage(box,'invalid','Inference','Optimizer and Hessian checks must pass.');return(invisible(NULL)) }
  if (!requireNamespace('emmeans',quietly=TRUE)) { .mmPlusDiagnosticMessage(box,'missing','Inference','emmeans is required.');return(invisible(NULL)) }
  component <- .mmRankOption(o,'mmTmbEmmComponent','cond')
  attempt <- function(key,title,f) tryCatch(f(),error=function(e) .mmPlusDiagnosticMessage(box,paste0(key,'Error'),title,conditionMessage(e)))
  if (length(vars)) attempt('means','Estimated Marginal Means',function() {
    response <- isTRUE(o$marginalMeansResponse) || component=='response'
    emm <- emmeans::emmeans(m,specs=vars,data=data,component=component,at=.mmTmbPostAt(data,vars,o$marginalMeansSd),type=if(response) 'response' else 'link')
    tab <- .mmTmbPostSummary(box,'means','Estimated Marginal Means',emm,o$marginalMeansCiLevel)
    tab$addFootnote(paste('Component:',component,'; random effects set to zero; not integrated over their distribution.'))
    if (isTRUE(o$marginalMeansComparison)) {
      ref <- if(response) emmeans::regrid(emm,transform='response') else emm
      .mmTmbPostSummary(box,'meansTests','Comparisons with Reference Value',ref,o$marginalMeansCiLevel,TRUE,o$marginalMeansComparisonWith)
    }
    if (isTRUE(o$marginalMeansContrast)) attempt('meansContrasts','Marginal Means Contrasts',function() .mmTmbPostContrasts(box,'meansContrasts','Marginal Means Contrasts',emm,o,'Means',o$marginalMeansCiLevel,response))
    if (isTRUE(o$mmTmbEmmPlot)) attempt('meansPlot','Estimated Marginal Means Plot',function() {
      a <- as.data.frame(summary(emm,infer=c(TRUE,FALSE),level=o$marginalMeansCiLevel))
      estimate <- names(a)[match('SE',names(a))-1L]
      lo <- intersect(c('lower.CL','asymp.LCL'),names(a)); hi <- intersect(c('upper.CL','asymp.UCL'),names(a))
      if(length(lo)!=1L || length(hi)!=1L || !all(vars %in% names(a))) stop('Could not identify reference-grid plot columns.')
      for(v in vars) if(is.factor(a[[v]])) a[[v]] <- as.character(a[[v]])
      plot <- createJaspPlot('Estimated Marginal Means',width=560,height=360); box[['meansPlot']] <- plot
      plot$plotObject <- jaspGraphs::createJaspPlotRecipe(fun='jaspMixedModelsPlus:::.mmTmbDrawMeans',args=list(data=a,x=vars[1],estimate=estimate,lo=lo,hi=hi,group=vars[-1]))
    })
  })
  if(length(slope)) attempt('trends','Estimated Trends',function() {
    if(length(slope)!=1L || !is.numeric(data[[slope]])) stop('Select one numeric trend variable.')
    specs <- if(length(trendVars)) trendVars else ~1
    emm <- emmeans::emtrends(m,specs=specs,var=slope,data=data,component=component,at=.mmTmbPostAt(data,trendVars,o$trendsSd))
    tab <- .mmTmbPostSummary(box,'trends','Estimated Trends',emm,o$trendsCiLevel,isTRUE(o$trendsComparison),o$trendsComparisonWith)
    tab$addFootnote(paste('Component:',component,'; derivative on the reference-grid scale; random effects set to zero.'))
    if(isTRUE(o$trendsContrast)) attempt('trendsContrasts','Trend Contrasts',function() .mmTmbPostContrasts(box,'trendsContrasts','Trend Contrasts',emm,o,'Trends',o$trendsCiLevel))
  })
  invisible(NULL)
}
.mmTmbNestedOutput <- function(jaspResults,o) {
  method <- .mmRankOption(o,'mmTmbNested','none'); key <- 'mmTmbNestedTests'
  if (method=='none' || !is.null(jaspResults[[key]])) return(invisible(NULL))
  state <- jaspResults[['mmModel']]$object; m <- .mmPlusFullModel(jaspResults)
  box <- createJaspContainer('Likelihood-based Conditional Fixed-effect Tests')
  box$dependOn(optionsFromObject=jaspResults[['mmModel']],options=c('mmTmbNested','mmTmbBootSamples','mmTmbBootSeed'))
  jaspResults[[key]] <- box
  if (!.mmRankOK(m)) { .mmPlusDiagnosticMessage(box,'invalid','Inference','Optimizer and Hessian checks must pass.');return(invisible(NULL)) }
  spec <- state$fitSpec; data <- state$fitData; weights <- data$.mmPlusWeight
  fixed <- stats::terms(lme4::nobars(spec$original)); term <- attr(fixed,'term.labels'); mat <- attr(fixed,'factors')>0
  # Marginality-respecting deletions: never delete a main effect while keeping its interaction.
  eligible <- if(length(term)) which(vapply(seq_along(term),function(i) !any(vapply(setdiff(seq_along(term),i),function(j) all(!mat[,i] | mat[,j]),logical(1))),logical(1))) else integer()
  if(!length(eligible)) { .mmPlusDiagnosticMessage(box,'none','Likelihood-based tests','No removable conditional fixed-effect terms.');return(invisible(NULL)) }
  fit <- function(form,d) tryCatch(.mmRankFit(form,d,weights,spec$fam,spec$ziForm,spec$dispForm,spec$ctl),error=function(e)e)
  rows <- list(); nsim <- as.integer(.mmRankOption(o,'mmTmbBootSamples',199L)); seed <- as.integer(.mmRankOption(o,'mmTmbBootSeed',42L))
  for(i in eligible) {
    reduced <- stats::update.formula(spec$form,stats::as.formula(call('~',as.name('.'),call('-',as.name('.'),str2lang(term[i])))))
    small <- fit(reduced,data); lr <- df <- p <- NA_real_; done <- 0L; status <- 'Reduced fit failed'
    if (.mmRankOK(small)) {
      ll0 <- stats::logLik(small); ll1 <- stats::logLik(m); df <- attr(ll1,'df')-attr(ll0,'df'); raw <- 2*(as.numeric(ll1)-as.numeric(ll0))
      if (df>0 && raw>=-1e-6) {
        lr <- max(0,raw);status <- 'Converged'
        if(method=='lrt') p <- stats::pchisq(lr,df,lower.tail=FALSE)
        else if(method=='bootstrap') {
          sims <- .rpWithSeed(as.integer((as.double(seed)+i)%%.Machine$integer.max),function() {
            v <- rep(NA_real_,nsim)
            for(b in seq_len(nsim)) {
              yy <- tryCatch(stats::simulate(small,nsim=1)[[1]],error=function(e)e)
              if(inherits(yy,'error')) break
              if(is.matrix(yy)) yy <- yy[,1]/rowSums(yy)
              if(length(yy)!=nrow(data) || any(!is.finite(yy))) next
              simData <- data; simData[[spec$response]] <- yy
              a <- fit(reduced,simData); z <- fit(spec$form,simData)
              if(.mmRankOK(a) && .mmRankOK(z)) {
                stat <- 2*(as.numeric(stats::logLik(z))-as.numeric(stats::logLik(a)))
                if(is.finite(stat) && stat>=-1e-6) v[b] <- max(0,stat)
              }
            };v
          })
          done <- sum(is.finite(sims))
          # Avoid treating missing simulations as non-extreme values.
          if(done==nsim) p <- (1+sum(sims>=lr))/(1+nsim) else status <- 'Incomplete bootstrap; p withheld'
        }
      } else status <- 'Non-nested or inconsistent likelihoods'
    }
    rows[[length(rows)+1L]] <- data.frame(term=term[i],LR=lr,df=df,p=p,successfulSimulations=if(method=='bootstrap') done else NA_integer_,assessment=status)
  }
  tab <- .mmPlusTable(box,'tests',if(method=='bootstrap') 'Parametric Bootstrap Tests' else 'Likelihood-ratio Tests',do.call(rbind,rows),pcols='p')
  tab$addFootnote('Only marginality-respecting conditional term deletions. The zero and dispersion formulas and selected covariance rank are held fixed. This is not the afex Type II/III procedure; inference is conditional on model/rank selection.')
  if(method=='bootstrap') tab$addFootnote('Random effects are regenerated under the reduced model. Each simulated data set is fitted twice. All requested replicates must succeed before a p-value is reported.')
  invisible(NULL)
}
