# glmmTMB backend for Mixed Models Plus. GPL >= 2.
# Separate dispatch prevents merMod-specific afex outputs from being applied to
# glmmTMB objects. All models use a shared fitted-state diagnostic interface.
.mmPlusDependencies <- function(type) {
  keys <- .mmSwichDependencies(type)
  if (identical(type,"GLMM")) keys <- unique(c(keys,"mmBackend","mmTmbZI","mmTmbDisp","mmTmbContrast","mmTmbOptimizer","family","link","mmTmbGroupCovariances","mmTmbCovariance","mmTmbCovBlock","mmTmbRankCriterion","mmTmbRank","mmTmbFolds","mmTmbCVMode","mmTmbRankSeed","mmTmbStarts","mmTmbStart","mmTmbJitter","mmTmbIterations","mmTmbThreads","mmTmbZITerms","mmTmbDispTerms","mmTmbZIModelTerms","mmTmbDispModelTerms","mmTmbZIIntercept","mmTmbDispIntercept","mmTmbRankCandidates","mmTmbRankValues"))
  keys
}

.mmPlusTMBFamily <- function(family,link,zi) {
  switch(family,
    bernoulli = , binomial = stats::binomial(link=link),
    gaussian = stats::gaussian(link=link),
    gamma = if (zi) glmmTMB::ziGamma(link=link) else stats::Gamma(link=link),
    poisson = stats::poisson(link=link),
    nbinom1 = glmmTMB::nbinom1(link=link),
    nbinom2 = glmmTMB::nbinom2(link=link),
    beta = glmmTMB::beta_family(link=link),
    stop(gettext("The selected family is not supported by this glmmTMB interface. Inverse Gaussian remains available with lme4.")))
}

# Convert uncorrelated random-effect blocks from the existing JASP formula
# builder to glmmTMB's diagonal covariance syntax. Preserve all other terms.
.mmPlusTMBFormula <- function(formula) {
  visit <- function(x) {
    if (!is.call(x)) return(x)
    if (identical(x[[1]],as.name("||")))
      return(as.call(list(as.name("diag"),as.call(list(as.name("|"),x[[2]],x[[3]])))))
    if (identical(x[[1]],as.name("(")) && length(x)==2L && is.call(x[[2]]) && identical(x[[2]][[1]],as.name("||")))
      return(visit(x[[2]]))
    as.call(lapply(as.list(x),visit))
  }
  stats::as.formula(visit(formula),env=environment(formula))
}

.mmPlusFitTMB <- function(jaspResults,dataset,options) {
  if (!requireNamespace("glmmTMB",quietly=TRUE)) stop(gettext("Install glmmTMB in the Flatpak developer library to use this backend."))
  family <- options$family
  link <- options$link
  ziOption <- if (is.null(options$mmTmbZI)) "none" else options$mmTmbZI
  dispOption <- if (is.null(options$mmTmbDisp)) "constant" else options$mmTmbDisp
  if (!ziOption %in% c("none","intercept","fixed","selected","drag") || !dispOption %in% c("constant","fixed","selected","drag","zero")) stop(gettext("Unknown distribution component option."))
  zi <- ziOption != "none"
  if (zi && !family %in% c("poisson","nbinom1","nbinom2","gamma"))
    stop(gettext("This interface supports zero inflation for Poisson and negative binomial, and a point mass at zero for hurdle Gamma."))
  if (dispOption != "constant" && family %in% c("poisson","bernoulli","binomial"))
    stop(gettext("The selected family has no independent dispersion component."))
  if (dispOption=="zero" && family!="gaussian") stop(gettext("Zero residual dispersion is available only for Gaussian models."))
  fam <- .mmPlusTMBFamily(family,link,zi)
  check <- options
  # Reuse the official data preparation for equivalent family supports.
  # The special supports below are checked explicitly before fitting.
  if (family %in% c("nbinom1","nbinom2")) check$family <- "poisson"
  if (family == "beta" || (family == "gamma" && zi)) check$family <- "gaussian"
  if (family == "binomial" && any(dataset[[options$dependentAggregation]] <= 0,na.rm=TRUE))
    stop(gettext("Number of trials must be strictly positive for all included rows."))
  dataset <- .mmCheckData(jaspResults,dataset,check,"GLMM")
  y <- dataset[[options$dependent]]
  if (family == "beta" && any(y <= 0 | y >= 1)) stop(gettext("Beta regression requires responses strictly between zero and one."))
  if (family == "gamma" && zi && any(y < 0)) stop(gettext("Hurdle Gamma requires non-negative responses."))
  if (family == "gamma" && zi && !any(y > 0)) stop(gettext("At least one strictly positive response is required."))
  options$factorContrast <- if (is.null(options$mmTmbContrast)) "sum" else options$mmTmbContrast
  if (!options$factorContrast %in% c("sum","treatment")) stop(gettext("Unknown contrast coding."))
  for (v in names(dataset)) if (is.factor(dataset[[v]])) dataset[[v]] <- droplevels(dataset[[v]])
  dataset <- .mmSetContrasts(dataset,options)
  structuredBlock <- .mmGroupStructuredBlocks(options)
  spec <- .mmModelFormula(options,dataset,expandUncorrelated=TRUE,structuredBlock=structuredBlock)
  data <- spec$dataset
  original <- stats::as.formula(spec$modelFormula,env=environment(.mmRankFit))
  if (!length(lme4::findbars(original))) stop(gettext("Specify at least one random-effects term."))
  struct <- .mmGroupRankStructure(original,data,options)
  rankOptions <- .mmGroupRankOptions(options,struct)
  fixedTerms <- attr(stats::terms(lme4::nobars(original)),"term.labels")
  variables <- unique(as.character(unlist(options$fixedVariables)))
  variables <- variables[variables %in% names(data)]
  ziForm <- .mmRankComponent(ziOption,fixedTerms,.mmRankOption(options,"mmTmbZITerms",""),variables,TRUE,dragTerms=options$mmTmbZIModelTerms,intercept=.mmRankOption(options,"mmTmbZIIntercept",TRUE))
  dispForm <- .mmRankComponent(dispOption,fixedTerms,.mmRankOption(options,"mmTmbDispTerms",""),variables,FALSE,dragTerms=options$mmTmbDispModelTerms,intercept=.mmRankOption(options,"mmTmbDispIntercept",TRUE))
  .mmTmbW <- if (family == "binomial") data[[options$dependentAggregation]] else rep(1,nrow(data))
  data$.mmPlusWeight <- .mmTmbW
  selection <- .mmRankSearch(struct,data,.mmTmbW,fam,ziForm,dispForm,rankOptions,as.numeric(data[[options$dependent]]))
  model <- selection$model
  form <- struct$form(if(is.finite(selection$rank)) selection$rank else 1L)
  ctl <- .mmRankControl(rankOptions,struct$kind=="rr")
  if (inherits(model,"glmmTMB") && struct$kind=="rr") attr(model,"mmPlusRR") <- list(block=struct$block,rank=selection$rank,q=struct$q,group=struct$group)
  blocks <- .mmRankBars(original)
  blockTable <- data.frame(block=seq_along(blocks),term=vapply(blocks,function(b) paste(deparse(b),collapse=" "),character(1)))
  predictorTable <- data.frame(index=seq_along(variables),predictor=variables)
  rankTable <- selection$table
  selection$group <- struct$group
  selection$model <- NULL
  list(model=list(full_model=model), removedMe=spec$removedMe, removedTe=spec$removedTe,
    addedRe=spec$addedRe, reLabels=spec$reLabels,
    rankSelection=selection,rankTable=rankTable,blockTable=blockTable,predictorTable=predictorTable,
    fitData=data,fitSpec=list(form=form,original=original,fam=fam,ziForm=ziForm,dispForm=dispForm,ctl=ctl,response=options$dependent),
    formulaText=paste(deparse(form),collapse=" "),ziText=paste(deparse(ziForm),collapse=" "),
    dispText=paste(deparse(dispForm),collapse=" "),
    success=if (family=="bernoulli") as.character(attr(dataset,"binomialSuccess")) else NULL)
}

.mmPlusTMBOutput <- function(jaspResults,options) {
  key <- "mmTmbResults"
  if (!is.null(jaspResults[[key]])) return()
  box <- createJaspContainer(gettext("Generalized Linear Mixed Model (glmmTMB)"))
  box$dependOn(optionsFromObject=jaspResults[["mmModel"]],options=c("mmTmbWald","mmTmbShowRE"))
  jaspResults[[key]] <- box
  state <- jaspResults[["mmModel"]]$object
  if (!is.null(state$error)) {box$setError(state$error);return()}
  if (.mmRankOption(options,"mmTmbCovariance","original")!="original") .mmPlusTable(box,"blocks",gettext("Random-effect Blocks"),state$blockTable,c(gettext("Block"),gettext("Random-effect term")))
  if(nrow(state$predictorTable) && (identical(options$mmTmbZI,"selected") || identical(options$mmTmbDisp,"selected"))) .mmPlusTable(box,"componentPredictors",gettext("Component Predictor Indices"),state$predictorTable,c(gettext("Index"),gettext("Predictor")))
  if (!is.null(state$rankTable)) {
    t <- .mmPlusTable(box,"rankSelection",gettext("Reduced-rank Covariance Selection"),state$rankTable)
    s <- state$rankSelection
    if (!is.null(s$group)) t$addFootnote(gettextf("Grouping factor: %s",s$group))
    t$addFootnote(gettextf("Random-effect design dimension: %d. Criterion: %s. Candidate ranks: %s.",s$q,s$criterion,paste(s$candidates,collapse=", ")))
    t$addFootnote(gettext("Only models with optimizer exit code zero, a positive-definite Hessian and finite log likelihood are eligible. Exact ties favour the lower rank. Parameter counts are for the selected covariance block only."))
    if(s$criterion=="CV") {
      t$addFootnote(gettextf("Identical %d-fold splits for all ranks. RMSE is pooled across held-out observations; grouped binomial proportions are weighted by their trial counts. Every fold must succeed.",s$folds))
      t$addFootnote(if(s$cvMode=="newGroups") gettext("Whole selected groups are held out; all random effects are set to zero for predictions. This is not a marginal predictive distribution integrated over random effects.") else gettext("Observations are held out within selected groups; predictions condition on random effects estimated from the training rows only."))
    }
  }
  if (!inherits(state$model$full_model,"glmmTMB")) {
    .mmPlusDiagnosticMessage(box,"noRank",gettext("Model Selection"),gettext("No eligible fitted model. Inspect the complete rank table and revise optimizer or initialization settings."))
    return(invisible(NULL))
  }
  m <- .mmPlusFullModel(jaspResults)
  ll <- stats::logLik(m)
  converged <- isTRUE(m$fit$convergence==0) && isTRUE(m$sdr$pdHess)
  fits <- data.frame(observations=stats::nobs(m),loglik=as.numeric(ll),df=as.numeric(attr(ll,"df")),AIC=stats::AIC(m),BIC=stats::BIC(m))
  tab <- .mmPlusTable(box,"fit",gettext("Fit Statistics"),fits,c(gettext("Observations"),gettext("Log likelihood"),"df","AIC","BIC"))
  tab$addFootnote(gettextf("Conditional family: %s; link: %s.",stats::family(m)$family,stats::family(m)$link))
  tab$addFootnote(gettextf("Conditional model: %s; zero component: %s; dispersion: %s.",state$formulaText,state$ziText,state$dispText))
  if (length(state$success)) tab$addFootnote(gettextf("Success level: %s.",state$success))
  if (!converged) tab$addFootnote(gettext("Optimizer or Hessian warning: likelihood and inference may be unreliable. Wald p-values are withheld."))
  for (message in unique(c(unlist(state$warnings),if (!isTRUE(m$fit$convergence==0)) m$fit$message)))
    if (length(message) && !is.na(message) && nzchar(message)) tab$addFootnote(as.character(message))
  for (g in seq_along(state$removedMe)) if (length(state$removedMe[[g]])) tab$addFootnote(gettextf("Removed random slopes for %s: %s.",names(state$removedMe)[g],paste(state$removedMe[[g]],collapse=", ")))
  for (g in seq_along(state$removedTe)) if (length(state$removedTe[[g]])) tab$addFootnote(gettextf("Removed random interaction terms for %s: %s.",names(state$removedTe)[g],paste(state$removedTe[[g]],collapse=", ")))
  co <- tryCatch(summary(m)$coefficients,error=function(e)e)
  if (inherits(co,"error")) .mmPlusDiagnosticMessage(box,"coefficientsMessage",gettext("Fixed Effects"),conditionMessage(co))
  else for (component in intersect(c("cond","zi","disp"),names(co))) {
    a <- co[[component]]
    if (is.null(a) || !nrow(a)) next
    # summary.glmmTMB gives estimate, standard error, z and p on link scales.
    a <- data.frame(term=rownames(a),estimate=as.numeric(a[,1]),se=as.numeric(a[,2]),z=as.numeric(a[,3]),p=if (converged) as.numeric(a[,4]) else NA_real_)
    label <- switch(component,cond=gettext("Conditional Fixed Effects"),zi=gettext("Zero Component Fixed Effects (Logit)"),disp=gettext("Dispersion Fixed Effects (Log Scale)"))
    t <- .mmPlusTable(box,paste0("coef_",component),label,a,c(gettext("Term"),gettext("Estimate"),"SE","z","p"),"p")
    if (component=="disp") t$addFootnote(gettext("For Gaussian, the log scale parameter is modelled; for Gamma, log shape; for NB1/NB2 and Beta, the family-specific log dispersion."))
  }
  wald <- if (is.null(options$mmTmbWald)) "3" else options$mmTmbWald
  if (wald %in% c("2","3")) {
    a <- tryCatch({if (!converged) stop(gettext("Wald tests require a successful optimizer and positive-definite Hessian.")); if (!requireNamespace("car",quietly=TRUE)) stop(gettext("car is required for omnibus Wald tests.")); car::Anova(m,type=as.integer(wald),component="cond")},error=function(e)e)
    if (inherits(a,"error")) .mmPlusDiagnosticMessage(box,"waldMessage",gettext("Conditional Wald Tests"),conditionMessage(a))
    else {
      z <- data.frame(term=rownames(a),chisq=as.numeric(a[["Chisq"]]),df=as.numeric(a[["Df"]]),p=as.numeric(a[["Pr(>Chisq)"]]))
      t <- .mmPlusTable(box,"wald",gettextf("Conditional Wald Tests (Type %s)",wald),z,c(gettext("Term"),gettext("Chi-square"),"df","p"),"p")
      t$addFootnote(gettext("Asymptotic Wald tests, not likelihood-ratio or bootstrap tests."))
    }
  }
  re <- tryCatch(.mmPlusREBlocks(m,TRUE),error=function(e)e)
  if (inherits(re,"error")) .mmPlusDiagnosticMessage(box,"varianceMessage",gettext("Random Effects Covariance"),conditionMessage(re))
  else for (g in seq_along(re)) {
    v <- as.matrix(re[[g]]); nm <- colnames(v)
    if (is.null(nm)) nm <- as.character(seq_len(ncol(v)))
    ij <- which(lower.tri(v,diag=TRUE),arr.ind=TRUE)
    sd <- sqrt(pmax(0,diag(v)))
    cor <- v[ij]/(sd[ij[,1]]*sd[ij[,2]])
    cor[!is.finite(cor)] <- NA_real_
    .mmPlusTable(box,paste0("covariance",g),paste(gettext("Random Effects Covariance"),names(re)[g]),data.frame(term1=nm[ij[,1]],term2=nm[ij[,2]],covariance=v[ij],correlation=cor),c(gettext("Term 1"),gettext("Term 2"),gettext("Covariance"),gettext("Correlation")))
  }
  if (isTRUE(options$mmTmbShowRE)) {
    rr <- tryCatch(.mmPlusREBlocks(m,FALSE),error=function(e)e)
    if (inherits(rr,"error")) .mmPlusDiagnosticMessage(box,"randomMessage",gettext("Random Effects Estimates"),conditionMessage(rr))
    else for (g in seq_along(rr)) {
      a <- rr[[g]]; k <- min(nrow(a),2000L)
      if (!k) next
      z <- data.frame(level=rownames(a)[seq_len(k)],a[seq_len(k),,drop=FALSE],check.names=FALSE)
      names(z) <- c("level",paste0("term",seq_len(ncol(a))))
      t <- .mmPlusTable(box,paste0("random",g),paste(gettext("Estimated Random Effects"),names(rr)[g]),z,c(gettext("Level"),colnames(a)))
      if (nrow(a)>k) t$addFootnote(gettext("Only the first 2000 levels are displayed; all levels enter the model and diagnostics."))
    }
  }
  invisible(NULL)
}

.mmPlusRunTMB <- function(jaspResults,dataset,options) {
  if (!.mmReady(options,"GLMM")) return(invisible(NULL))
  if (is.null(jaspResults[["mmModel"]])) {
    state <- createJaspState(); state$dependOn(.mmPlusDependencies("GLMM"))
    warnings <- character()
    ans <- tryCatch(withCallingHandlers(.mmPlusFitTMB(jaspResults,dataset,options),warning=function(w) {
      warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")
    }),error=function(e)list(error=conditionMessage(e)))
    ans$warnings <- unique(warnings)
    state$object <- ans; jaspResults[["mmModel"]] <- state
  }
  .mmPlusTMBOutput(jaspResults,options)
  if (is.null(jaspResults[["mmModel"]]$object$error) && inherits(jaspResults[["mmModel"]]$object$model$full_model,"glmmTMB")) {
    .mmFastDiagnosticOutput(jaspResults,options,"GLMM")
    .mmTmbPostOutput(jaspResults,options)
    .mmTmbNestedOutput(jaspResults,options)
  }
  invisible(NULL)
}
