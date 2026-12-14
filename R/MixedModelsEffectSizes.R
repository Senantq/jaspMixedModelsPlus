# Effect measures for fitted frequentist mixed models and working GLMs. GPL >= 2.
.mmEffectCoefficientTable <- function(box, key, b, V, link, level, family, component) {
  keep <- names(b) != "(Intercept)"
  if (!any(keep)) return(invisible(NULL))
  if (is.null(rownames(V)) || !all(names(b) %in% rownames(V)))
    stop(gettext("Could not align coefficients and covariance."))
  V <- V[names(b), names(b), drop=FALSE]
  b <- b[keep]; se <- sqrt(diag(V)[keep]); z <- stats::qnorm((1+level)/2)
  lo <- b-z*se; hi <- b+z*se
  measure <- switch(link, log=gettext("Mean ratio"), logit=if (component=="zi") gettext("Odds ratio of zero component") else if (family=="binomial") gettext("Odds ratio") else gettext("Odds ratio of the mean"), identity=gettext("Unstandardised difference"), gettext("Link-scale coefficient"))
  transform <- if (link %in% c("log","logit")) exp else identity
  a <- data.frame(term=names(b), measure=measure, estimate=unname(transform(b)), lower=unname(transform(lo)), upper=unname(transform(hi)))
  if (link=="log") {
    a$percent <- 100*expm1(unname(b))
    a$percentLower <- 100*expm1(unname(lo))
    a$percentUpper <- 100*expm1(unname(hi))
  }
  titles <- c(gettext("Term"),gettext("Measure"),gettext("Estimate"),gettext("Lower CI"),gettext("Upper CI"))
  if (link=="log") titles <- c(titles,gettext("Relative change (%)"),gettext("Lower CI (%)"),gettext("Upper CI (%)"))
  t <- .mmPlusTable(box,key,if(component=="zi") gettext("Zero-component effect measures") else gettext("Conditional coefficient effect measures"),a,titles)
  t$addFootnote(gettextf("%.1f%% pointwise Wald CIs; design-column effects with random effects held fixed.",100*level))
  if (link=="log") t$addFootnote(gettext("Conditional mean ratios. Rate ratios require equal exposure or an appropriate offset."))
  if (link=="logit" && family!="binomial" && component!="zi") t$addFootnote(gettext("Odds of fitted means, not event odds."))
  invisible(t)
}

.mmEffectOutput <- function(jaspResults,o) {
  keys <- c("mmEffectCoefficients","mmEffectDifferences","mmEffectSlopes","mmEffectObserved","mmEffectFinite","mmEffectCI","mmEffectStep")
  if (!any(vapply(keys[1:5],function(k) isTRUE(o[[k]]),logical(1))) || !is.null(jaspResults[["mmEffectResults"]])) return(invisible(NULL))
  robust <- identical(o$mmBackend,"clusterRobust")
  state <- jaspResults[[if(robust) "mmRobustState" else "mmModel"]]
  if (is.null(state) || !is.null(state$object$error)) return(invisible(NULL))
  s <- state$object
  box <- createJaspContainer(gettext("Effect sizes and response-scale effects"))
  box$dependOn(optionsFromObject=state,options=c(keys,"marginalMeansTerms","marginalMeansSd","marginalMeansPAdjustment","trendsTrendVariable","trendsVariables","trendsSd"))
  jaspResults[["mmEffectResults"]] <- box
  attempt <- function(key,title,f) tryCatch(f(),error=function(e) .mmPlusDiagnosticMessage(box,paste0(key,"Error"),title,conditionMessage(e)))
  attempt("inference",gettext("Effect-size inference"),function() {
    m <- if(robust) s$model else .mmPlusFullModel(jaspResults)
    tmb <- inherits(m,"glmmTMB")
    level <- if(is.null(o$mmEffectCI)) .95 else o$mmEffectCI
    stopifnot(length(level)==1L,is.finite(level),level>0,level<1)
    if(tmb && !.mmRankOK(m)) stop(gettext("The optimizer and Hessian checks must pass before effect-size inference."))
    if(inherits(m,"merMod")) {
      code <- m@optinfo$conv$opt
      messages <- m@optinfo$conv$lme4$messages
      if(length(code) && any(code!=0)) stop(gettext("The optimizer did not converge."))
      if(length(messages) && any(!grepl("boundary (singular)",messages,fixed=TRUE))) stop(paste(messages,collapse="; "))
      if(lme4::isSingular(m)) .mmPlusDiagnosticMessage(box,"singular",gettext("Model caution"),gettext("Singular random-effects fit: interpret inference cautiously."))
    }
    if(robust && isTRUE(s$few)) .mmPlusDiagnosticMessage(box,"fewClusters",gettext("Model caution"),gettext("At least one cluster dimension has fewer than 30 clusters; asymptotic confidence intervals may be unreliable."))
    fam <- stats::family(m)
    data <- if(robust) s$data else if(tmb) s$fitData else stats::model.frame(m)
    V <- if(robust) s$vcov else if(tmb) stats::vcov(m)$cond else as.matrix(stats::vcov(m))
    b <- if(robust) stats::coef(m) else if(tmb) lme4::fixef(m)$cond else lme4::fixef(m)
    if(any(!is.finite(b)) || any(!is.finite(V))) stop(gettext("Non-finite estimates or covariance; effect-size inference is unavailable."))
    if(isTRUE(o$mmEffectCoefficients)) {
      attempt("coef",gettext("Coefficient effect measures"),function() .mmEffectCoefficientTable(box,"coef",b,V,fam$link,level,fam$family,"cond"))
    }
    if(isTRUE(o$mmEffectCoefficients) && tmb) {
      zi <- lme4::fixef(m)$zi
      if(length(zi)) attempt("zi",gettext("Zero-component effects"),function() .mmEffectCoefficientTable(box,"zi",zi,stats::vcov(m)$zi,"logit",level,"binomial","zi"))
    }
    # The reference-grid estimands are deliberately restricted to the conditional mean.
    # Regrid BEFORE averaging; this is not integration over random effects or sample AME.
    args <- list(object=m,data=data,df=Inf,regrid="response",bias.adjust=FALSE)
    if(tmb) args$component <- "cond"
    if(robust) args$vcov. <- V
    if(inherits(m,"merMod")) args$lmer.df <- "asymptotic"
    vars <- function(x) {v <- as.character(unlist(x)); unique(v[nzchar(v)])}
    note <- gettext("Conditional component; equal-weight reference grid; random effects = 0 (GLMMs). Delta-method inference.")
    if(isTRUE(o$mmEffectDifferences)) attempt("differences",gettext("Response-scale differences"),function() {
      v <- vars(o$marginalMeansTerms)
      if(!length(v)) stop(gettext("Select variables in Estimated marginal means."))
      at <- .mmTmbPostAt(data,v,o$marginalMeansSd)
      emm <- do.call(emmeans::emmeans,c(args,list(specs=v,at=at,weights="equal")))
      if(nrow(as.data.frame(emm))<2L) stop(gettext("At least two reference-grid means are required."))
      if(nrow(as.data.frame(emm))>100L) stop(gettext("Select fewer reference-grid means (maximum 100 for all pairwise comparisons)."))
      dif <- emmeans::contrast(emm,method="pairwise",adjust="none")
      adj <- o$marginalMeansPAdjustment; if(is.null(adj)) adj <- "holm"
      t <- .mmTmbPostSummary(box,"differences",gettext("Pairwise differences on the response scale"),dif,level,TRUE,0,adj)
      t$addFootnote(note)
      t$addFootnote(gettextf("Requested multiplicity adjustment: %s.",adj))
      attempt("relativeRatios",gettext("Pairwise relative changes"),function() {
        .mmRelativeGridTable(box,"relativeRatios",gettext("Pairwise ratios and relative changes of response means"),emm,level,adj,note)
      })
      if(fam$link=="logit") attempt("ratios",gettext("Pairwise odds ratios"),function() {
        # Transform the already averaged response means, not the original linear predictors.
        ratioGrid <- emmeans::regrid(emm,transform=fam$link,bias.adjust=FALSE)
        ratio <- emmeans::contrast(ratioGrid,method="pairwise",ratios=TRUE,adjust="none")
        a <- as.data.frame(summary(ratio,type="response",infer=c(TRUE,TRUE),level=level,null=0,adjust=adj))
        a[] <- lapply(a,function(x) if(is.factor(x)) as.character(x) else x)
        if(!any(c("ratio","odds.ratio") %in% names(a))) stop(gettext("Could not obtain back-transformed ratios."))
        r <- .mmPlusTable(box,"ratios",if(fam$link=="log") gettext("Pairwise ratios of response means") else gettext("Pairwise odds ratios of response means"),a,pcols="p.value")
        r$addFootnote(note)
        r$addFootnote(gettext("Odds ratios of arithmetic means; selected multiplicity adjustment."))
      })
    })
    .mmRelativeObserved(box,m,b,V,fam,o,level,vars,attempt)
    if(isTRUE(o$mmEffectFinite)) attempt("finiteGrid",gettext("Reference-grid finite change"),function() {
      v <- vars(o$trendsTrendVariable); by <- setdiff(vars(o$trendsVariables),v)
      step <- if(is.null(o$mmEffectStep)) 1 else o$mmEffectStep
      if(length(v)!=1L || !is.numeric(data[[v]])) stop(gettext("Select one numeric trend variable in Estimated trends/conditional slopes."))
      if(length(step)!=1L || !is.finite(step) || step<=0) stop(gettext("The finite change must be strictly positive."))
      at <- .mmTmbPostAt(data,by,o$trendsSd)
      baseline <- mean(data[[v]])
      at[[v]] <- c(baseline,baseline+step)
      emm <- do.call(emmeans::emmeans,c(args,list(specs=v,by=if(length(by)) by else NULL,at=at,weights="equal")))
      method <- list(c(-1,1)); names(method) <- gettextf("%g versus %g",baseline+step,baseline)
      .mmRelativeGridTable(box,"finiteGrid",gettext("Reference-grid relative change: finite predictor shift"),emm,level,"none",note,method=method,by=if(length(by)) by else NULL)
    })
    if(isTRUE(o$mmEffectSlopes)) attempt("slopes",gettext("Response-scale slopes"),function() {
      v <- vars(o$trendsTrendVariable); by <- vars(o$trendsVariables)
      if(length(v)!=1L || !is.numeric(data[[v]])) stop(gettext("Select one numeric trend variable in Estimated trends/conditional slopes."))
      at <- .mmTmbPostAt(data,by,o$trendsSd)
      emm <- do.call(emmeans::emtrends,c(args,list(specs=if(length(by)) by else ~1,var=v,at=at,weights="equal")))
      t <- .mmTmbPostSummary(box,"slopes",gettext("Local slopes on the response scale"),emm,level,TRUE,0,"none")
      t$addFootnote(note)
      t$addFootnote(gettext("Slope per predictor unit; pointwise CIs."))
    })
  })
  invisible(NULL)
}

# Additional relative effects for fitted frequentist mixed models and working GLMs.
# Conditional component, random effects zero. GPL >= 2.
.mmRelativePercentColumns <- function(a) {
  lo <- intersect(c("asymp.LCL", "lower.CL"), names(a))
  hi <- intersect(c("asymp.UCL", "upper.CL"), names(a))
  if (!"ratio" %in% names(a) || length(lo)!=1L || length(hi)!=1L)
    stop(gettext("Could not identify the mean ratio and its confidence limits."))
  a$relativeChange <- 100*(a$ratio-1)
  a$relativeLower <- 100*(a[[lo]]-1)
  a$relativeUpper <- 100*(a[[hi]]-1)
  a
}

.mmRelativeGridTable <- function(box,key,title,emm,level,adj,note,method="pairwise",by=NULL) {
  sm <- summary(emm,type="response")
  estimate <- attr(sm,"estName")
  if(is.null(estimate)) estimate <- emm@misc$estName
  means <- as.data.frame(sm)
  if (length(estimate)!=1L || !estimate %in% names(means) || any(!is.finite(means[[estimate]]) | means[[estimate]]<=0))
    stop(gettext("Relative changes require finite, strictly positive estimated response means on a meaningful ratio scale."))
  logGrid <- emmeans::regrid(emm, transform="log", bias.adjust=FALSE)
  ratio <- emmeans::contrast(logGrid,method=method,by=by,ratios=TRUE,adjust="none")
  a <- as.data.frame(summary(ratio,type="response",infer=c(TRUE,TRUE),level=level,null=0,adjust=adj))
  a[] <- lapply(a,function(x) if(is.factor(x)) as.character(x) else x)
  a <- .mmRelativePercentColumns(a)
  titles <- names(a)
  titles[match(c("relativeChange","relativeLower","relativeUpper"),names(a))] <- c(gettext("Relative change (%)"),gettext("Lower CI (%)"),gettext("Upper CI (%)"))
  r <- .mmPlusTable(box,key,title,a,titles,pcols="p.value")
  r$addFootnote(note)
  r$addFootnote(gettext("Relative change = 100 × (mean ratio − 1); meaningful ratio scale required."))
  r$addFootnote(gettextf("Requested multiplicity adjustment: %s.",adj))
  invisible(r)
}

# Reconstruct the fitted fixed-effect design, preserving factor coding. Check
# against the actual fitted matrix before making any counterfactual predictions.
.mmRelativeDesign <- function(m,b,V,fam) {
  frame <- stats::model.frame(m)
  tmb <- inherits(m,"glmmTMB")
  tt <- if(tmb) stats::terms(m,component="cond",part="fixed") else if(inherits(m,"merMod")) stats::terms(m,fixed.only=TRUE) else stats::terms(m)
  tt <- stats::delete.response(tt)
  Xfit <- stats::model.matrix(m)
  off <- stats::model.offset(frame)
  if(length(attr(tt,"offset")) || (!is.null(off) && any(off!=0)))
    stop(gettext("Observed-profile effects with offsets are not supported by this adapter."))
  variables <- all.vars(tt)
  if(!all(variables %in% names(frame))) stop(gettext("The original fixed-effect predictors are unavailable."))
  # The JASP formula builder uses raw columns and their interactions. Do not
  # silently re-evaluate data-dependent transformations (e.g. scale or poly).
  termLabels <- attr(tt,"term.labels")
  if(length(termLabels) && any(!vapply(strsplit(termLabels,":",fixed=TRUE),function(x) all(gsub("`","",x,fixed=TRUE) %in% variables),logical(1))))
    stop(gettext("Observed-profile effects require raw predictors and their interactions."))
  coding <- attr(Xfit,"contrasts")
  bnames <- names(b)
  if(is.null(bnames) || anyDuplicated(bnames) || !all(bnames %in% colnames(Xfit)) || !all(bnames %in% rownames(V)) || !all(bnames %in% colnames(V)))
    stop(gettext("Could not align the fixed-effect design and covariance."))
  V <- V[bnames,bnames,drop=FALSE]
  # Refuse rank-deficient fits rather than extrapolating non-estimable effects.
  if(!is.null(attr(Xfit,"col.dropped")) || ncol(Xfit)!=length(b) || any(!is.finite(V)))
    stop(gettext("Observed-profile effects require a full-rank fixed-effect design."))
  matrixFor <- function(d) {
    X <- stats::model.matrix(tt,data=d,contrasts.arg=coding)
    if(nrow(X)!=nrow(d) || !setequal(colnames(X),bnames) || any(!is.finite(X)))
      stop(gettext("Could not reconstruct the fixed-effect design for the selected profiles."))
    X[,bnames,drop=FALSE]
  }
  original <- matrixFor(frame)
  if(!identical(dim(original),dim(Xfit)) || !isTRUE(all.equal(unname(original),unname(as.matrix(Xfit[,bnames,drop=FALSE])),check.attributes=FALSE,tolerance=1e-8)))
    stop(gettext("Reconstructed design differs from the fitted design; observed-profile effects are unavailable."))
  evaluate <- function(d) {
    X <- matrixFor(d)
    eta <- as.numeric(X %*% b)
    mu <- fam$linkinv(eta)
    deriv <- fam$mu.eta(eta)
    if(any(!is.finite(mu) | !is.finite(deriv)) || (is.function(fam$validmu) && !isTRUE(fam$validmu(mu))) || (is.function(fam$valideta) && !isTRUE(fam$valideta(eta))))
      stop(gettext("Some counterfactual means are outside the valid domain of the model."))
    list(X=X,mu=mu,deriv=deriv)
  }
  list(frame=frame,variables=variables,V=V,evaluate=evaluate)
}

# Delta-method log-ratio inference retains the covariance shared by the two
# predictions. No refits, simulation, or n-by-n covariance matrix.
.mmRelativeProfileRows <- function(a,b,V,level,variable,comparison) {
  if(any(!is.finite(a$mu) | a$mu<=0 | !is.finite(b$mu) | b$mu<=0))
    stop(gettext("Observed-profile ratios require strictly positive fitted means for every profile."))
  n <- length(a$mu)
  if(n<1L || length(b$mu)!=n) stop(gettext("Could not align the two sets of profiles."))
  ma <- mean(a$mu); mb <- mean(b$mu)
  ga <- as.numeric(crossprod(a$X,a$deriv))/n
  gb <- as.numeric(crossprod(b$X,b$deriv))/n
  ratios <- a$mu/b$mu
  mr <- mean(ratios)
  gr <- (as.numeric(crossprod(a$X,ratios*(a$deriv/a$mu)))-as.numeric(crossprod(b$X,ratios*(b$deriv/b$mu))))/n
  logRatios <- c(log(ma)-log(mb),log(mr))
  G <- rbind(ga/ma-gb/mb,gr/mr)
  variance <- rowSums((G %*% V)*G)
  if(any(!is.finite(logRatios)) || any(!is.finite(variance)) || any(variance < -1e-10))
    stop(gettext("The relative-effect estimate or its delta-method variance is invalid."))
  se <- sqrt(pmax(variance,0)); z <- stats::qnorm((1+level)/2)
  data.frame(variable=variable,comparison=comparison,
    estimand=c(gettext("Ratio of average means"),gettext("Average of profile ratios")),
    ratio=exp(logRatios),lower=exp(logRatios-z*se),upper=exp(logRatios+z*se),
    relativeChange=100*expm1(logRatios),relativeLower=100*expm1(logRatios-z*se),relativeUpper=100*expm1(logRatios+z*se))
}

.mmRelativeObserved <- function(box,m,b,V,fam,o,level,vars,attempt) {
  if(!isTRUE(o$mmEffectObserved) && !isTRUE(o$mmEffectFinite)) return(invisible(NULL))
  attempt("observedDesign",gettext("Observed-profile relative effects"),function() {
    design <- .mmRelativeDesign(m,b,V,fam)
    frame <- design$frame
    output <- function(key,title,rows) {
      t <- .mmPlusTable(box,key,title,do.call(rbind,rows),c(gettext("Predictor"),gettext("Comparison"),gettext("Estimand"),gettext("Ratio"),gettext("Lower CI"),gettext("Upper CI"),gettext("Relative change (%)"),gettext("Lower CI (%)"),gettext("Upper CI (%)")))
      t$addFootnote(gettextf("Conditional means; random effects = 0 (GLMMs); %d equally weighted rows. %.1f%% pointwise delta-method CIs (unadjusted).",nrow(frame),100*level))
      t$addFootnote(gettext("Relative change = 100 × (ratio − 1). Counterfactual profiles may extrapolate."))
      t
    }
    if(isTRUE(o$mmEffectObserved)) attempt("observedFactors",gettext("Observed-profile factor comparisons"),function() {
      selected <- vars(o$marginalMeansTerms)
      selected <- intersect(selected,design$variables)
      selected <- selected[vapply(frame[selected],is.factor,logical(1))]
      if(!length(selected)) stop(gettext("Select at least one fitted factor in Estimated marginal means."))
      rows <- list()
      for(v in selected) {
        lev <- levels(frame[[v]])
        if(length(lev)<2L) next
        if(length(lev)>30L) stop(gettext("Observed-profile comparisons support at most 30 levels per factor."))
        # One pair at a time; memory O(n*p), not O(n^2).
        for(pair in utils::combn(lev,2,simplify=FALSE)) {
          a <- frame; b0 <- frame
          a[[v]][] <- pair[1L]; b0[[v]][] <- pair[2L]
          rows[[length(rows)+1L]] <- .mmRelativeProfileRows(design$evaluate(a),design$evaluate(b0),design$V,level,v,paste(pair,collapse=" / "))
        }
      }
      if(!length(rows)) stop(gettext("No factor comparisons are available."))
      output("observedFactors",gettext("Observed-profile relative changes: factor levels"),rows)
    })
    if(isTRUE(o$mmEffectFinite)) attempt("observedFinite",gettext("Observed-profile finite changes"),function() {
      v <- vars(o$trendsTrendVariable)
      step <- if(is.null(o$mmEffectStep)) 1 else o$mmEffectStep
      if(length(v)!=1L || !v %in% design$variables || !is.numeric(frame[[v]])) stop(gettext("Select one fitted numeric predictor in Estimated trends/conditional slopes."))
      if(length(step)!=1L || !is.finite(step) || step<=0) stop(gettext("The finite change must be strictly positive."))
      shifted <- frame; shifted[[v]] <- frame[[v]]+step
      rows <- list(.mmRelativeProfileRows(design$evaluate(shifted),design$evaluate(frame),design$V,level,v,gettextf("x + %g versus x",step)))
      output("observedFinite",gettext("Observed-profile relative changes: finite predictor shift"),rows)
    })
  })
  invisible(NULL)
}
