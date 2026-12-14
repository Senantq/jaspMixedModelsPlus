# Changelog

## 0.96.7 — 2026-12-13

Initial archived public release of the extended module.

- glmmTMB estimation backend
- Structured random-effect covariance matrices
- Reduced-rank covariance estimation
- Automatic rank selection using AIC, BIC or cross-validation
- Configurable numerical optimisation
- Zero-inflation and dispersion models
- Computationally efficient model diagnostics
- Residual dependence and predictor-specific diagnostics

## Unreleased — cluster-robust GLM inference and bilingual guides

- Cluster-robust HC1 inference with one to four grouping dimensions.
- English and French documentation of the extended analysis and its limitations.
- Shared statistical covariance implementation and automatic full-CPU compilation resources.
- Existing analyses retain their default estimation method. Candidate bundles require platform and inference verification before release.

### Unreleased: effect measures

- Optional coefficient effect measures, response-scale pairwise differences and reference-grid slopes for the three frequentist engines; no new dependencies or refits.

### Unreleased: relative effects

- Report relative change (%) and confidence limits for log-link coefficients and positive response mean ratios. Add optional finite shifts and observed-profile factor contrasts, with two distinct averaging estimands and delta-method confidence intervals.
