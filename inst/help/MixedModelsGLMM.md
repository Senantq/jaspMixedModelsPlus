Generalized Linear Mixed Models
===

Generalized Linear Mixed Models allow you to model a linear relationship between one or more explanatory variable(s) and a continuous dependent variable in cases where the observations are not independent, but clustered given one or several random effects grouping factors (e.g., repeated measures across participants or items, children within schools). They are generalization of Linear Mixed Models and allow to model response variables that are not continous using a different likelihoods and link functions.

### Assumptions
- Linearity and additivity: The response variable is related to all predictors according to the link function and the effects of the predictors are additive on the linear scale.
- Independence of errors: The errors are uncorrelated with each other after taking the model (i.e., fixed effects and random effects structure) into account.
- Homoscedasticity: The error variance of each predictor is constant across all values of that predictor.
- Distribution of errors: The errors are distributed according to the distributional family.

The analysis uses sum contrast encoding for categorical (nominal and ordinal) predictors (R uses dummy encoding by default). This scheme is used for better interpretability of models with interactions. However, the fixed and random effects estimates will differ from those obtained from R with default settings. We advise using the 'Estimated marginal means' section for obtaining mean estimates at individual factor levels. For comparing the mean estimates, use the contrasts option. To change the contrast enconding for the analysis use `Factor contrast` dropdown in the Options section.

The analysis uses a long data format.

### Input

#### Assignment Box
  - Dependent variable: Dependent (response) variable.
  - Number of trials: Number of trials, only applicable if `Binomial (aggregated)` family is selected.
  - Fixed effects variables: Variables used as the fixed effects predictors (the model terms can be specified under `Model` section). These are usually the variables of primary scientific interest.
  - Random effects grouping factors: Categorical variable(s) specifying clusters of observations (i.e., several observations per level of a random effects grouping factor). These are typically variables, such as participant or item, one wants to generalize over. Factors with very few levels (i.e., less then five or six levels) should not be used as random effects grouping factors and the number of levels of the random effects grouping factors determines the power of the test of the fixed effects (Westfall, Kenny, & Judd, 2014). The random effect structure (i.e., random intercepts, random slopes, and correlations among random effects parameters) can be specified under `Model` - `Random effects`. The default random effects structure is the automatically determined "maximal random effects structure justified by the design" (Barr, Levy, Scheepers, & Tily, 2013).


#### Family
  - Distribution function which likelihood will be used for the dependent variable.

#### Link
  - Link function that will be used to model the mean parameter of the selected distribution function.

#### Run Analysis 
Press the button to run the analysis. Model relevant changes in the settings will not be applied until the button is pressed.


### Output
  - ANOVA summary: Output table containing test statistics relevant to the fixed effects terms (summary regarding fixed effect coefficients and random effect coefficients can be obtained in `Options` section).
    - Effects: This column contains the independent variables or their interaction.
    - df: Degrees of freedom of the model.
    - F: The value of the F-statistic.
    - p: The p-value.
    - VS-MPR: Vovk-Sellke Maximum p-ratio (needs to be selected in `Options` section).

### Model
- Components and model terms: 
    - Model components: All the fixed effects variables that can be included in the model. 
    - Fixed effects: The independent variables in the model. By default, all the main effects of the specified independent variables and their interactions are included in the model. To include interactions, click multiple variables (e.g., by holding the ctrl/cmd button on your keyboard while clicking) and drag those into the `Fixed effects` box.
    - Random effects: The random effects organized by random effects grouping factors. By default, all of the random effects corresponding to the fixed effects are included and JASP internally checks and removes non-estimable random effects. That is, the default corresponds to the "maximal random effects structure justified by the design" (Barr, Levy, Scheepers, & Tily, 2013). Unticking the boxes on the left of the variable names removes the random effect from corresponding random effects grouping factor.
     - Correlations: Whether the correlations between the random effects parameters within each random effects grouping factor should be estimated. 


### Options
- Sum of Squares: There are different types of the sum of squares. The choice of the type is important when there are multiple factors and when the data are unbalanced. In an unbalanced design, the different levels of the independent variable do not contain an equal number of observations (e.g., one group contains more observations than another group). In this scenario, the sum of squares type can influence the results. 
  - Type II: Hierarchical/partially sequential sum of squares. It is the reduction of error when each factor is added to the model that includes all the other factors, except the factors where the added factor is a part of, such as interactions containing that factor. Langsrud (2003) advises to apply this type for an ANOVA with unbalanced data.
  - Type III: Partial sum of squares. It is the reduction of error when each factor is added to the model that includes all the other factors, including interactions with this factor. This type is often selected, because it takes interactions into account (Langsrud, 2003). This type is selected by default and recommended for designs in which the imbalance is not a consequence of imbalance in the population, but random.
- Test method: Methods for obtaining p-values for the ANOVA summary.
  - No. samples: Number of samples for the parametric bootstrap.
- Factor contrast: Specifies factor encoding for categorical variables. 
- Repeatability: Gives the option to set a seed for your analysis. Setting a seed will exclude random processes influencing an analysis. Affects only parametric bootstrap and jitter in plots.
- Test intercept: Whether the model intercept should be tested.
- Fixed effects estimates: Shows the estimated fixed effect coefficients.
- Variance/correlation estimates: Shows the estimated residual variances and variances/correlations of random effects coefficients.
- Vovk-Selke maximum p-ratio: The bound 1/(-e p log(p)) is derived from the shape of the p-value distribution. Under the null hypothesis (H<sub>0</sub>) it is uniform (0,1), and under the alternative (H<sub>1</sub>) it is decreasing in p, e.g., a beta (α, 1) distribution, where 0 < α < 1. The Vovk-Sellke MPR is obtained by choosing the shape α of the distribution under H1 such that the obtained p-value is maximally diagnostic. The value is then the ratio of the densities at point p under H<sub>0</sub> and H<sub>1</sub>. For example, if the two-sided p-value equals .05, the Vovk-Sellke MPR equals 2.46, indicating that this p-value is at most 2.46 times more likely to occur under H1 than under H<sub>0</sub>. More information can be found in this <a href="https://jasp-stats.org/2017/06/12/mysterious-vs-mpr/">blogpost</a>. 


### Plots
- Model factors: Categorical or ordinal fixed effects variables that can be used for visualization.
  - Horizontal axis: Variables that will be plotted on the horizontal axis.
  - Separate lines: Variables that will be plotted "inside" the plot as different traces/lines.
  - Separate plots: Variables which levels will be split across different plots.
- Random effect grouping factors: Random effect grouping factors that can be used for data aggregation of data shown in the background.
  - Background data show: The level of aggregation for the response variable. I.e., if participants are selected, the individual data points in the background are their averages across the combinations of levels of fixed effect factors selected in the `Horizontal axis`, `Separate lines`, and `Separate plots`.
 - Confidence interval method: Type of standard error on which the error bars will be based. Default is "model", which plots model-based standard errors.
 - Confidence interval: The width of the confidence interval.
 - Background geom: Geom that will be used to display the aggregated response variable.
  - Transparency: Transparency of the geom.
  - Jitter width: Width of the jitter.
  - Jitter height: Height of the jitter.
  - Geom width: Width of the geoms.
  - Dodge: Spacing between the geoms.
- Distinguish factor levels: How the factor levels should be distinguished.
  - Color
  - Shape
  - Linetype
  - Fill
- Theme: A theme of the plots.
- Legend position: Whether and where should be the legend plotted.
- Color background data: Color of the aggregated response variable.
- Relative size text: Relative size of the plotted text.
- Relative size foreground data: Relative size of the foreground data (confidence interval bars, etc...).
- Estimates table: Display numerical summary of the plotted objects.


### Estimated marginal means
- Model variables: Fixed effects variables that can be used for computing estimated marginal means.
- Selected variables: Variables for which the estimated marginal means will be computed.
- Confidence interval: Width of the confidence interval.
- Estimate df: Method of estimating degrees of freedom. Note that `Kenward-Roger` approximation for degrees of freedom can be very RAM and time consuming with larger datasets.
  - Force df estimation: JASP automatically uses `Asymptotic` degrees of freedom in cases with a large dataset. This can be disabled by ticking this checkbox.
- SD factor covariates: What should be the "levels" of continuous variables (expressed in standard deviations) for which are the estimated marginal means computed.
- Compare marginal means to: Value to which will be the estimated marginal means compared.
- Specify contrasts: Creates a table for specifying contrasts based on the estimated marginal means.
- Response scale: Whether the estimated marginal means should be computed on the response scale or untransformed linear scale. The response scale is selected by default.
- P-value adjustment: To correct for multiple comparison testing and avoid Type I errors, different methods for correcting the p-value are available:
  - Holm: This method is also called sequential Bonferroni, and considered less conservative than the Bonferroni method.
  - Multivariate-t: TODO: add some text?
  - Scheffe: Adjusting significance levels in a linear regression, to account for multiple comparisons. This method is considered to be quite conservative.
  - Tukey: Compare all possible pairs of group means. This correction can be used when the groups of the independent variable have an equal sample size and variance.
  - None: No adjustment is conducted.
  - Bonferroni: This correction is considered conservative. The risk of Type I error is reduced, however the statistical power decreases as well. 
  - Hommel: TODO: add some text?
- Contrasts: A table created by checking `Specify contrasts` checkbox. 
  - The first column contains indices of rows corresponding to the estimated marginal means output table. 
  - Columns with variable names contain the combinations of variables level for each estimated marginal mean.
  - Columns named Contrast `x` are used for specifying the contrasts. To set a contrast between two marginal means, enter -1 and 1 to the corresponding rows. Interactions can be tested by specifying differences between the changes in marginal means of one variable across levels of another variable.


### Estimated trends/conditional slopes
- Continuous variables: Continuous fixed effects variables that can be used for estimating the conditional slopes.
- Trend variable: Variables for which the estimated conditional slopes will be computed.
- Model variables: Fixed effects variables over which the conditional slopes can be computed.
- Selected variables: Variables over which the the conditional slopes will be computed.
- Confidence interval: Width of the confidence interval.
- Estimate df: Method of estimating degrees of freedom. Note that `Kenward-Roger` approximation for degrees of freedom can be very RAM and time consuming with larger datasets.
  - Force df estimation: JASP automatically uses `Asymptotic` degrees of freedom in cases with a large dataset. This can be disabled by ticking this checkbox.
- SD factor covariates: What should be the "levels" of continuous variables (expressed in standard deviations) over which the conditional slopes are computed.
- Compare trends to: Value to which will be the estimated conditional slopes compared.
- Specify contrasts: Creates a table for specifying contrasts based on the estimated conditional slopes.
- Response scale: Whether the estimated conditional slopes should be computed on the response scale or untransformed linear scale. The response scale is selected by default.
- P-value adjustment: To correct for multiple comparison testing and avoid Type I errors, different methods for correcting the p-value are available:
  - Holm: This method is also called sequential Bonferroni, and considered less conservative than the Bonferroni method.
  - Multivariate-t: TODO: add some text?
  - Scheffe: Adjusting significance levels in a linear regression, to account for multiple comparisons. This method is considered to be quite conservative.
  - Tukey: Compare all possible pairs of group means. This correction can be used when the groups of the independent variable have an equal sample size and variance.
  - None: No adjustment is conducted.
  - Bonferroni: This correction is considered conservative. The risk of Type I error is reduced, however the statistical power decreases as well. 
  - Hommel: TODO: add some text?
- Contrasts: A table created by checking `Specify contrasts` checkbox. 
  - The first column contains indices of rows corresponding to the estimated conditional slopes output table. 
  - Columns with variable names contain the combinations of variables level for each estimated conditional slope.
  - Columns named Contrast `x` are used for specifying the contrasts. To set a contrast between two conditional slopes, enter -1 and 1 to the corresponding rows. Interactions can be tested by specifying differences between the changes in conditional slopes of one variable across levels of another variable.


### References
---
- Barr, D. J., Levy, R., Scheepers, C., & Tily, H. J. (2013). Random effects structure for confirmatory hypothesis testing: Keep it maximal. *Journal of Memory and Language*, 68(3), 255–278. https://doi.org/10.1016/j.jml.2012.11.001
- Singmann, H., & Kellen, D. (2019). An Introduction to Mixed Models for Experimental Psychology. In D. H. Spieler & E. Schumacher (Eds.), *New Methods in Cognitive Psychology* (pp. 4–31). Psychology Press. http://singmann.org/download/publications/singmann_kellen-introduction-mixed-models.pdf
- Westfall, J., Kenny, D. A., & Judd, C. M. (2014). Statistical power and optimal design in experiments in which samples of participants respond to samples of stimuli. *Journal of Experimental Psychology: General*, 143(5), 2020–2045. https://doi.org/10.1037/xge0000014


### R Packages
---
- afex
- glmer
- lme4
- emmeans
- ggplot2
- stats

## Conditional Diagnostics
The default diagnostic method is analytical, conditional on fitted random effects and estimated parameters. The residual distribution and Q-Q plot share a uniform PIT or normal-quantile reference. The predictive panel compares the observed CDF with the mean of the fitted conditional CDFs. Scale-location uses binned squared Pearson residuals relative to the family-specific variance. Binned residual reference limits are pointwise plug-in limits assuming conditional independence. VIF/GVIF use the fixed-effect covariance matrix. The working Cook proxy conditions on the fitted random effects and other distribution components; it is not exact deletion influence for the full mixed model. Random-effect Q-Q plots describe estimated modes, which are affected by shrinkage. Numerical boundary flags and VIF thresholds are descriptive. No uncalibrated residual hypothesis p-values are reported. The optional fixed-parameter simulations reuse one stream of draws for predictive envelopes, dispersion and zero counts; there is no refitting. Reference intervals are not calibrated for parameter estimation. The display cap does not reduce the observations used in diagnostic calculations.

## glmmTMB backend
Select glmmTMB as the estimation engine to fit Gaussian, Gamma, Poisson, Bernoulli, aggregated binomial, NB1, NB2 or Beta models. Inverse Gaussian remains in the lme4 backend. The new engine supports the selected fixed and random effects, correlated or diagonal random-effect blocks, optional count zero inflation and hurdle Gamma, and constant or fixed-effect-dependent dispersion for families with a dispersion parameter. The extra component formulas can be specified by dragging predictor terms from the fixed-effects variables pool; select multiple predictors together to add interactions. Intercepts are independent. Legacy indexed terms are retained for existing analyses only. The glmmTMB branch reports likelihood fit statistics, conditional/zero/dispersion coefficients, conditional Type II/III Wald tests and random-effect covariance/optional estimates. The glmmTMB backend provides its own marginal means, trends, contrast tables, reference-grid plots and marginality-respecting conditional nested tests. Original afex-specific tests and plotting controls remain restricted to lme4. Unsupported families and likelihood-weight configurations produce an explicit message. No residual simulation is required by default.

## Structured and reduced-rank covariance
Choose an existing random-effect block by its index. The selected block can be unstructured, heterogeneous or homogeneous diagonal, compound symmetric, AR(1), Toeplitz or reduced rank. Other blocks retain their original settings. AR(1) and Toeplitz require a single factor without an intercept, ordered at equally spaced levels; the selected block retains the user-specified terms even when the ordinary lme4 pruning rules would remove them. Gaussian models can optionally fix residual variance near zero; this is sometimes necessary for identifiable structured covariance models.

For reduced rank, exhaustive selection fits all candidates 1 through q, where q is the dimension of that random-effect model matrix. Rank q is the full-rank endpoint, and the number of free covariance parameters is q*d-d*(d-1)/2. Rank selection by AIC or BIC uses converged full-data fits. Cross-validation can hold out complete selected groups (zero random effects, not integration over their distribution) or rows within each group (conditional predictions from training fits). The same folds are used for each rank. RMSE is pooled over validation rows, with binomial proportions weighted by trial counts. Every fold must succeed. The selected model is the eligible full-data fit for the winning rank. Failed fits remain in the table; exact ties favour the lower rank. Multiple initialisations require residual-based starting values and positive jitter. Optimizer, iteration budget and seed are configurable. The rank search is serial, and RR likelihood threads are set to one for compatibility. Diagnostics account for intentional rank reduction rather than automatically flagging it as singularity.

## Post-estimation with glmmTMB
Marginal means and trends use the selected emmeans reference grid and component (conditional, zero, dispersion, or expected response). Numeric custom contrasts and simple fractions are supported; pairwise contrasts are offered when no custom coefficients are entered. The optional marginal-means plot displays reference-grid confidence intervals. These estimates set random effects to zero and do not integrate over their distribution. Native afex background plots are not implemented for glmmTMB. Optional likelihood-ratio and parametric bootstrap tests delete only conditional terms that respect model hierarchy, keeping the covariance rank and the other component formulas fixed. Bootstrap refits are explicit and expensive; incomplete bootstrap results withhold p-values. No automatic testing of rank differences by likelihood-ratio test is performed.

Custom rank selection accepts comma-separated integers and increasing inclusive ranges (e.g. 1,3,5:8), within 1 through q. Duplicate ranks are removed. AIC, BIC and CV use the same selected candidate set, shown in the results table. The full-rank endpoint is included only when requested or when exhaustive selection is used.

## Mixed Models Plus: fitting and interpretation

### Choose the engine and family
Select the estimation engine and family before assigning the response. Use numeric responses for continuous families and counts, a binary response for Bernoulli, and the number of trials for aggregated binomial data as requested by the interface. Group identifiers are nominal. glmmTMB offers structured covariance and separate zero and dispersion components; the original lme4/afex workflow remains available. Not every family/link combination is supported by both engines.

### Model and covariance
Specify fixed terms and random intercepts/slopes in Model. The original correlation checkboxes apply to blocks using their original settings. An explicit glmmTMB covariance override applies to the selected numbered formula block; other blocks retain their own settings. The block index refers to the fitted formula, not necessarily the row number of a grouping factor. AR(1) and Toeplitz require appropriate ordered design levels. A diagonal covariance assumes zero correlations; homogeneous diagonal also constrains variances to equality. Unstructured covariance estimates distinct variances and covariances.

Reduced rank represents the covariance as Lambda Lambda-transpose, where Lambda has q rows and d columns. It uses q*d - d*(d-1)/2 free covariance parameters. Rank d ranges from one to q, the actual random-effect design dimension. Reduced rank is intentional and is not by itself evidence of a singular fit. Search all ranks or supply integers/ranges such as 1,3,5:8. The comparison table includes unsuccessful fits; only eligible converged models are selected. AIC/BIC compare models fitted to the same observations and likelihood. The selected rank is not known with certainty and subsequent inference is conditional on selection.

### Optimisation and cross-validation
The optimiser controls numerical estimation, not the statistical model. Inspect convergence, finite likelihood and Hessian. Residual-based starts and jitter may help with local optima. Multiple starts, rank searches and bootstrap increase computation. The rank search is limited to one covariance block at a time.

Cross-validation for new groups excludes whole groups and predicts with random effects set to zero; this is not integration over random effects. Within-group validation estimates random effects using training observations. Choose the strategy that matches the prediction target. RMSE is on the response scale (trial-weighted proportions for grouped binomial). Compare ranks using the same folds; failed folds make the rank ineligible.

### Zero and dispersion components
A zero component models structural zeros separately from the conditional mean. Dispersion models allow distribution-specific dispersion to vary by predictors. Drag predictors from the general fixed-variable list into independent component terms; remove unwanted automatically populated terms before fitting. Multiple selected predictors can form interactions. Legacy indexed settings remain available for saved analyses. A Gaussian zero-residual-variance option approximates zero dispersion and is relevant only for appropriate identifiable covariance structures.

### Assumption checks and diagnostics
The analytical mode avoids refitting. Quantile residuals assess conditional distributional fit; Pearson residuals describe departures relative to the conditional variance. For GLMMs, fitted random effects and shrinkage affect residual reference distributions. A Q-Q plot of estimated random effects is descriptive and cannot establish normality. Working influence is approximate; exact deletion diagnostics require additional fits. VIF/GVIF describe collinearity in fixed effects. Binned residuals and predictive distribution plots examine calibration. Conditional simulation references share simulated responses without refitting; they are not calibrated parametric bootstrap tests. A point cap affects plotting, not the full-data descriptive summaries. The dependence structure must also be assessed against the sampling design.

### Inference and marginal means
Wald tests use the estimated coefficient covariance; nested likelihood-ratio and bootstrap tests entail extra fits. Choose the component of the model for marginal means and trends: conditional, zero, dispersion or expected response where supported. Predictions with random effects set to zero differ from predictions integrated over the random-effect distribution. Marginal comparisons and confidence intervals are conditional on the chosen model and scale.

### Interface organisation

Model contains the fixed and random effects, covariance override and rank selection, zero component and dispersion model. Estimation settings contains numerical controls, including reduced-rank initialisation. Statistics contains requested inference and output. Assumption checks contains residual, influence and random-effect diagnostics. The original block correlation controls still define covariance for blocks not explicitly overridden. The same fitted model is used regardless of the location of these controls.

### Covariance by grouping factor
Select a covariance in Model for each named grouping factor. The original covariance preserves the saved correlation setting; choose Unstructured or Diagonal to change it explicitly. Legacy numbered overrides are shown only for analyses that already use them. Reset the old override to Original block settings to use the named controls. Reduced rank may be assigned to one grouping factor at a time; other factors may use other covariance structures. Rank criterion and candidates are specific to that factor. Starting values, optimisation budget and seed remain in Estimation settings. AR(1) and Toeplitz require a factor design with one column per ordered level and no random intercept. Rank comparisons are not independence tests.

### Residuals versus predictors and residual dependence
The predictor diagnostic uses the same conditional Pearson residuals as the fitted-value and variance checks. Numeric predictors are summarised by at most twenty quantile-based bins; the scatter is capped only for display. Factor summaries use all eligible observations, with median and interquartile range. Factors with more than forty levels use a table instead of a crowded plot. The diagnostics examine fitted model-frame predictors, not unused data columns. They include predictors of additional fitted glmmTMB components when those columns are available.

The dependence table computes the descriptive Pearson correlation over all directed pairs of distinct residuals that share a level of each grouping factor, without materialising pairs. Larger groups receive more weight. Crossed factors are examined separately. This is not a residual ICC or a formal test of independence. Select included row order only when the design has a meaningful sequence, or select a numeric fitted model predictor that defines order. Lagged correlations pair observations only within groups. Groups with ties or invalid residual/order values are excluded from the ordered calculation. Lags count positions, not time intervals. No calibrated p-values or independence confidence bands are reported. The conditional fitted effects and parameter estimation influence these diagnostics. A near-zero correlation cannot establish independence.

The quantile Q-Q plot always uses a normal reference. All applicable diagnostics omits the redundant legacy PIT histogram and standalone dispersion output; dispersion is reported in the assumption summary. The multicollinearity table includes the reciprocal VIF-equivalent instead of repeating the same information as a plot. For multi-degree-of-freedom terms this reciprocal is a descriptive transformed GVIF, not the conventional single-coefficient tolerance.

Family menus are filtered by fitting engine. The menus expose only supported component modes; incompatible saved or scripted specifications remain subject to model validation. The default engine remains lme4/afex.
