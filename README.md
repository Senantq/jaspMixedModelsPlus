# Mixed Models Plus for JASP

<!-- PLUS:BEGIN:BADGES -->
[![DOI](https://zenodo.org/badge/github/1495461731.svg)](https://doi.org/10.5281/zenodo.25166027)
[![GitHub release](https://img.shields.io/github/v/release/Senantq/jaspMixedModelsPlus)](https://github.com/Senantq/jaspMixedModelsPlus/releases/latest)
[![Licence](https://img.shields.io/badge/licence-GPL--2.0--or--later-blue.svg)](https://github.com/Senantq/jaspMixedModelsPlus)
[![R](https://img.shields.io/badge/language-R-276DC3.svg)](https://www.r-project.org/)
[![JASP](https://img.shields.io/badge/software-JASP-orange.svg)](https://jasp-stats.org/)
<!-- PLUS:END:BADGES -->

## Responsible AI for sustainable research

This project uses AI-assisted software development to create free,
open-source and reusable statistical tools. Its aim is to reduce
researchers' daily reliance on AI systems for repetitive statistical
analyses, while promoting transparency, reproducibility and
methodological autonomy.

## Installation

See the [installation guide](INSTALLATION.md) and [GitHub releases](https://github.com/Senantq/jaspMixedModelsPlus/releases). Independent precompiled bundles are in development; source archives and the Linux developer installation are currently available. Community library integration is optional.

## Overview

<img src='inst/icons/MixedModels_classical.svg' width='149' height='173' align='right'/>

**Mixed Models Plus** independently extends the [original JASP Mixed Models module](https://github.com/jasp-stats/jaspMixedModels) and is an add-on module for JASP that provides tools for fitting and interpreting mixed-effects models with focus on factorial designs. The Mixed Models module offers a wide range of functionalities, including frequentist and Bayesian linear and generalised mixed-effects models, random intercepts and slopes, estimation of marginal means and contrasts.


## R packages

- **glmmTMB** — Additional frequentist GLMM backend, structured covariance and reduced-rank models.

<img src='https://www.r-project.org/logo/Rlogo.svg' width='100' height='78' align='right'/>

The functionality is served by several R packages

- **afex** — Convenience functions for mixed-model specification and ANOVA-like workflows ([afex on CRAN](https://cran.r-project.org/package=afex))
- **lme4** — Fitting linear and generalized linear mixed-effects models ([lme4 on CRAN](https://cran.r-project.org/package=lme4))
- **stanova** — Convenience functions for Bayesian mixed-model specification and ANOVA-like workflows ([stanova on GitHub](https://github.com/bayesstuff/stanova))
- **rstanarm** — Bayesian regression and mixed-effects models using Stan ([rstanarm on CRAN](https://cran.r-project.org/package=rstanarm))
- **emmeans** — Estimated marginal means and contrasts ([emmeans on CRAN](https://cran.r-project.org/package=emmeans))

<!-- PLUS:BEGIN:CITATION -->
## Citing this software

When reporting analyses performed with this software,
please cite the specific version used to ensure reproducibility.

Current archived release:

> Sénant, Q. (2026). *Mixed Models Plus for JASP*
> (Version 0.96.7) [Computer software].
> Zenodo. https://doi.org/10.5281/zenodo.25166028

- Version DOI: [10.5281/zenodo.25166028](https://doi.org/10.5281/zenodo.25166028)
- Concept DOI: [10.5281/zenodo.25166027](https://doi.org/10.5281/zenodo.25166027)

The concept DOI identifies the software across all releases.
The version DOI identifies a specific archived release.
<!-- PLUS:END:CITATION -->

<!-- PLUS:BEGIN:VALIDATION -->
## Development and scientific validation

This software extends the original open-source JASP modules
through AI-assisted development.

The additional statistical methods require ongoing verification,
independent numerical validation and community review.

Researchers should interpret results in accordance with
the assumptions and limitations of each statistical method.

The original JASP developers and contributors retain credit
for their respective contributions.
<!-- PLUS:END:VALIDATION -->

<!-- PLUS:BEGIN:CONTRIBUTIONS -->
## Contributions and bug reports

Contributions, methodological discussions, independent
validations and bug reports are welcome.

Please use the [GitHub issue tracker](https://github.com/Senantq/jaspMixedModelsPlus/issues)
to report problems or suggest improvements.
<!-- PLUS:END:CONTRIBUTIONS -->


<!-- PLUS:BEGIN:DOCUMENTATION -->
## Documentation

- [Installation guide](INSTALLATION.md)
- [Changelog](CHANGELOG.md)
- [Contributing and independent validation](CONTRIBUTING.md)
- [Statistical documentation](inst/help/)
- [Downloads and releases](https://github.com/Senantq/jaspMixedModelsPlus/releases)

### Main additional features

- glmmTMB estimation backend
- Structured random-effect covariance matrices
- Reduced-rank covariance estimation
- Automatic rank selection using AIC, BIC or cross-validation
- Configurable numerical optimisation
- Zero-inflation and dispersion models
- Computationally efficient model diagnostics
- Residual dependence and predictor-specific diagnostics
<!-- PLUS:END:DOCUMENTATION -->

## Developer resources

[Development guide](dev/README.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## Credits

Developed by Quentin Sénant, extending the original JASP Mixed Models module. Original JASP maintainers include František Bartoš. Original copyright and licence notices are retained.

## Extended statistical documentation / Documentation statistique

[English and French analysis guide](inst/help/MixedModelsGLMM.md) · [Guide en français](inst/help/MixedModelsGLMM_fr.md)

The extended analysis supports cluster-robust GLM inference using one to four grouping dimensions. The French guide covers the added Plus features; original JASP documentation remains available. This is a working-mean alternative, not a numerically equivalent substitute for a mixed model.

### GLMM effect measures (unreleased)

Optional conditional mean ratios, odds ratios, unstandardised differences and reference-grid response-scale slopes, with asymptotic confidence intervals. The working GLM uses cluster-robust covariance. See the bilingual analysis help for estimands and limitations.

### GLMM relative effects (unreleased)

Percentage changes and confidence limits for log-link coefficients, positive reference-grid mean ratios, and optional observed-profile comparisons and finite predictor shifts. Mixed-model predictions hold random effects at zero; all effects refer to the conditional component. See the bilingual analysis help.
