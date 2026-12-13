# Independent working GLM with cluster-robust inference. GPL >= 2.
# This branch deliberately does not call any mixed-model output functions.
.mmRobustFit <- function(jaspResults, dataset, o) {
  groups <- unique(as.character(unlist(o$randomVariables)))
  groups <- groups[nzchar(groups)]
  if (!length(groups)) stop(gettext("Select at least one clustering factor."))
  if (length(groups)>4L) stop(gettext("Select at most four cluster dimensions."))
  selected <- unique(as.character(unlist(o$fixedEffects)))
  selected <- selected[nzchar(selected)]
  if (any(groups %in% selected)) stop(gettext("Use grouping identifiers only as clusters in this mode. Explicit fixed effects of these identifiers are not supported here."))
  needed <- unique(c(o$dependent, selected, groups, if(o$family=="binomial") o$dependentAggregation))
  if (!all(needed %in% names(dataset))) stop(gettext("Some selected model variables are unavailable."))
  data <- dataset[,needed,drop=FALSE]
  # Listwise deletion is restricted to the response, included predictors and
  # the selected grouping dimensions. Cluster identifiers are never covariates.
  nAll <- nrow(data)
  data <- data[stats::complete.cases(data),,drop=FALSE]
  if (!nrow(data)) stop(gettext("No complete observations are available."))
  if (any(vapply(data,function(x) is.numeric(x) && any(!is.finite(x)),logical(1))))
    stop(gettext("The model data contain infinite values."))
  y <- data[[o$dependent]]; success <- NULL
  if (o$family=="bernoulli") {
    values <- sort(unique(y)); if(length(values)!=2L) stop(gettext("Bernoulli responses require two observed categories."))
    success <- as.character(values[2L]); y <- as.numeric(y==values[2L])
  } else {
    if (!is.numeric(y) || any(!is.finite(y))) stop(gettext("The selected family requires a finite numeric response."))
  }
  w <- if(o$family=="binomial") data[[o$dependentAggregation]] else rep(1,nrow(data))
  whole <- function(x) all(abs(x-round(x)) < 1e-7)
  if (o$family=="binomial") {
    if (!is.numeric(w) || any(!is.finite(w)) || any(w<=0) || !whole(w)) stop(gettext("Number of trials must contain strictly positive integers."))
    # Match the existing GLMM convention: integer responses represent counts.
    if (whole(y)) y <- y/w
    if (any(y<0 | y>1) || !whole(y*w)) stop(gettext("Binomial responses must represent valid success counts or proportions."))
  }
  if (o$family %in% c("gamma","inverseGaussian") && any(y<=0)) stop(gettext("The response must be strictly positive."))
  if (o$family=="poisson" && (any(y<0) || !whole(y))) stop(gettext("Poisson responses must be non-negative integers."))
  data[[o$dependent]] <- y
  o$fixedVariables <- intersect(as.character(unlist(o$fixedVariables)),selected)
  for (v in names(data)) if (is.factor(data[[v]])) data[[v]] <- droplevels(data[[v]])
  o$factorContrast <- if (is.null(o$mmRobustContrast)) "sum" else o$mmRobustContrast
  if (!o$factorContrast %in% c("sum","treatment")) stop(gettext("Unknown contrast coding."))
  data <- .mmSetContrasts(data,o)
  terms <- unique(vapply(o$fixedEffects,function(x) paste(unlist(x),collapse="*"),character(1)))
  terms <- terms[nzchar(terms)]
  rhs <- c(if (isTRUE(o$includeIntercept)) "1" else "0",terms)
  form <- stats::as.formula(paste(o$dependent,"~",paste(rhs,collapse=" + ")))
  fam <- switch(o$family,
    bernoulli=, binomial=stats::binomial(o$link), gaussian=stats::gaussian(o$link),
    gamma=stats::Gamma(o$link), inverseGaussian=stats::inverse.gaussian(o$link),
    poisson=stats::poisson(o$link), stop(gettext("This family requires a different estimation engine.")))
  # The formula sees a reserved data column, avoiding name collisions with a
  # weight vector in the formula environment.
  weightName <- make.unique(c(names(data),".plusRobustWeights"))[ncol(data)+1L]
  data[[weightName]] <- w
  call <- substitute(stats::glm(form,data=data,family=fam,weights=WEIGHT,na.action=stats::na.fail),list(WEIGHT=as.name(weightName)))
  warnings <- character()
  fit <- withCallingHandlers(eval(call),warning=function(w) {warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")})
  if (any(grepl("fitted probabilities numerically 0 or 1",warnings,fixed=TRUE)))
    stop(gettext("The working binomial GLM has extreme fitted probabilities; check separation before interpreting robust inference."))
  idx <- match(rownames(stats::model.frame(fit)),rownames(data))
  if (anyNA(idx) || anyDuplicated(idx)) stop(gettext("Could not align cluster identifiers with fitted observations."))
  cov <- .plusClusterCovariance(fit,data[idx,groups,drop=FALSE])
  list(model=fit,data=data,vcov=cov$vcov,counts=cov$counts,few=cov$few,warnings=unique(warnings),
       success=success, omitted=nAll-nrow(data))
}

.mmPlusRunRobust <- function(jaspResults,dataset,o) {
  if (!.mmReady(o,"GLMM")) return(invisible(NULL))
  fitKeys <- c("mmBackend","dependent","dependent.types","dependentAggregation","family","link","fixedVariables","fixedEffects","includeIntercept","randomVariables","mmRobustContrast")
  if (is.null(jaspResults[["mmRobustState"]])) {
    state <- createJaspState(); state$dependOn(fitKeys)
    state$object <- tryCatch(.mmRobustFit(jaspResults,dataset,o),error=function(e) list(error=conditionMessage(e)))
    jaspResults[["mmRobustState"]] <- state
  }
  state <- jaspResults[["mmRobustState"]]
  s <- state$object
  key <- "mmRobustResults"
  if (is.null(jaspResults[[key]])) {
    box <- createJaspContainer(gettext("GLM with cluster-robust covariance")); box$dependOn(optionsFromObject=state,options="mmRobustCI")
    jaspResults[[key]] <- box
    if (!is.null(s$error)) {box$setError(s$error);return(invisible(NULL))}
    fit <- s$model; V <- s$vcov; b <- stats::coef(fit); se <- sqrt(diag(V)); z <- b/se
    level <- if(is.null(o$mmRobustCI)) .95 else o$mmRobustCI
    if (!is.finite(level) || level<=0 || level>=1) stop(gettext("Invalid confidence level."))
    crit <- stats::qnorm((1+level)/2)
    info <- .mmPlusTable(box,"clusters",gettext("Cluster dimensions"),data.frame(dimension=names(s$counts),clusters=unname(s$counts)),c(gettext("Grouping factor"),gettext("Number of clusters")))
    info$addFootnote(gettextf("Observations: %d; excluded incomplete rows: %d. HC1 covariance with cluster-count correction; asymptotic inference. No random effects are fitted.",stats::nobs(fit),s$omitted))
    if(s$few) info$addFootnote(gettext("At least one dimension has fewer than 30 clusters. This is a cautionary heuristic, not a validity threshold; asymptotic inference can be unreliable with few or unbalanced clusters."))
    if(length(s$success)) info$addFootnote(gettextf("Bernoulli success category: %s",s$success))
    if(length(s$warnings)) info$addFootnote(paste(s$warnings,collapse="; "))
    tab <- .mmPlusTable(box,"coefficients",gettext("Cluster-robust coefficients"),data.frame(term=names(b),estimate=unname(b),SE=unname(se),z=unname(z),p=unname(2*stats::pnorm(-abs(z))),lower=unname(b-crit*se),upper=unname(b+crit*se)),c(gettext("Term"),gettext("Estimate"),gettext("Robust SE"),"z","p",gettext("Lower CI"),gettext("Upper CI")),pcols="p")
    tab$addFootnote(gettextf("%.1f%% Wald confidence intervals on the link scale.",100*level))
    terms <- .plusClusterWaldTerms(fit,V)
    if (!is.null(terms)) {
      t <- .mmPlusTable(box,"terms",gettext("Joint Wald tests of coefficient blocks"),terms,c(gettext("Term"),"df",gettext("Chi-square"),"p"),pcols="p")
      t$addFootnote(gettext("Each test sets the design columns of its term jointly to zero, conditional on the other columns. Interpretation depends on contrast coding and interactions. Singular covariance blocks are not tested."))
    }
  }
  if (!is.null(s$error)) return(invisible(NULL))
  # EMMs, contrasts and trends always use the robust covariance and normal reference.
  vars <- as.character(unlist(o$marginalMeansTerms)); vars <- vars[nzchar(vars)]
  slope <- as.character(unlist(o$trendsTrendVariable)); slope <- slope[nzchar(slope)]
  trendVars <- as.character(unlist(o$trendsVariables)); trendVars <- trendVars[nzchar(trendVars)]
  if ((!length(vars) && !length(slope)) || !is.null(jaspResults[["mmRobustPost"]])) return(invisible(NULL))
  post <- createJaspContainer(gettext("Cluster-robust estimated means and trends"))
  post$dependOn(optionsFromObject=state,options=c("marginalMeansTerms","marginalMeansSd","marginalMeansCiLevel","marginalMeansComparison","marginalMeansComparisonWith","marginalMeansContrast","marginalMeansResponse","marginalMeansPAdjustment","contrasts","trendsVariables","trendsTrendVariable","trendsSd","trendsCiLevel","trendsComparison","trendsComparisonWith","trendsContrast","trendsContrasts","trendsPAdjustment"))
  jaspResults[["mmRobustPost"]] <- post
  attempt <- function(k,title,f) tryCatch(f(),error=function(e) .mmPlusDiagnosticMessage(post,paste0(k,"Error"),title,conditionMessage(e)))
  if(length(vars)) attempt("means",gettext("Estimated marginal means"),function() {
    response <- isTRUE(o$marginalMeansResponse)
    emm <- emmeans::emmeans(s$model,specs=vars,data=s$data,vcov.=s$vcov,df=Inf,at=.mmTmbPostAt(s$data,vars,o$marginalMeansSd),type=if(response) "response" else "link")
    .mmTmbPostSummary(post,"means",gettext("Estimated marginal means"),emm,o$marginalMeansCiLevel)
    if(isTRUE(o$marginalMeansComparison)) {
      ref <- if(response) emmeans::regrid(emm,transform="response") else emm
      .mmTmbPostSummary(post,"meansTests",gettext("Comparisons with reference value"),ref,o$marginalMeansCiLevel,TRUE,o$marginalMeansComparisonWith)
    }
    if(isTRUE(o$marginalMeansContrast)) .mmTmbPostContrasts(post,"meansContrasts",gettext("Marginal means contrasts"),emm,o,"Means",o$marginalMeansCiLevel,response)
  })
  if(length(slope)) attempt("trends",gettext("Estimated trends"),function() {
    if(length(slope)!=1L || !is.numeric(s$data[[slope]])) stop(gettext("Select one numeric trend variable."))
    specs <- if(length(trendVars)) trendVars else ~1
    emm <- emmeans::emtrends(s$model,specs=specs,var=slope,data=s$data,vcov.=s$vcov,df=Inf,at=.mmTmbPostAt(s$data,trendVars,o$trendsSd))
    .mmTmbPostSummary(post,"trends",gettext("Estimated trends"),emm,o$trendsCiLevel,isTRUE(o$trendsComparison),o$trendsComparisonWith)
    if(isTRUE(o$trendsContrast)) .mmTmbPostContrasts(post,"trendsContrasts",gettext("Trend contrasts"),emm,o,"Trends",o$trendsCiLevel)
  })
  invisible(NULL)
}
