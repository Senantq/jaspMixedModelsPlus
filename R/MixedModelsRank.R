# Mixed Models Plus: covariance selection, GPL >= 2.
.mmRankOption <- function(o,k,default) if (is.null(o[[k]])) default else o[[k]]
.mmRankOK <- function(m) inherits(m,'glmmTMB') && isTRUE(m$fit$convergence==0) && isTRUE(m$sdr$pdHess) &&
  isTRUE(tryCatch(is.finite(as.numeric(stats::logLik(m))),error=function(e) FALSE))
.mmRankBars <- function(f) {
  # Collect actual blocks, not lme4's expansion of ||.
  walk <- function(x) {
    if (!is.call(x)) return(list())
    if (as.character(x[[1]])[1] %in% c('|','||')) return(list(x))
    do.call(c,lapply(as.list(x)[-1],walk))
  }
  walk(f[[3]])
}
.mmRankStructure <- function(f,data,o) {
  bars <- .mmRankBars(f); idx <- as.integer(.mmRankOption(o,'mmTmbCovBlock',1L))
  kind <- .mmRankOption(o,'mmTmbCovariance','original')
  if (kind=='original') return(list(form=function(d) .mmPlusTMBFormula(f),q=NA_integer_,group=NULL,kind=kind,block=NA_integer_,original=f))
  if (!kind %in% c('us','diag','homdiag','cs','ar1','toep','rr')) stop('Unknown covariance structure.')
  if (length(idx)!=1L || is.na(idx) || idx<1 || idx>length(bars)) stop('Select an existing random-effect block (in model formula order).')
  b <- bars[[idx]]; group <- b[[3]]
  if (!is.name(group) || !as.character(group) %in% names(data)) stop('Structured covariance requires a single grouping variable.')
  lhs <- stats::as.formula(call('~',b[[2]]),env=environment(f))
  X <- stats::model.matrix(lhs,data)
  q <- ncol(X)
  if (q<1L) stop('Empty random-effect design.')
  if (kind %in% c('ar1','toep')) {
    vars <- all.vars(lhs)
    if (length(vars)!=1L || attr(stats::terms(lhs),'intercept')!=0L || !is.factor(data[[vars]]) || q!=nlevels(data[[vars]]))
      stop('AR1 and Toeplitz require one factor without an intercept and with levels in equally spaced temporal order.')
  }
  if (kind=='rr' && q<2L) stop('Reduced rank requires at least two random-effect design columns.')
  if (kind %in% c('ar1','toep','cs') && q<2L) stop('The selected covariance requires at least two columns.')
  form <- function(d) {
    i <- 0L
    walk <- function(x) {
      if (!is.call(x)) return(x)
      op <- as.character(x[[1]])[1]
      if (op=='(' && length(x)==2L && is.call(x[[2]]) && as.character(x[[2]][[1]])[1] %in% c('|','||')) return(walk(x[[2]]))
      if (op %in% c('|','||')) {
        i <<- i+1L
        b <- as.call(list(as.name('|'),x[[2]],x[[3]]))
        if (i==idx) {
          a <- list(as.name(kind),b)
          if (kind=='rr') a$d <- as.integer(d)
          return(as.call(a))
        }
        if (op=='||') return(call('diag',b))
        return(call('(',b))
      }
      as.call(lapply(as.list(x),walk))
    }
    stats::as.formula(walk(f),env=environment(f))
  }
  list(form=form,q=q,group=as.character(group),kind=kind,block=idx,original=f)
}
.mmRankControl <- function(o,rr=FALSE) {
  opt <- .mmRankOption(o,'mmTmbOptimizer','nlminb')
  iterations <- as.integer(.mmRankOption(o,'mmTmbIterations',1000L))
  if (!is.finite(iterations) || iterations<1L) stop('Invalid iteration budget.')
  residualStart <- rr && identical(.mmRankOption(o,'mmTmbStart','default'),'res')
  start <- list(method=if (residualStart) 'res' else NULL,
                jitter.sd=if (residualStart) .mmRankOption(o,'mmTmbJitter',0) else 0)
  args <- list(start_method=start,parallel=if (rr) 1L else as.integer(.mmRankOption(o,'mmTmbThreads',1L)))
  if (rr) args$rank_check <- 'stop'
  if (opt=='nlminb') args$optCtrl <- list(iter.max=iterations,eval.max=2*iterations)
  else {
    if (!opt %in% c('BFGS','CG','L-BFGS-B','Nelder-Mead')) stop('Unknown optimizer.')
    args$optimizer <- stats::optim; args$optArgs <- list(method=opt); args$optCtrl <- list(maxit=iterations)
  }
  do.call(glmmTMB::glmmTMBControl,args)
}
# User-entered indices refer to the predictor list, not executable formulas.
# 1,2,1:2,0 selects two main effects, their interaction, and no intercept.
.mmRankComponent <- function(mode,terms,indices,variables,zero=FALSE,dragTerms=NULL,intercept=TRUE) {
  if (mode=='drag') {
    if (!is.logical(intercept) || length(intercept)!=1L || is.na(intercept)) stop('Invalid component intercept setting.')
    # JASP normalises interaction options to a list of component vectors.
    # Accept the public wrapper representation too, when called directly.
    if (is.list(dragTerms) && !is.null(dragTerms$value)) dragTerms <- dragTerms$value
    labels <- vapply(as.list(dragTerms),function(x) {
      if (is.list(x) && !is.null(x$components)) x <- x$components
      v <- unique(as.character(unlist(x,use.names=FALSE)))
      if (!length(v) || anyNA(v) || !all(v %in% variables)) stop('Component terms must contain available fixed-effect predictors.')
      paste(vapply(v,function(z) paste(deparse(as.name(z)),collapse=''),character(1)),collapse=':')
    },character(1))
    if (!length(labels)) {
      if (!intercept) stop('Select at least one component term or include the intercept.')
      return(~1)
    }
    return(stats::reformulate(unique(labels),intercept=intercept))
  }
  if (mode=='none' && zero) return(~0)
  if (mode=='zero' && !zero) return(~0)
  if (mode %in% c('intercept','constant')) return(~1)
  if (mode=='fixed') return(if(length(terms)) stats::reformulate(terms) else ~1)
  if (mode!='selected') stop('Unknown component model.')
  text <- trimws(indices)
  if (!nzchar(text)) return(~1)
  tokens <- trimws(strsplit(text,',',fixed=TRUE)[[1]])
  intercept <- !('0' %in% tokens); tokens <- unique(tokens[tokens!='0'])
  safeTerm <- function(x) {
    if (!grepl('^[1-9][0-9]*(:[1-9][0-9]*)*$',x)) stop('Use comma-separated predictor indices or interactions such as 1,2,1:2. Use 0 to omit the intercept.')
    ids <- as.integer(strsplit(x,':',fixed=TRUE)[[1]])
    if (anyNA(ids) || any(ids<1L | ids>length(variables))) stop('Component indices must refer to the displayed predictor list.')
    paste(vapply(unique(variables[ids]),function(v) paste(deparse(as.name(v)),collapse=''),character(1)),collapse=':')
  }
  if (!length(tokens)) {
    if (!intercept) stop('Use the explicit no-component option rather than an empty component model.')
    return(~1)
  }
  stats::reformulate(unique(vapply(tokens,safeTerm,character(1))),intercept=intercept)
}
.mmRankZeroPrediction <- function(model,newdata,original,ziForm) {
  # The JASP builder has no offset or random terms in the zero component.
  # Evaluate the fixed-design prediction directly instead of rebuilding a TMB
  # prediction object for groups whose random effects are all set to zero.
  beta <- lme4::fixef(model)
  lin <- function(form,b) {
    if (!length(b)) return(rep(0,nrow(newdata)))
    X <- stats::model.matrix(stats::delete.response(stats::terms(form)),data=newdata)
    if (!all(names(b) %in% colnames(X)) || any(!is.finite(b))) stop('Prediction design cannot be aligned with the estimated coefficients.')
    as.numeric(X[,names(b),drop=FALSE] %*% b)
  }
  mu <- stats::family(model)$linkinv(lin(lme4::nobars(original),beta$cond))
  if (length(beta$zi)) mu <- mu*(1-stats::plogis(lin(ziForm,beta$zi)))
  mu
}
.mmRankFit <- function(form,data,weights,fam,ziForm,dispForm,ctl) {
  # Keep the weights inside the data frame for model-frame evaluation.
  data$.mmPlusWeight <- weights
  environment(form) <- environment(ziForm) <- environment(dispForm) <- environment(.mmRankFit)
  glmmTMB::glmmTMB(formula=form,data=data,family=fam,ziformula=ziForm,dispformula=dispForm,
                  weights=.mmPlusWeight,control=ctl,na.action=stats::na.fail,REML=FALSE)
}
# Validate before expanding ranges, so malformed or huge inputs cannot allocate huge vectors.
.mmRankCandidates <- function(o,q) {
  mode <- .mmRankOption(o,'mmTmbRankCandidates','all')
  if (identical(mode,'all')) return(seq_len(q))
  if (!identical(mode,'custom')) stop('Unknown rank candidate mode.')
  text <- .mmRankOption(o,'mmTmbRankValues','')
  if (!is.character(text) || length(text)!=1L || is.na(text) || !grepl('^[[:space:]]*[0-9]+([[:space:]]*:[[:space:]]*[0-9]+)?([[:space:]]*,[[:space:]]*[0-9]+([[:space:]]*:[[:space:]]*[0-9]+)?)*[[:space:]]*$',text))
    stop('Enter comma-separated positive ranks or inclusive ranges, e.g. 1,3,5:8.')
  tokens <- strsplit(gsub('[[:space:]]','',text),',',fixed=TRUE)[[1]]
  values <- lapply(tokens,function(token) {
    ends <- as.numeric(strsplit(token,':',fixed=TRUE)[[1]])
    if (any(!is.finite(ends)) || any(ends<1 | ends>q)) stop(sprintf('Every rank must be between 1 and %d.',q))
    if (length(ends)==1L) return(as.integer(ends))
    if (ends[1]>ends[2]) stop('Use increasing ranges, e.g. 2:5.')
    seq.int(as.integer(ends[1]),as.integer(ends[2]))
  })
  sort(unique(unlist(values,use.names=FALSE)))
}
.mmRankSearch <- function(struct,data,weights,fam,ziForm,dispForm,o,y) {
  ctl <- .mmRankControl(o,struct$kind=='rr')
  criterion <- .mmRankOption(o,'mmTmbRankCriterion','BIC')
  if (struct$kind!='rr') return(list(model=.mmRankFit(struct$form(1),data,weights,fam,ziForm,dispForm,ctl),table=NULL,rank=NA_integer_))
  if (!criterion %in% c('manual','AIC','BIC','CV')) stop('Unknown rank criterion.')
  ranks <- if (criterion=='manual') .mmRankOption(o,'mmTmbRank',1L) else .mmRankCandidates(o,struct$q)
  if (!is.numeric(ranks) || length(ranks)==0L || any(!is.finite(ranks)) || any(ranks!=floor(ranks))) stop('Ranks must be finite integers.')
  ranks <- as.integer(ranks)
  if (anyNA(ranks) || any(ranks<1L | ranks>struct$q)) stop('Rank must be between 1 and the number of random-effect design columns.')
  seed <- as.integer(.mmRankOption(o,'mmTmbRankSeed',42L)); starts <- as.integer(.mmRankOption(o,'mmTmbStarts',1L))
  fold <- NULL; K <- NA_integer_; cvMode <- .mmRankOption(o,'mmTmbCVMode','newGroups')
  data$.mmPlusWeight <- weights
  if (!identical(.mmRankOption(o,'mmTmbStart','default'),'res')) starts <- 1L
  if (!is.finite(starts) || starts<1L) stop('Invalid number of initializations.')
  if (starts>1L && (!identical(.mmRankOption(o,'mmTmbStart','default'),'res') || .mmRankOption(o,'mmTmbJitter',0)<=0))
    stop('Multiple starts require residual initialization with positive jitter.')
  if (criterion=='CV') {
    g <- as.character(data[[struct$group]]); lev <- unique(g)
    K <- as.integer(.mmRankOption(o,'mmTmbFolds',5L))
    if (!cvMode %in% c('newGroups','withinGroups')) stop('Unknown cross-validation scheme.')
    if (cvMode=='newGroups') {
      K <- min(length(lev),K)
      if (K<2L) stop('Grouped cross-validation requires at least two groups.')
      assignment <- .rpWithSeed(seed,function() sample(rep(seq_len(K),length.out=length(lev))))
      fold <- assignment[match(g,lev)]
    } else {
      sizes <- table(g)
      if (any(sizes<2L)) stop('Within-group cross-validation requires at least two observations per selected group.')
      K <- min(K,min(sizes))
      if (K<2L) stop('At least two folds are required.')
      fold <- integer(length(g))
      fold <- .rpWithSeed(seed,function() {
        for (ix in split(seq_along(g),g)) fold[ix] <- sample(rep(seq_len(K),length.out=length(ix)))
        fold
      })
    }
    # Never use a different partition for different ranks.
    grouping <- unique(unlist(lapply(.mmRankBars(struct$original),function(x) all.vars(x[[3]]))))
    predictorVars <- unique(c(all.vars(stats::delete.response(stats::terms(lme4::nobars(struct$original)))),unlist(lapply(.mmRankBars(struct$original),function(b) all.vars(b[[2]]))),all.vars(ziForm),all.vars(dispForm)))
    factorVars <- intersect(names(data)[vapply(data,is.factor,logical(1))],predictorVars)
    if (cvMode=='withinGroups') factorVars <- union(factorVars,grouping)
    for (k in seq_len(K)) for (v in factorVars) {
      if (!all(unique(as.character(data[[v]])) %in% unique(as.character(data[[v]][fold!=k]))))
        stop(paste('A required predictor or grouping level is absent from training fold',k,':',v,'. Reduce folds or revise the grouping design.'))
    }
  }
  fitBest <- function(d,idx,foldId=0L) {
    best <- NULL; bestll <- -Inf; fallback <- NULL; messages <- character(); valid <- 0L
    for (s in seq_len(starts)) {
      ans <- tryCatch(withCallingHandlers(.rpWithSeed(as.integer((as.double(seed)+1009*d+7919*foldId+s) %% .Machine$integer.max),function()
        .mmRankFit(struct$form(d),data[idx,,drop=FALSE],weights[idx],fam,ziForm,dispForm,ctl)),warning=function(w) {
          messages <<- c(messages,conditionMessage(w)); invokeRestart('muffleWarning')
        }),error=function(e)e)
      if (inherits(ans,'error')) {messages <- c(messages,conditionMessage(ans));next}
      if (is.null(fallback)) fallback <- ans
      if (!.mmRankOK(ans)) {messages <- c(messages,paste('Optimizer:',ans$fit$convergence,'; pdHess:',ans$sdr$pdHess));next}
      valid <- valid+1L; ll <- as.numeric(stats::logLik(ans))
      if (ll>bestll) {best <- ans;bestll <- ll}
    }
    list(model=if (is.null(best)) fallback else best,ok=!is.null(best),valid=valid,message=paste(unique(messages),collapse='; '))
  }
  rows <- vector('list',length(ranks)); winner <- NULL; bestscore <- Inf; chosen <- NA_integer_
  for (j in seq_along(ranks)) {
    d <- ranks[j]; timeStart <- proc.time()[['elapsed']]; fit <- fitBest(d,seq_len(nrow(data))); m <- fit$model
    ll <- if (is.null(m)) NA_real_ else tryCatch(as.numeric(stats::logLik(m)),error=function(e) NA_real_)
    df <- if (is.null(m)) NA_real_ else tryCatch(as.numeric(attr(stats::logLik(m),'df')),error=function(e) NA_real_)
    aic <- if (is.finite(ll)&&is.finite(df)) stats::AIC(m) else NA_real_
    bic <- if (is.finite(ll)&&is.finite(df)) stats::BIC(m) else NA_real_
    cv <- NA_real_; done <- 0L; msg <- fit$message
    if (criterion=='CV') {
      sse <- 0; total <- 0
      for (k in seq_len(K)) {
        tr <- which(fold!=k); te <- which(fold==k)
        z <- fitBest(d,tr,k)
        if (!z$ok) {msg <- paste(msg,paste0('Fold ',k,': ',z$message),sep='; ');next}
        p <- tryCatch(if (cvMode=='newGroups') .mmRankZeroPrediction(z$model,data[te,,drop=FALSE],struct$original,ziForm) else
          as.numeric(stats::predict(z$model,newdata=data[te,,drop=FALSE],type='response',re.form=NULL,allow.new.levels=FALSE)),error=function(e)e)
        if (inherits(p,'error') || length(p)!=length(te) || any(!is.finite(p))) {msg <- paste(msg,paste0('Fold ',k,': ',if(inherits(p,'error')) conditionMessage(p) else 'prediction unavailable'),sep='; ');next}
        sse <- sse+sum(weights[te]*(y[te]-p)^2); total <- total+sum(weights[te]);done <- done+1L
      }
      if (done==K && total>0) cv <- sqrt(sse/total)
    }
    score <- switch(criterion,manual=0,AIC=aic,BIC=bic,CV=cv)
    rows[[j]] <- data.frame(rank=d,covarianceParameters=as.double(struct$q)*d-as.double(d)*(d-1)/2,logLik=ll,df=df,AIC=aic,BIC=bic,CV_RMSE=cv,folds=if(is.null(fold)) NA_integer_ else done,optimizer=.mmRankOption(o,'mmTmbOptimizer','nlminb'),attemptedStarts=starts,successfulStarts=fit$valid,elapsedSeconds=proc.time()[['elapsed']]-timeStart,status=if(fit$ok) 'Converged' else 'Failed / non-positive Hessian',message=msg,stringsAsFactors=FALSE)
    if (fit$ok && is.finite(score) && score<bestscore) {winner <- m;bestscore <- score;chosen <- d}
  }
  tab <- do.call(rbind,rows); tab$selected <- ifelse(tab$rank %in% chosen,'Yes','')
  for (metric in c('AIC','BIC')) {
    values <- tab[[metric]]; values[tab$status!='Converged'] <- NA_real_
    tab[[paste0('delta',metric)]] <- if(any(is.finite(values))) values-min(values,na.rm=TRUE) else rep(NA_real_,nrow(tab))
  }
  list(model=winner,table=tab,rank=chosen,criterion=criterion,folds=K,q=struct$q,cvMode=cvMode,candidates=ranks)
}
