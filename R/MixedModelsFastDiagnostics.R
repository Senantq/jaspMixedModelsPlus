# Conditional model diagnostics for merMod and glmmTMB.
# GPL >= 2. All default diagnostics are plug-in analytical diagnostics.
# No model refits, dense n-by-n matrices, or calls to performance/DHARMa.

.mmPlusIsTMB <- function(model) inherits(model, "glmmTMB")
.mmPlusFullModel <- function(jaspResults) {
  m <- jaspResults[["mmModel"]]$object$model$full_model
  if (!inherits(m, c("merMod", "glmmTMB")) && is.list(m) && length(m)) m <- m[[length(m)]]
  if (!inherits(m, c("merMod", "glmmTMB"))) stop(gettext("No supported fitted model is available."))
  m
}

.mmPlusMatrix <- function(model, component = "cond") {
  if (.mmPlusIsTMB(model)) stats::model.matrix(model, component = component)
  else lme4::getME(model, "X")
}

# Compute the log-dispersion predictor from the fitted coefficients. This avoids
# ambiguity between the Gamma shape, coefficient of variation and sigma.
# The TMB interface in this module fits fixed-effects-only dispersion models.
.mmPlusTMBDispersion <- function(model, family, n) {
  if (family %in% c("poisson", "binomial")) return(rep(1, n))
  b <- lme4::fixef(model)$disp
  if (!length(b) && family=="gaussian") {
    value <- stats::sigma(model)^2
    if (length(value)==1L && is.finite(value) && value>0) return(rep(value,n))
  }
  if (!length(b) || any(!is.finite(b))) stop(gettext("Dispersion coefficients are unavailable."))
  if (length(lme4::findbars(stats::formula(model, component = "disp")))) stop(gettext("Random effects in the dispersion component are not supported by this analytical adapter."))
  if (length(b) == 1L && identical(names(b), "(Intercept)"))
    eta <- rep(unname(b), n)
  else {
    X <- .mmPlusMatrix(model, "disp")
    if (nrow(X) != n || !all(names(b) %in% colnames(X))) stop(gettext("Cannot align the dispersion design matrix."))
    eta <- as.numeric(X[, names(b), drop = FALSE] %*% b)
  }
  switch(family, gaussian = exp(2 * eta), gamma = exp(-eta), exp(eta))
}

.mmFastConditionalData <- function(model, seed) {
  tmb <- .mmPlusIsTMB(model)
  fam <- .rpFamilyName(stats::family(model)$family)
  if (!fam %in% c("gaussian", "gamma", "inverseGaussian", "poisson", "binomial", "nbinom1", "nbinom2", "beta"))
    stop(gettextf("Analytical conditional diagnostics are unavailable for family %s.", fam))
  frame <- stats::model.frame(model)
  y <- stats::model.response(frame)
  n <- nrow(frame)
  if (tmb) {
    # For in-sample predictions, avoid newdata, newparams and covariance prediction.
    mu <- as.numeric(stats::predict(model, type = "conditional", fast = TRUE))
    zi <- if (length(lme4::fixef(model)$zi)) as.numeric(stats::predict(model, type = "zprob", fast = TRUE)) else rep(0, n)
    phi <- .mmPlusTMBDispersion(model, fam, n)
  } else {
    mu <- as.numeric(stats::fitted(model)); zi <- rep(0, n)
    phi <- if (fam %in% c("gaussian", "gamma", "inverseGaussian")) stats::sigma(model)^2 else
      if (fam == "nbinom2") lme4::getME(model, "glmer.nb.theta") else 1
    phi <- rep_len(phi, n)
  }
  w <- stats::model.weights(frame)
  if (is.null(w)) w <- rep(1, n)
  if (length(mu) != n || length(zi) != n || length(w) != n || any(!is.finite(w) | w < 0))
    stop(gettext("Unable to align fitted observations and weights."))
  keep <- w > 0
  trials <- precision <- rep(1, n)
  if (fam == "binomial") {
    if (is.matrix(y)) {
      if (ncol(y) != 2 || any(w[keep] != 1)) stop(gettext("Weighted binomial count matrices are not supported."))
      trials <- rowSums(y); y <- y[, 1]; keep <- keep & trials > 0
    } else {
      if (is.factor(y)) y <- as.integer(y) - 1L
      trials <- w; y <- as.numeric(y) * trials
    }
  } else if (fam == "gaussian" && !tmb) {
    precision <- w
  } else if (any(w[keep] != 1)) {
    stop(gettext("Non-unit likelihood weights are unsupported for this family/backend."))
  }
  if (!any(keep)) stop(gettext("No positive-weight observations."))
  d <- .rpConditionalData(as.numeric(y)[keep], mu[keep], fam, phi = phi[keep],
    precision = precision[keep], trials = trials[keep], zi = zi[keep], seed = seed)
  if (!isTRUE(d$valid)) return(d)
  d$index <- which(keep); d$row <- rownames(frame)[keep]
  d$mu <- mu[keep]; d$phi <- phi[keep]; d$precision <- precision[keep]
  d$trials <- trials[keep]; d$ziProbability <- zi[keep]
  d
}

.mmPlusREBlocks <- function(model, variance = FALSE) {
  if (.mmPlusIsTMB(model)) {
    r <- if (variance) lme4::VarCorr(model) else lme4::ranef(model, condVar = FALSE)
    r <- lapply(intersect(c("cond", "zi", "disp"), names(r)), function(k) {
      x <- r[[k]]
      if (!length(x)) return(list())
      names(x) <- paste(k, names(x), sep = ": ")
      x
    })
    do.call(c, r)
  } else if (variance) lme4::VarCorr(model) else lme4::ranef(model, condVar = FALSE)
}

.mmFastStructuralRows <- function(model) {
  row <- .rpDiagnosticRow
  tmb <- .mmPlusIsTMB(model)
  if (tmb) {
    code <- model$fit$convergence
    messages <- model$fit$message
    pd <- model$sdr$pdHess
    # A numerical boundary indicator, not a significance test.
    blocks <- .mmPlusREBlocks(model, TRUE)
    rr <- attr(model,"mmPlusRR")
    singular <- if (length(blocks)) any(vapply(seq_along(blocks), function(i) {
      m <- blocks[[i]]
      if (any(!is.finite(m))) return(TRUE)
      v <- eigen(as.matrix(m), symmetric = TRUE, only.values = TRUE)$values
      isRR <- !is.null(rr) && (if (!is.null(rr$group)) identical(names(blocks)[i],paste("cond",rr$group,sep=": ")) else i==rr$block)
      expected <- if (isRR) rr$rank else length(v)
      if (expected>length(v) || expected<1) return(TRUE)
      max(v) < 1e-10 || min(v) < -1e-6*max(abs(v)) || v[expected] / max(v) < 1e-6
    }, logical(1))) else NA
    b <- lme4::fixef(model)
    dropped <- sum(vapply(b, function(x) sum(!is.finite(x)), integer(1)))
    # nlminb's successful messages are informational; do not flag all messages.
    nMessages <- if (length(code) == 1L && isTRUE(code != 0)) length(messages) else 0L
  } else {
    opt <- model@optinfo; code <- opt$conv$opt
    nMessages <- length(opt$conv$lme4$messages)
    singular <- lme4::isSingular(model)
    h <- opt$derivs$Hessian
    pd <- if (is.matrix(h) && all(is.finite(h))) tryCatch({chol((h + t(h))/2); TRUE}, error = function(e) FALSE) else NA
    dropped <- length(attr(lme4::getME(model, "X"), "col.dropped"))
  }
  if (length(pd) != 1L) pd <- NA
  rbind(
    row(gettext("Optimizer convergence"), gettext("Optimizer exit code equals zero"),
      if (length(code) == 1L) code else NA_real_, "0", assessment = if (length(code) != 1L || is.na(code)) gettext("Not assessed") else if (code == 0) gettext("Satisfied") else gettext("Violated")),
    row(gettext("Optimizer warnings"), gettext("No recorded optimizer warnings"), nMessages, "0", assessment = if (nMessages) gettext("Potential issue") else gettext("No warning recorded")),
    row(gettext("Random-effects singularity"), gettext("Random-effects covariance is away from the numerical boundary relative to its specified rank"), as.numeric(singular), "0",
      assessment = if (is.na(singular)) gettext("Not assessed") else if (singular) gettext("Potential issue") else gettext("No singularity detected")),
    row(gettext("Stored Hessian"), gettext("Available optimizer Hessian is positive definite"), as.numeric(pd), "1",
      assessment = if (is.na(pd)) gettext("Not assessed") else if (pd) gettext("Satisfied") else gettext("Potential issue")),
    row(gettext("Design rank"), gettext("No non-estimable fixed-effect coefficients detected"), dropped, "0",
      assessment = if (dropped) gettext("Violated") else gettext("No issue detected")))
}

# GVIF from the coefficient correlation matrix, grouping columns by model term.
# No auxiliary regressions. The adjusted VIF is GVIF^(1/(2*df)); for df=1 it
# is sqrt(VIF), not VIF. The squared adjusted value makes thresholds comparable.
.mmPlusVIF <- function(model) {
  tmb <- .mmPlusIsTMB(model)
  vv <- stats::vcov(model)
  if (!tmb) vv <- list(cond = vv)
  ans <- list()
  for (component in intersect(c("cond", "zi", "disp"), names(vv))) {
    V <- as.matrix(vv[[component]])
    if (!nrow(V)) next
    X <- .mmPlusMatrix(model, component)
    ids <- attr(X, "assign")
    # Retain exact term groups when available, otherwise label coefficient-wise.
    labs <- if (tmb) tryCatch(attr(stats::terms(model, component = component), "term.labels"), error = function(e) NULL) else attr(stats::terms(model, fixed.only = TRUE), "term.labels")
    pos <- match(colnames(V), colnames(X))
    if (is.null(colnames(V)) || anyNA(pos)) stop(gettext("Cannot align the fixed-effect covariance and design matrix."))
    term <- colnames(V)
    if (length(ids) == ncol(X) && length(labs) && max(ids, 0) <= length(labs))
      term <- c("(Intercept)", labs)[ids[pos] + 1L]
    use <- colnames(V) != "(Intercept)"
    V <- V[use, use, drop = FALSE]; term <- term[use]
    if (!nrow(V)) next
    if (any(!is.finite(V)) || any(diag(V) <= 0)) stop(gettext("The coefficient covariance is not finite and positive on its diagonal."))
    C <- stats::cov2cor(V)
    logdet <- function(A) if (!nrow(A)) 0 else 2 * sum(log(diag(chol(A))))
    # Schur complement identity: avoid a separate large determinant per term.
    Cinv <- chol2inv(chol(C))
    groups <- split(seq_len(nrow(C)), term)
    for (k in names(groups)) {
      i <- groups[[k]]
      logv <- max(0, logdet(C[i, i, drop = FALSE]) + logdet(Cinv[i, i, drop = FALSE]))
      adj <- exp(logv / length(i))
      ans[[length(ans) + 1L]] <- data.frame(component = component, term = k, df = length(i),
        gvif = exp(logv), adjusted = sqrt(adj), comparable = adj,
        assessment = if (adj >= 10) gettext("High collinearity (heuristic)") else if (adj >= 5) gettext("Potential issue (heuristic)") else gettext("Below heuristic threshold"))
    }
  }
  if (!length(ans)) stop(gettext("No non-intercept fixed-effect coefficients."))
  do.call(rbind, ans)
}

# Shared fitted-value bins. All valid observations enter bin summaries.
.mmPlusBins <- function(d, bins = 20L) {
  keep <- is.finite(d$pearson) & d$variance > 0
  if (!any(keep)) stop(gettext("No non-degenerate conditional residuals."))
  x <- d$mean[keep]; y <- d$y[keep]; r <- d$pearson[keep]; v <- d$variance[keep]
  cuts <- unique(stats::quantile(x, seq(0, 1, length.out = bins + 1L), names = FALSE))
  id <- if (length(cuts) < 2L) rep(1L, length(x)) else cut(x, cuts, include.lowest = TRUE, labels = FALSE)
  a <- rowsum(cbind(n = 1, fitted = x, observed = y, raw = y - x, variance = v, pearson = r, squared = r^2), id)
  z <- a[, "n"]
  data.frame(n = z, fitted = a[, "fitted"]/z, observed = a[, "observed"]/z,
    raw = a[, "raw"]/z, pearson = a[, "pearson"]/z, squared = a[, "squared"]/z,
    bound = stats::qnorm(.975) * sqrt(a[, "variance"])/z, row.names = NULL)
}

.mmPlusCDF <- function(d, q) {
  mu <- d$mu; phi <- d$phi; disp <- phi/d$precision
  F <- switch(d$family,
    gaussian = stats::pnorm(q, mu, sqrt(disp)),
    gamma = stats::pgamma(q, shape = 1/disp, scale = mu*disp),
    inverseGaussian = .rpInverseGaussianCDF(rep_len(q, d$n), mu, disp),
    poisson = stats::ppois(q, mu), binomial = stats::pbinom(q, d$trials, mu),
    nbinom1 = stats::pnbinom(q, size = mu/phi, mu = mu),
    nbinom2 = stats::pnbinom(q, size = phi, mu = mu),
    beta = stats::pbeta(q, mu*phi, (1-mu)*phi))
  (1-d$ziProbability)*F + d$ziProbability*(q >= 0)
}

.mmPlusPredictive <- function(d) {
  # At most 61 vectorised CDF evaluations; no dense response simulations.
  # Include observed tails and fitted-scale anchors even under poor fit.
  grid <- unique(sort(c(stats::quantile(d$y, seq(0, 1, length.out = 41), names = FALSE),
    stats::quantile(d$mean, seq(0, 1, length.out = 19), names = FALSE),
    if (d$discrete || d$zi) 0 else numeric())))
  if (d$discrete) grid <- unique(sort(floor(grid)))
  if (length(grid) < 2L) grid <- c(grid[1]-1, grid[1], grid[1]+1)
  data.frame(x = grid, observed = stats::ecdf(d$y)(grid),
    expected = vapply(grid, function(q) mean(.mmPlusCDF(d, q)), numeric(1)))
}

.mmPlusRandomResponse <- function(d) {
  n <- d$n; mu <- d$mu; phi <- d$phi; v <- phi/d$precision
  y <- switch(d$family,
    gaussian = stats::rnorm(n, mu, sqrt(v)),
    gamma = stats::rgamma(n, shape = 1/v, scale = mu*v),
    inverseGaussian = {
      a <- mu*v*stats::rnorm(n)^2/2
      x <- mu/(1+a+sqrt(a*(2+a)))
      ifelse(stats::runif(n) <= mu/(mu+x), x, mu^2/x)
    },
    poisson = stats::rpois(n, mu), binomial = stats::rbinom(n, d$trials, mu),
    nbinom1 = stats::rnbinom(n, size = mu/phi, mu = mu),
    nbinom2 = stats::rnbinom(n, size = phi, mu = mu),
    beta = stats::rbeta(n, mu*phi, (1-mu)*phi))
  if (d$zi) y[stats::runif(n) < d$ziProbability] <- 0
  y
}

# Optional fixed-parameter, conditional simulations. Store summaries only.
# These reference intervals are not calibrated hypothesis tests after fitting.
.mmPlusSimulation <- function(d, nsim, seed, grid = NULL) {
  nsim <- max(20L, min(2000L, as.integer(nsim)))
  ok <- d$variance > 0 & is.finite(d$pearson)
  if (!any(ok)) stop(gettext("No non-degenerate conditional residuals."))
  .rpWithSeed(seed, function() {
    ratios <- zeros <- numeric(nsim)
    envelope <- if (!is.null(grid)) matrix(NA_real_, nrow = length(grid), ncol = nsim) else NULL
    for (s in seq_len(nsim)) {
      y <- .mmPlusRandomResponse(d)
      ratios[s] <- mean((y[ok]-d$mean[ok])^2/d$variance[ok])
      zeros[s] <- sum(y == 0)
      if (!is.null(grid)) envelope[, s] <- stats::ecdf(y)(grid)
    }
    list(dispersion = ratios, zeros = zeros,
      lower = if (!is.null(grid)) apply(envelope, 1, stats::quantile, probs = .025, names = FALSE) else NULL,
      upper = if (!is.null(grid)) apply(envelope, 1, stats::quantile, probs = .975, names = FALSE) else NULL)
  })
}

# Working fixed-effects leverage and one-step Cook proxy. Random effects,
# dispersion and zero-inflation parameters are held fixed. This is not exact
# leave-one-out influence for the complete mixed model. Use blocks of rows.
.mmPlusInfluence <- function(model, d, chunk = 8192L) {
  X <- .mmPlusMatrix(model)
  b <- lme4::fixef(model); if (.mmPlusIsTMB(model)) b <- b$cond
  if (!all(names(b) %in% colnames(X))) stop(gettext("Cannot align the conditional coefficient design."))
  if (!identical(colnames(X), names(b))) X <- X[, names(b), drop = FALSE]
  p <- ncol(X)
  if (!p || p > 500L) stop(gettext("Working influence is limited to 1-500 fixed-effect columns to bound computational cost."))
  if (any(!is.finite(b))) stop(gettext("Non-estimable conditional coefficients."))
  fam <- stats::family(model)
  eta <- as.numeric(stats::predict(model, type = "link"))[d$index]
  derivative <- fam$mu.eta(eta) * (1-d$ziProbability)
  if (d$family == "binomial") derivative <- derivative*d$trials
  w <- ifelse(d$variance > 0, derivative^2/d$variance, 0)
  if (any(!is.finite(w))) stop(gettext("Non-finite working weights."))
  H <- matrix(0, p, p)
  blocks <- seq.int(1L, d$n, by = chunk)
  for (start in blocks) {
    i <- start:min(d$n, start+chunk-1L)
    Z <- as.matrix(X[d$index[i], , drop = FALSE])*sqrt(w[i])
    H <- H+crossprod(Z)
  }
  R <- chol(H); h <- numeric(d$n)
  for (start in blocks) {
    i <- start:min(d$n, start+chunk-1L)
    Z <- as.matrix(X[d$index[i], , drop = FALSE])*sqrt(w[i])
    # H = R'R; diag(Z H^-1 Z') = rowSums((Z R^-1)^2).
    h[i] <- colSums(backsolve(R, t(Z), transpose = TRUE)^2)
  }
  h <- pmax(0, pmin(1, h))
  cook <- ifelse(h < 1-1e-10, d$pearson^2*h/(p*(1-h)^2), NA_real_)
  data.frame(row = d$row, leverage = h, residual = d$pearson,
    quantile = d$quantile, cook = cook,
    flagged = is.finite(cook) & cook > 4/d$n, stringsAsFactors = FALSE)
}

.mmPlusREQQ <- function(model) {
  r <- .mmPlusREBlocks(model, FALSE)
  out <- list()
  for (g in seq_along(r)) for (j in seq_len(ncol(r[[g]]))) {
    v <- sort(r[[g]][[j]]); v <- v[is.finite(v)]
    if (length(v) < 2L) next
    out[[length(out)+1L]] <- data.frame(group = paste(names(r)[g], colnames(r[[g]])[j], sep = " / "),
      expected = stats::qnorm(stats::ppoints(length(v))), observed = v)
  }
  if (!length(out)) stop(gettext("No random-effect series with at least two finite levels."))
  do.call(rbind, out)
}

.mmPlusSubset <- function(n, cap, seed, force = integer()) {
  if (n <= cap) return(seq_len(n))
  force <- unique(force[is.finite(force) & force >= 1 & force <= n])
  force <- head(force, cap)
  if (length(force) == cap) return(force)
  other <- setdiff(seq_len(n), force)
  sort(c(force, .rpWithSeed(seed, function() other[sample.int(length(other), cap-length(force))])))
}

.mmDrawFastDiagnostic <- function(data, kind) {
  g <- ggplot2::ggplot; aes <- ggplot2::aes
  p <- switch(kind,
    predictorNumeric = return(.mmPlusDrawPredictor(data)),
    predictorFactor = return(.mmPlusDrawPredictor(data)),
    lagDependence = return(.plusDrawLagCorrelation(data)),
    qq = g(data, aes(expected, observed))+ggplot2::geom_abline(slope=1, intercept=0, linetype=2)+ggplot2::geom_point(size=1)+ggplot2::labs(x=gettext("Theoretical normal quantiles"), y=gettext("Conditional quantile residuals")),
    uniformqq = g(data, aes(expected, observed))+ggplot2::geom_abline(slope=1, intercept=0, linetype=2)+ggplot2::geom_point(size=1)+ggplot2::labs(x=gettext("Theoretical uniform quantiles"), y=gettext("Conditional PIT")),
    pit = g(data, aes(midpoint, frequency))+ggplot2::geom_col(width=.095)+ggplot2::geom_hline(yintercept=.1, linetype=2)+ggplot2::labs(x="PIT", y=gettext("Relative frequency")),
    normal = g(data, aes(midpoint, density))+ggplot2::geom_col(aes(width=width))+ggplot2::stat_function(fun=stats::dnorm, linetype=2)+ggplot2::labs(x=gettext("Conditional quantile residual"), y=gettext("Density")),
    residual = g(data$points, aes(fitted, residual))+ggplot2::geom_hline(yintercept=0, linetype=2)+ggplot2::geom_point(alpha=.35, size=1)+ggplot2::geom_line(data=data$bins, aes(fitted, pearson), inherit.aes=FALSE, linewidth=.8)+ggplot2::labs(x=gettext("Fitted conditional mean"), y=gettext("Pearson residual")),
    variance = g(data, aes(fitted, squared))+ggplot2::geom_hline(yintercept=1, linetype=2)+ggplot2::geom_line()+ggplot2::geom_point(aes(size=n))+ggplot2::labs(x=gettext("Fitted conditional mean"), y=gettext("Mean squared Pearson residual"), size="n"),
    calibration = g(data, aes(fitted, raw))+ggplot2::geom_hline(yintercept=0, linetype=2)+ggplot2::geom_errorbar(aes(ymin=-bound, ymax=bound), width=0, alpha=.5)+ggplot2::geom_point(aes(size=n))+ggplot2::labs(x=gettext("Mean fitted response"), y=gettext("Mean observed minus fitted"), size="n", caption=gettext("Bars: plug-in 95% reference limits about zero, conditional independence assumed.")),
    predictive = {
      p <- g(data, aes(x=x))
      if (all(c("lower","upper") %in% names(data))) p <- p+ggplot2::geom_ribbon(aes(ymin=lower,ymax=upper), alpha=.2)
      p+ggplot2::geom_step(aes(y=observed, linetype=gettext("Observed")))+ggplot2::geom_line(aes(y=expected, linetype=gettext("Fitted")))+ggplot2::labs(x=gettext("Response"), y=gettext("Cumulative probability"), linetype=NULL, caption=gettext("Conditional plug-in distribution; the simulation ribbon, when selected, is pointwise."))
    },
    influence = g(data, aes(leverage, residual, colour=flagged))+ggplot2::geom_hline(yintercept=0, linetype=2)+ggplot2::geom_point(alpha=.55)+ggplot2::labs(x=gettext("Working fixed-effects leverage"), y=gettext("Pearson residual"), colour=gettext("Cook proxy > 4/n")),
    reqq = g(data, aes(expected, observed))+ggplot2::geom_point(size=1)+ggplot2::stat_qq_line(aes(sample=observed), inherit.aes=FALSE, linetype=2)+ggplot2::facet_wrap(~group, scales="free_y")+ggplot2::labs(x=gettext("Normal quantiles"), y=gettext("Estimated random effect")),
    vif = g(data, aes(x=reorder(term, comparable), y=comparable))+ggplot2::geom_col()+ggplot2::geom_hline(yintercept=c(5,10), linetype=2)+ggplot2::coord_flip()+ggplot2::facet_wrap(~component, scales="free_y")+ggplot2::labs(x=gettext("Term"), y=gettext("GVIF^(1/df)")),
    dispersion = {
      if (is.null(data$sim)) g(data.frame(label=gettext("Observed"), value=data$observed), aes(label, value))+ggplot2::geom_col()+ggplot2::geom_hline(yintercept=1, linetype=2)+ggplot2::labs(x=NULL,y=gettext("Mean squared Pearson residual"))
      else g(data.frame(value=data$sim), aes(value))+ggplot2::geom_histogram(bins=30)+ggplot2::geom_vline(xintercept=data$observed, linewidth=1)+ggplot2::labs(x=gettext("Simulated mean squared Pearson residual"), y=gettext("Frequency"), caption=gettext("Line: observed value; conditional plug-in simulations, without refitting."))
    }, stop("Unknown diagnostic plot."))
  p+ggplot2::theme_bw()
}

.mmPlusTable <- function(box, key, title, data, titles = names(data), pcols = character()) {
  tab <- createJaspTable(title); box[[key]] <- tab
  for (i in seq_along(data)) tab$addColumnInfo(name=names(data)[i], title=titles[i],
    type=if (names(data)[i] %in% pcols) "pvalue" else if (is.numeric(data[[i]])) "number" else "string")
  tab$setData(data)
  tab
}
.mmPlusDiagnosticMessage <- function(box, key, title, message) {
  tab <- createJaspTable(title); box[[key]] <- tab
  tab$addColumnInfo(name="message", title=gettext("Assessment"), type="string")
  tab$setData(data.frame(message=as.character(message)))
  invisible(NULL)
}

.mmFastDiagnosticOutput <- function(jaspResults, options, type) {
  keys <- c("mmFastAssumptions", "mmFastQQ", "mmFastResidualFitted", "mmFastPITHist", "mmFastCalibration",
    "mmFastVIF", "mmFastVariance", "mmFastInfluence", "mmFastREQQ", "mmFastPredictive", "mmFastDispersion", "mmFastPredictors", "mmFastDependence")
  yes <- function(k) {
    if (k %in% c("mmFastVariance","mmFastDispersion") && identical(options$family,"bernoulli")) return(FALSE)
    if (k %in% c("mmFastPITHist","mmFastDispersion")) return(isTRUE(options[[k]]) && !isTRUE(options$mmFastAll))
    isTRUE(options[[k]]) || (k %in% keys && isTRUE(options$mmFastAll))
  }
  if (!any(vapply(keys, yes, logical(1))) || !is.null(jaspResults[["fastConditionalDiagnostics"]])) return()
  box <- createJaspContainer(gettext("Conditional Model Diagnostics"))
  box$dependOn(optionsFromObject=jaspResults[["mmModel"]], options=c(keys,"mmFastAll","mmFastSeed","mmFastMaxPoints","mmFastSimulate","mmFastNSim","mmFastResidualScale","mmFastOrderMode","mmFastOrderVariable","mmFastMaxLag"))
  jaspResults[["fastConditionalDiagnostics"]] <- box
  model <- tryCatch(.mmPlusFullModel(jaspResults), error=function(e)e)
  if (inherits(model,"error")) {box$setError(conditionMessage(model)); return()}
  seed <- if (is.null(options$mmFastSeed)) 42L else options$mmFastSeed
  cap <- if (is.null(options$mmFastMaxPoints)) 4000L else max(100L,min(50000L,as.integer(options$mmFastMaxPoints)))
  nsim <- if (is.null(options$mmFastNSim)) 100L else options$mmFastNSim
  scale <- if (is.null(options$mmFastResidualScale)) "auto" else options$mmFastResidualScale
  # Q-Q plots always use normal-equivalent quantile residuals.
  # The old residual reference scale is retained only for legacy histograms.
  useNormal <- function(d) scale == "normal" || (scale == "auto" && d$family == "gaussian" && !d$zi)
  cached <- function(key, fun, deps=character()) {
    name <- paste0("mmPlusDiagnosticState_",key)
    state <- jaspResults[[name]]
    if (is.null(state)) {
      state <- createJaspState()
      state$dependOn(optionsFromObject=jaspResults[["mmModel"]], options=deps)
      state$object <- tryCatch(list(value=fun()), error=function(e)list(error=conditionMessage(e)))
      jaspResults[[name]] <- state
    }
    val <- state$object
    if (!is.null(val$error)) stop(val$error, call.=FALSE)
    val$value
  }
  attempt <- function(key,title,fun) tryCatch(fun(),error=function(e) .mmPlusDiagnosticMessage(box,paste0(key,"Message"),title,conditionMessage(e)))
  draw <- function(key,title,data,kind,width=480,height=320) {
    plot <- createJaspPlot(title,width=width,height=height); box[[key]] <- plot
    plot$plotObject <- jaspGraphs::createJaspPlotRecipe(fun="jaspMixedModelsPlus:::.mmDrawFastDiagnostic",args=list(data=data,kind=kind))
  }
  core <- function() cached("core",function() .mmFastConditionalData(model,seed),"mmFastSeed")
  valid <- function() {d <- core(); if (!isTRUE(d$valid)) stop(gettext("Response outside the fitted family support.")); d}
  bins <- function() cached("bins",function() .mmPlusBins(valid()),"mmFastSeed")
  predictive <- function() cached("predictive",function() .mmPlusPredictive(valid()),"mmFastSeed")
  # Share a single set of optional simulations whenever predictive or dispersion
  # outputs request them. Keep grid and seed independent of selected panels.
  sim <- function() cached("simulations",function() .mmPlusSimulation(valid(),nsim,seed,predictive()$x),c("mmFastSeed","mmFastNSim"))
  note <- gettext("Conditional on fitted random effects and estimated parameters. Reference values are descriptive; they do not establish that assumptions hold. No refitting is performed.")

  if (yes("mmFastAssumptions")) attempt("assumptions",gettext("Assumption summary"),function() {
    rows <- cached("structure",function() .mmFastStructuralRows(model))
    extra <- tryCatch({d <- core(); .rpFastRows(d, if (isTRUE(d$valid)) cached("metrics",function() .rpConditionalMetrics(d),"mmFastSeed") else NULL)},error=function(e) .rpDiagnosticRow(gettext("Conditional distribution"),conditionMessage(e),assessment=gettext("Not assessed")))
    rows <- rbind(rows,extra)
    if (yes("mmFastSimulate")) {
      ss <- tryCatch(sim(), error=function(e)e)
      if (!inherits(ss,"error")) {
        dd <- valid()
        if (!dd$individualBernoulli) {
          value <- mean(dd$pearson[is.finite(dd$pearson)]^2)
          lim <- stats::quantile(ss$dispersion,c(.025,.975),names=FALSE)
          i <- which(rows$check == gettext("Conditional variance"))
          if (length(i) && is.finite(value) && all(is.finite(lim))) rows$assessment[i] <- if (value < lim[1] || value > lim[2]) gettext("Outside conditional plug-in reference") else gettext("Inside conditional plug-in reference")
        }
        if (!is.null(dd$pzero) && !dd$individualBernoulli) {
          lim <- stats::quantile(ss$zeros,c(.025,.975),names=FALSE)
          i <- which(rows$check == gettext("Zero frequency"))
          if (length(i)) rows$assessment[i] <- if (sum(dd$y == 0) < lim[1] || sum(dd$y == 0) > lim[2]) gettext("Outside conditional plug-in reference") else gettext("Inside conditional plug-in reference")
        }
      } else rows <- rbind(rows,.rpDiagnosticRow(gettext("Simulation reference"),conditionMessage(ss),assessment=gettext("Not assessed")))
    }
    rows$p <- NULL
    tab <- .mmPlusTable(box,"assumptions",gettext("Conditional Assumptions and Estimation"),rows,
      c(gettext("Check"),gettext("Assumption / criterion"),gettext("Statistic"),gettext("Reference"),gettext("Assessment")))
    tab$addFootnote(note)
  })
  if (yes("mmFastVIF")) attempt("vif",gettext("Multicollinearity"),function() {
    v <- cached("vif",function() .mmPlusVIF(model))
    v$tolerance <- 1/v$comparable
    tab <- .mmPlusTable(box,"vifTable",gettext("Multicollinearity"),v,c(gettext("Component"),gettext("Term"),"df","GVIF","GVIF^(1/(2df))","GVIF^(1/df)",gettext("Assessment"),gettext("Reciprocal VIF-equivalent")))
    tab$addFootnote(gettext("Thresholds 5 and 10 apply to GVIF^(1/df), a VIF-equivalent descriptive index; these are heuristics, not tests."))

  })
  if (yes("mmFastQQ")) attempt("qq",gettext("Conditional Q-Q plot"),function() {
    d <- valid(); r <- cached("sortedPIT",function() sort(d$pit),"mmFastSeed")
    idx <- unique(round(seq(1,length(r),length.out=min(length(r),cap))))
    p <- (idx-.5)/length(r); obs <- r[idx]
    p <- stats::qnorm(p); obs <- stats::qnorm(pmin(1-1e-15,pmax(1e-15,obs)))
    draw("qq",gettext("Quantile Residual Q-Q Plot"),data.frame(expected=p,observed=obs),"qq")
  })
  if (yes("mmFastPITHist")) attempt("distribution",gettext("Residual distribution"),function() {
    d <- valid()
    if (useNormal(d)) {
      h <- graphics::hist(d$quantile,breaks=30,plot=FALSE)
      draw("distribution",gettext("Quantile Residual Distribution"),data.frame(midpoint=h$mids,density=h$density,width=diff(h$breaks)),"normal")
    } else {
      h <- graphics::hist(d$pit,breaks=seq(0,1,.1),plot=FALSE,include.lowest=TRUE)
      draw("distribution",gettext("Probability Integral Transform"),data.frame(midpoint=h$mids,frequency=h$counts/d$n),"pit")
    }
  })
  if (yes("mmFastResidualFitted")) attempt("linearity",gettext("Mean specification"),function() {
    d <- valid(); idx <- .mmPlusSubset(d$n,cap,seed)
    draw("residual",gettext("Conditional Residuals vs Fitted"),list(points=data.frame(fitted=d$mean[idx],residual=d$pearson[idx]),bins=bins()),"residual")
  })
  if (yes("mmFastPredictors")) attempt("predictors",gettext("Residuals vs. predictors"),function() {
    d <- valid()
    v <- cached("predictorResiduals",function() .mmPlusResidualPredictors(model,d,cap,seed),c("mmFastSeed","mmFastMaxPoints"))
    for (i in seq_along(v)) {
      a <- v[[i]]; title <- gettextf("Residuals vs. %s",a$label)
      if(a$kind=="predictorFactor") {
        tab <- .mmPlusTable(box,paste0("predictorSummary",i),title,a$summary,
          c(gettext("Level"),"n",gettext("Mean"),"Q1",gettext("Median"),"Q3"))
        tab$addFootnote(gettext("All eligible observations. Quartiles describe residual spread, not uncertainty."))
        if(nrow(a$summary)>40L) next
      }
      draw(paste0("predictor",i),title,a,a$kind,height=if(a$kind=="predictorFactor") max(320,25*nrow(a$summary)+100) else 320)
    }
  })
  if (yes("mmFastDependence")) attempt("dependence",gettext("Residual dependence"),function() {
    d <- valid(); mode <- .mmRankOption(options,"mmFastOrderMode","none")
    variable <- .mmRankOption(options,"mmFastOrderVariable","")
    maxLag <- .mmRankOption(options,"mmFastMaxLag",10L)
    dep <- cached("residualDependence",function() .mmPlusResidualDependence(model,d,mode,variable,maxLag),
      c("mmFastSeed","mmFastOrderMode","mmFastOrderVariable","mmFastMaxLag"))
    tab <- .mmPlusTable(box,"withinGroupDependence",gettext("Within-group Residual Dependence"),dep$summary,
      c(gettext("Grouping factor"),gettext("Groups with pairs"),gettext("Directed pairs"),gettext("Correlation")))
    tab$addFootnote(gettext("Pearson correlation across distinct residual pairs within each grouping factor; larger groups contribute more pairs. This is descriptive, not an ICC estimate or an independence test. Crossed factors are examined separately."))
    if(length(dep$lag)) for(i in seq_along(dep$lag)) {
      a <- dep$lag[[i]]; title <- gettextf("Lagged residual dependence: %s",names(dep$lag)[i])
      if(!nrow(a$data)) {
        .mmPlusDiagnosticMessage(box,paste0("lagMissing",i),title,gettext("No usable ordered pairs. Check group sizes and tied or invalid order values.")); next
      }
      t <- .mmPlusTable(box,paste0("lagTable",i),title,a$data,c(gettext("Lag"),gettext("Pairs"),gettext("Correlation")))
      t$addFootnote(gettextf("Usable groups: %d; groups excluded for tied or invalid values: %d. Correlations never pair observations across groups. Lag counts included observation positions; no calibrated p-values.",a$includedGroups,a$excludedGroups))
      draw(paste0("lagPlot",i),title,a$data,"lagDependence")
    }
  })
  if (yes("mmFastVariance")) attempt("variance",gettext("Conditional variance"),function() {
    d <- valid(); if (d$individualBernoulli) stop(gettext("No independent Bernoulli dispersion parameter; use binned residuals instead."))
    draw("variance",gettext("Conditional Variance Pattern"),bins(),"variance")
  })
  if (yes("mmFastCalibration")) attempt("calibration",gettext("Binned residuals"),function() draw("calibration",gettext("Binned Conditional Residuals"),bins(),"calibration"))
  if (yes("mmFastInfluence")) attempt("influence",gettext("Influential observations"),function() {
    d <- valid()
    extreme <- head(order(abs(d$quantile),decreasing=TRUE),20L)
    tab <- .mmPlusTable(box,"outlyingRows",gettext("Largest Absolute Quantile Residuals"),data.frame(row=d$row[extreme],quantile=d$quantile[extreme],pearson=d$pearson[extreme]),c(gettext("Row"),gettext("Quantile residual"),gettext("Pearson residual")))
    tab$addFootnote(gettext("Large residuals are potential outlying observations, not necessarily influential observations."))
    v <- cached("influence",function() .mmPlusInfluence(model,d),"mmFastSeed")
    top <- head(order(v$cook,decreasing=TRUE,na.last=NA),20L)
    idx <- .mmPlusSubset(nrow(v),cap,seed,force=unique(c(top,head(order(abs(v$quantile),decreasing=TRUE),20L))))
    draw("influence",gettext("Working Influence Plot"),v[idx,,drop=FALSE],"influence")
    if (length(top)) {
      a <- v[top,c("row","leverage","residual","quantile","cook","flagged"),drop=FALSE]; a$flagged <- ifelse(a$flagged,gettext("Potential issue"),gettext("Below heuristic threshold"))
      tab <- .mmPlusTable(box,"influenceTable",gettext("Largest Cook Proxies"),a,c(gettext("Row"),gettext("Leverage"),gettext("Pearson residual"),gettext("Quantile residual"),gettext("Cook proxy"),gettext("Assessment")))
      tab$addFootnote(gettext("Working fixed-effects approximation, holding random effects and other distributional parameters fixed. Not exact mixed-model deletion influence. Threshold 4/n is heuristic."))
    }
  })
  if (yes("mmFastREQQ")) attempt("reqq",gettext("Random effects distribution"),function() {
    v <- cached("reqq",function() .mmPlusREQQ(model)); parts <- split(v,v$group)
    # Limit rendered points per series; never replace the fitted estimates.
    v <- do.call(rbind,lapply(parts,function(x) x[unique(round(seq(1,nrow(x),length.out=min(nrow(x),cap)))),,drop=FALSE]))
    draw("reqq",gettext("Random Effects Q-Q Plots"),v,"reqq",width=640,height=max(320,min(1600,220*ceiling(length(parts)/2))))
  })
  if (yes("mmFastPredictive")) attempt("predictive",gettext("Predictive distribution"),function() {
    v <- predictive()
    if (yes("mmFastSimulate")) {s <- sim(); v$lower <- s$lower; v$upper <- s$upper}
    draw("predictive",gettext("Observed and Fitted Conditional Distribution"),v,"predictive")
  })
  if (yes("mmFastDispersion")) attempt("dispersion",gettext("Dispersion"),function() {
    d <- valid(); if (d$individualBernoulli) stop(gettext("Individual Bernoulli observations have no separately identifiable dispersion parameter."))
    value <- mean(d$pearson[is.finite(d$pearson)]^2)
    if (!is.finite(value)) stop(gettext("No finite residuals."))
    s <- if (yes("mmFastSimulate")) sim()$dispersion else NULL
    limits <- if (is.null(s)) c(NA_real_,NA_real_) else as.numeric(stats::quantile(s,c(.025,.975)))
    assessment <- if (is.null(s)) gettext("Descriptive only") else if (value < limits[1] || value > limits[2]) gettext("Outside conditional plug-in reference") else gettext("Inside conditional plug-in reference")
    tab <- .mmPlusTable(box,"dispersionTable",gettext("Conditional Dispersion"),data.frame(observed=value,reference=1,lower=limits[1],upper=limits[2],assessment=assessment),c(gettext("Observed ratio"),gettext("Ideal reference"),gettext("Lower reference"),gettext("Upper reference"),gettext("Assessment")))
    tab$addFootnote(note)
    draw("dispersion",gettext("Conditional Dispersion"),list(observed=value,sim=s),"dispersion")
  })
}
