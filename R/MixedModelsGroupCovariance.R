# Per-group covariance configuration for glmmTMB. GPL >= 2.
# Retain the old indexed override for saved analyses; new analyses use group names.
.mmGroupCovRows <- function(o) {
  rows <- o$mmTmbGroupCovariances
  if(is.null(rows) || !length(rows)) return(list())
  if(is.list(rows) && !is.null(rows$value) && is.list(rows$value)) rows <- rows$value
  if(!is.list(rows)) stop(gettext("Invalid grouping-factor covariance settings."))
  result <- list()
  allowed <- c("original","us","diag","homdiag","cs","ar1","toep","rr")
  for(row in rows) {
    if(!is.list(row)) stop(gettext("Invalid covariance row."))
    g <- as.character(unlist(row$value,use.names=FALSE))
    kind <- if(is.null(row$covKind)) "original" else as.character(row$covKind)
    if(length(g)!=1L || is.na(g) || !nzchar(g) || length(kind)!=1L || is.na(kind) || !kind %in% allowed)
      stop(gettext("Invalid grouping factor or covariance structure."))
    if(kind=="original") next
    if(g %in% names(result)) stop(gettext("Each grouping factor must have a single covariance setting."))
    result[[g]] <- row
  }
  if(length(result) && .mmRankOption(o,"mmTmbCovariance","original")!="original")
    stop(gettext("Reset the legacy indexed covariance override to Original block settings before using covariance by group."))
  if(sum(vapply(result,function(r) identical(as.character(r$covKind),"rr"),logical(1)))>1L)
    stop(gettext("Select reduced rank for at most one grouping factor. Other factors may have any of the non-reduced-rank covariance structures."))
  result
}
.mmGroupStructuredBlocks <- function(o) {
  r <- .mmGroupCovRows(o)
  if(!length(r)) return(if(.mmRankOption(o,"mmTmbCovariance","original")=="original") integer() else as.integer(.mmRankOption(o,"mmTmbCovBlock",1L)))
  g <- vapply(o$randomEffects,function(x) as.character(x$value),character(1))
  i <- match(names(r),g)
  if(anyNA(i)) stop(gettext("A covariance grouping factor is no longer present in the random-effects model."))
  i
}
.mmGroupRankStructure <- function(f,data,o) {
  rows <- .mmGroupCovRows(o)
  if(!length(rows)) return(.mmRankStructure(f,data,o))
  bars <- .mmRankBars(f)
  groups <- vapply(bars,function(b) if(is.name(b[[3L]])) as.character(b[[3L]]) else "",character(1))
  kinds <- rep("original",length(bars)); qs <- integer(length(bars))
  for(g in names(rows)) {
    idx <- which(groups==g)
    if(length(idx)!=1L || !g %in% names(data)) stop(gettextf("Grouping factor %s must have exactly one random-effect formula block.",g))
    kind <- as.character(rows[[g]]$covKind); kinds[idx] <- kind
    lhs <- stats::as.formula(call("~",bars[[idx]][[2L]]),env=environment(f))
    q <- ncol(stats::model.matrix(lhs,data)); qs[idx] <- q
    if(q<1L || (kind %in% c("rr","ar1","toep","cs") && q<2L))
      stop(gettextf("Covariance %s requires a larger random-effect design for %s.",kind,g))
    if(kind %in% c("ar1","toep")) {
      vars <- all.vars(lhs)
      if(length(vars)!=1L || attr(stats::terms(lhs),"intercept")!=0L || !is.factor(data[[vars]]) || q!=nlevels(data[[vars]]))
        stop(gettextf("AR(1) and Toeplitz for %s require a single ordered factor design without a random intercept, with one column per level.",g))
    }
  }
  rr <- which(kinds=="rr")
  form <- function(d) {
    i <- 0L
    walk <- function(x) {
      if(!is.call(x)) return(x)
      op <- as.character(x[[1L]])[1L]
      if(op=="(" && length(x)==2L && is.call(x[[2L]]) && as.character(x[[2L]][[1L]])[1L] %in% c("|","||")) return(walk(x[[2L]]))
      if(op %in% c("|","||")) {
        i <<- i+1L
        b <- call("|",x[[2L]],x[[3L]])
        if(kinds[i]!="original") {
          a <- list(as.name(kinds[i]),b)
          if(kinds[i]=="rr") a$d <- as.integer(d)
          return(as.call(a))
        }
        if(op=="||") return(call("diag",b))
        return(call("(",b))
      }
      as.call(lapply(as.list(x),walk))
    }
    stats::as.formula(walk(f),env=environment(f))
  }
  list(form=form,q=if(length(rr)) qs[rr] else NA_integer_,group=if(length(rr)) groups[rr] else NULL,
    kind=if(length(rr)) "rr" else "structured",block=if(length(rr)) rr else NA_integer_,original=f,
    rankRow=if(length(rr)) rows[[groups[rr]]] else NULL)
}
.mmGroupRankOptions <- function(o,struct) {
  r <- struct$rankRow
  if(is.null(r)) return(o)
  mapping <- c(mmTmbRankCriterion="covRankCriterion",mmTmbRank="covRank",mmTmbRankCandidates="covRankCandidates",
               mmTmbRankValues="covRankValues",mmTmbCVMode="covCVMode",mmTmbFolds="covFolds")
  for(k in names(mapping)) if(!is.null(r[[mapping[[k]]]])) o[[k]] <- r[[mapping[[k]]]]
  o
}
