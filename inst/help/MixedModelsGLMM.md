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

## Mixed Models Plus — extended user guide (English)

### 1. Select the estimation engine

Start with the scientific design rather than a convergence result. Use **lme4 / afex** for the original JASP workflow. Use **glmmTMB** for additional response families, covariance structures, zero components and dispersion models. Use **GLM with cluster-robust SE** when the primary objective is inference on a suitable working mean model rather than estimating random-effect variances or predicting specific clusters. The latter is a separate frequentist method: it does not fit random effects. It is not selected automatically when a GLMM fails.

Use long-format data, with one response per row. Assign the response, fixed-effect predictors and grouping identifiers. A participant-by-stimulus experiment can include both crossed grouping factors. Ensure nested identifiers uniquely identify each lower-level unit. Select the family and link before fitting; Gaussian identity also provides access to the robust alternative to a linear mixed model. The robust GLM engine supports Gaussian, Bernoulli, aggregated binomial, Poisson, Gamma and inverse Gaussian. NB1, NB2, Beta, hurdle and zero-inflated models remain glmmTMB-specific in this interface. For aggregated binomial models in Mixed Models Plus, whole-number responses are interpreted as success counts; other responses must represent valid success proportions. Specify positive integer trial counts.

### 2. Specify fixed and random effects

In **Model**, specify effects and interactions of scientific interest. The mean model contains a linear predictor and inverse link. The mixed model additionally conditions on latent random coefficients. Random intercepts represent cluster-specific shifts; random slopes represent cluster-specific changes in a predictor's effect. Correlated random-effect coefficients have a joint covariance matrix. Contrast coding changes the interpretation of individual coefficients and coefficient-block tests.

For glmmTMB, select the covariance for each grouping factor. An unstructured covariance estimates all variances and correlations. A diagonal covariance removes correlations; a homogeneous diagonal covariance additionally imposes equal variances. Compound symmetry imposes a common dependence pattern. AR(1) and Toeplitz structures require a meaningful, ordered random-effect design; the order of the encoded coefficients matters. These structures are constraints on random coefficients, not automatically a residual-time-series model. Use appropriate coding and justify the structure.

### 3. Reduced-rank covariance and rank selection

A rank-d covariance for q random coefficients has the form `Lambda Lambda'`, where Lambda has q rows and d columns. It restricts covariance to a lower-dimensional space. With identifying constraints, the loading parameter count is `q*d - d*(d-1)/2`, compared with `q*(q+1)/2` for an unstructured q-by-q covariance. The rank concerns the actual encoded random-effect design dimension, not simply the number of predictor names. Rank q can represent full-rank covariance; rank reduction is not regularisation of the fixed coefficients.

Select a grouping factor and reduced-rank covariance. You can set a manual rank, search all ranks 1 to q, or provide custom integers and inclusive ranges (e.g. `1,3,5:8`). Automatic selection supports AIC, BIC and cross-validation. At present, only one grouping factor can undergo automatic rank selection at a time. Other blocks retain their specified structures. The candidate table reports criteria, convergence and failures; only eligible converged fits enter selection. A lower AIC/BIC is preferred among comparable likelihoods. Cross-validation reuses identical splits across ranks and pools held-out RMSE. Holding out complete groups predicts new groups with random effects set to zero; holding out within groups uses random effects estimated from training observations. Neither procedure integrates over the latent distribution. Do not treat rank-selected inference as if the rank had been specified a priori.

### 4. Troubleshoot difficult fits

Inspect the optimiser exit code, the Hessian, finite log likelihood, parameter boundaries and data support. An optimiser code of zero is necessary but does not establish a reliable fit. Check the number of clusters, within-cluster predictor variation, sparse cells, separation, scaling of continuous predictors and redundant random coefficients. Simplify the random-effects structure only with a defensible rationale. A diagonal or lower-rank covariance may reduce dimensionality. Alternative optimisers and residual-based multiple initialisations may locate a more stable solution; compare objective values and convergence checks. Increase iteration limits when the optimiser has reached its budget rather than when the model is unidentified. Reduced-rank fitting uses one likelihood thread in the current implementation.

For glmmTMB, additional zero and dispersion components can use separate predictor terms and intercepts. A point mass at zero for hurdle Gamma has a different interpretation from the Gamma positive component. Model the dispersion only when the selected family supports it. A zero component or dispersion model changes the data-generating assumptions; do not add one solely to improve a p-value. Report the chosen family, link, component formulas, covariance structure, rank selection criterion and optimiser.

### 5. Alternative: one- or multi-way cluster-robust GLM

Select **GLM with cluster-robust SE** in **Estimation engine**. Keep the scientifically justified fixed effects and assign one to four group identifiers to **Cluster identifiers (1 to 4)**. Random-effect controls are hidden: no random intercept, slope, covariance, dispersion submodel or zero-inflation component is fitted in this mode. The coefficient confidence level and factor contrasts can be selected in **Cluster-robust inference**. Group identifiers are used only for covariance estimation. Use Regression Plus when you need its independent cluster selector, other GLM diagnostics or normative assessment.

The engine fits a standard GLM and uses `sandwich::vcovCL(type = "HC1", cadjust = TRUE, fix = FALSE, multi0 = FALSE)`. For crossed participant and stimulus clustering, the covariance combines participant and stimulus contributions and subtracts intersection contributions. It is not equivalent to clustering only on a combined participant–stimulus identifier. The number of intersections grows exponentially; this interface permits at most four dimensions. All cluster identifiers are aligned to the complete fitted observations. The results show the number of observations, omitted rows and number of clusters in each dimension. For Bernoulli data the success category is reported.

The output includes coefficients, robust standard errors, normal-reference z tests, Wald confidence intervals and joint chi-square Wald tests of coefficient blocks. The latter condition on the other design columns and depend on coding and interactions. They are not likelihood-ratio tests or universally equivalent to a particular ANOVA sum-of-squares type. Singular blocks cannot be tested. Estimated marginal means, custom or pairwise contrasts and trends use the robust covariance and asymptotic reference distributions. For response-scale differences, the reference grid is transformed with the delta method. The robust mode does not produce random-effect outputs, mixed-model plots or conditional mixed-model diagnostics.

The covariance estimator assumes sufficient independent units in each clustering dimension and no residual dependence beyond the specified grouping relationships. HC1 and the cluster-count adjustment do not resolve few-cluster inference. The module flags dimensions with fewer than 30 clusters as a heuristic. Large cluster imbalance can cause unreliable inference even above that value. It refuses indefinite covariance estimates and non-positive variances rather than silently clipping eigenvalues. A GLM that fails to converge, is rank-deficient or shows extreme fitted binomial probabilities also needs investigation. The new engine may therefore still report a fitting or covariance error.

Cluster-robust inference changes the covariance of the coefficient estimates, not the working mean model. It does not estimate individual random effects, variance components, intraclass correlations or cluster-specific predictions. With a nonlinear link, population-level and conditional coefficients can differ. This is most appropriate when random effects are mainly nuisance parameters and the specified working mean is scientifically meaningful. It cannot correct omitted-variable bias or an inappropriate mean model. When the number of clusters is small, consider design-appropriate small-sample methods (e.g. CR2/Satterthwaite for supported one-way models) or specialist multiway procedures; those are not implemented by this mode.

### 6. Diagnostics for the mixed-model engines

**Assumption checks** uses fitted conditional means and variances. Quantile residuals compare the fitted conditional distribution with the observation; a randomised PIT is used for discrete responses. The Q–Q normal reference is approximate after parameter and random-effect estimation. Residuals versus fitted values and predictors help identify systematic patterns. The scale-location check uses family-specific Pearson residuals. VIF/GVIF assess fixed-effect collinearity. Working influence is a computational approximation, not an exact case-deletion refit. Random-effect Q–Q plots show estimated modes affected by shrinkage and are descriptive rather than formal normality tests.

The optional conditional simulations reuse one stream of draws without refitting. They provide pointwise plug-in references and do not fully account for parameter uncertainty. The maximum display-point control affects the plot, not the diagnostic sample. Residual dependence summarises pairs within each grouping factor separately. Ordered correlations use only meaningful observation order and within-group pairs; a lag counts positions, not elapsed time. These are descriptive correlations, not a residual ICC or a formal independence test.

### 7. Reporting example

If a scientifically justified mixed model remains unstable after investigating data support and covariance specification, report that fact and state which estimand the alternative targets. For example: “We fitted a Gamma GLM with a log link for the prespecified mean model. To account for dependence within participants and stimuli, we used HC1 multiway cluster-robust covariance and asymptotic Wald inference. We report the number of clusters in both dimensions, coefficient estimates and 95% confidence intervals.” Report the convergence limitation and distinguish any sensitivity GLMM from the primary working GLM.

### Further reading

- Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2011). Robust inference with multiway clustering. *Journal of Business & Economic Statistics*, 29(2), 238–249. https://doi.org/10.1198/jbes.2010.07136
- Zeileis, A., Köll, S., & Graham, N. (2020). Various versatile variances: An object-oriented implementation of clustered covariances in R. *Journal of Statistical Software*, 95(1). https://doi.org/10.18637/jss.v095.i01
- glmmTMB covariance structures: https://glmmtmb.github.io/glmmTMB/articles/covstruct.html
- sandwich covariance reference: https://sandwich.r-forge.r-project.org/reference/vcovCL.html


---

## Mixed Models Plus — guide utilisateur en français

Ce guide présente les fonctionnalités étendues de l'analyse **Modèles linéaires mixtes généralisés**. Les intitulés anglais renvoient à l'interface actuelle.

### 1. Choisir le moteur d'estimation

Partez du plan expérimental et de la question scientifique. Utilisez **lme4 / afex** pour le fonctionnement d'origine de JASP. Utilisez **glmmTMB** pour les familles supplémentaires, les structures de covariance, les composantes de zéros et les modèles de dispersion. L'option **GLM with cluster-robust SE** propose une méthode fréquentiste distincte lorsque l'objectif principal porte sur les coefficients d'un modèle de moyenne pertinent plutôt que sur les variances des effets aléatoires ou la prédiction propre à un groupe. Cette option ajuste un GLM sans effets aléatoires. Le module ne l'active pas automatiquement à la suite d'un échec de convergence.

Organisez les données au format long, avec une réponse par ligne. Assignez la variable dépendante, les prédicteurs et les facteurs de groupement. Dans une expérience participant–stimulus, vous pouvez sélectionner ces deux facteurs croisés. Veillez à ce que les identifiants imbriqués désignent chaque unité de façon unique. Choisissez la famille de distribution et le lien avant l'estimation. Le moteur robuste prend en charge les familles gaussienne, Bernoulli, binomiale agrégée, Poisson, Gamma et gaussienne inverse. Le lien identité avec la famille gaussienne permet d'accéder à l'alternative robuste aux modèles linéaires mixtes. Les familles NB1, NB2 et Beta ainsi que les modèles à inflation de zéros ou hurdle restent propres à glmmTMB dans cette interface. Pour une réponse binomiale agrégée dans Mixed Models Plus, des valeurs toutes entières sont traitées comme des nombres de succès ; les autres valeurs doivent correspondre à des proportions valides. Spécifiez des nombres d'essais entiers strictement positifs.

### 2. Définir les effets fixes et aléatoires

Dans **Model**, spécifiez les effets et interactions d'intérêt scientifique. Le modèle de moyenne repose sur un prédicteur linéaire et une fonction de lien inverse. Le modèle mixte conditionne également les prédictions aux coefficients aléatoires latents. Les intercepts aléatoires représentent des décalages propres aux groupes. Les pentes aléatoires représentent des variations intergroupes de l'effet d'un prédicteur. Des coefficients aléatoires corrélés suivent une covariance jointe. Le codage des facteurs modifie l'interprétation des coefficients et des tests portant sur les blocs de coefficients.

Avec glmmTMB, sélectionnez la covariance de chaque facteur de groupement. Une covariance non structurée estime l'ensemble des variances et corrélations. Une covariance diagonale supprime les corrélations ; la variante diagonale homogène contraint également les variances à être égales. La symétrie composée impose une structure de dépendance commune. Les structures AR(1) et Toeplitz supposent un ordre pertinent des coefficients aléatoires ; vérifiez l'ordre du codage. Elles structurent la covariance des coefficients aléatoires et ne constituent pas automatiquement un modèle temporel des résidus. Justifiez le codage et la structure retenue.

### 3. Covariance de rang réduit et choix du rang

Une covariance de rang d pour q coefficients aléatoires s'écrit `Lambda Lambda'`, avec une matrice de charges Lambda de dimension q par d. Le modèle restreint ainsi la covariance à un espace de plus faible dimension. Avec les contraintes d'identification, le nombre de paramètres de charge vaut `q*d - d*(d-1)/2`, contre `q*(q+1)/2` pour une covariance non structurée q par q. Le rang porte sur la dimension effective de la matrice de plan des effets aléatoires, non sur le nombre de noms de prédicteurs. Le rang q peut représenter une covariance de plein rang. La réduction de rang ne constitue pas une régularisation des effets fixes.

Sélectionnez un facteur de groupement et la covariance de rang réduit. Vous pouvez imposer le rang, explorer tous les rangs de 1 à q ou spécifier une liste de valeurs et d'intervalles inclusifs, par exemple `1,3,5:8`. Les critères de sélection automatique sont l'AIC, le BIC et la validation croisée. L'interface permet actuellement une sélection automatique du rang pour un seul facteur de groupement à la fois. Les autres blocs conservent leurs structures spécifiées. Le tableau indique les critères, la convergence et les échecs. Seuls les modèles convergents admissibles participent à la sélection. Un AIC/BIC inférieur est préférable entre vraisemblances comparables. La validation croisée utilise les mêmes plis pour tous les rangs et calcule une RMSE agrégée sur les observations retenues. Retenir des groupes entiers conduit à prédire de nouveaux groupes avec des effets aléatoires fixés à zéro ; retenir des observations au sein des groupes utilise les effets estimés sur les observations d'entraînement. Ces méthodes n'intègrent pas la distribution latente des effets aléatoires. L'inférence après sélection du rang reste conditionnelle au choix effectué.

### 4. Que faire lorsque le modèle converge difficilement ?

Examinez le code de sortie de l'optimiseur, la Hessienne, la vraisemblance finie, les paramètres en frontière et le support de la réponse. Un code de convergence nul ne garantit pas un ajustement fiable. Vérifiez le nombre de groupes, la variabilité des prédicteurs au sein des groupes, les cellules rares, la séparation, l'échelle des prédicteurs continus et les coefficients aléatoires redondants. Simplifiez les effets aléatoires avec une justification méthodologique. Une covariance diagonale ou de rang réduit peut diminuer la dimension du problème. D'autres optimiseurs ou plusieurs initialisations fondées sur les résidus peuvent aider à trouver une solution plus stable. Comparez alors les valeurs de la fonction objectif et les diagnostics de convergence. Augmentez le nombre maximal d'itérations lorsque le budget est atteint, plutôt que pour pallier un défaut d'identification. L'estimation de rang réduit utilise actuellement un seul thread de vraisemblance.

Avec glmmTMB, les composantes de zéros et de dispersion peuvent inclure leurs propres termes explicatifs et intercepts. La masse de probabilité en zéro d'un modèle Gamma hurdle diffère de la composante Gamma des valeurs positives. Modélisez la dispersion uniquement pour les familles compatibles et lorsque cela répond à une hypothèse pertinente. L'ajout d'une composante modifie les hypothèses distributionnelles. Rapportez la famille, le lien, les formules des composantes, la covariance, le critère de sélection du rang et l'optimiseur.

### 5. Alternative : GLM avec covariance robuste à un ou plusieurs facteurs de groupement

Sélectionnez **GLM with cluster-robust SE** dans le menu **Estimation engine**. Conservez les effets fixes justifiés et placez les identifiants dans **Cluster identifiers (1 to 4)**. Les contrôles propres aux effets aléatoires sont masqués. Ce mode ajuste un GLM sans intercept ni pente aléatoires, sans covariance aléatoire, sans sous-modèle de dispersion et sans composante d'inflation de zéros. Le codage des facteurs et le niveau de confiance des coefficients sont disponibles dans **Cluster-robust inference**. Les identifiants servent uniquement à l'estimation de la covariance robuste. Utilisez Regression Plus lorsque vous avez besoin de son sélecteur de clusters indépendant, de ses diagnostics GLM ou de l'étalonnage.

Le moteur ajuste un GLM classique, puis utilise `sandwich::vcovCL(type = "HC1", cadjust = TRUE, fix = FALSE, multi0 = FALSE)`. Dans un plan croisant participants et stimuli, il additionne les contributions de covariance relatives aux participants et aux stimuli, puis soustrait celle de leurs intersections. Cette méthode diffère d'une correction portant uniquement sur un identifiant combiné participant–stimulus. Le nombre d'intersections augmente exponentiellement ; l'interface limite donc la sélection à quatre dimensions. Les identifiants sont alignés sur les observations complètes effectivement utilisées. Le tableau affiche le nombre d'observations, les lignes exclues et le nombre de clusters dans chaque dimension. Pour une réponse de Bernoulli, le tableau indique la catégorie de succès.

Le module affiche les coefficients, les erreurs standards robustes, les tests de Wald z, les intervalles de confiance de Wald et les tests conjoints du khi-deux portant sur les blocs de coefficients. Ces tests conditionnent sur les autres colonnes du modèle ; leur interprétation dépend du codage et des interactions. Il ne s'agit pas de tests du rapport de vraisemblance ni de tests universellement équivalents à un type particulier de sommes de carrés d'ANOVA. Les blocs singuliers ne font pas l'objet d'un test. Les moyennes marginales estimées, les contrastes et les pentes utilisent la covariance robuste et des références asymptotiques. Pour des différences sur l'échelle de réponse, la grille est transformée à l'aide de la méthode delta. Le moteur robuste ne produit pas d'estimations des effets aléatoires, de graphiques mixtes ni de diagnostics conditionnels du GLMM.

L'estimateur suppose un nombre suffisant d'unités indépendantes dans chaque dimension de groupement et l'absence de dépendance supplémentaire non prise en compte. HC1 et la correction du nombre de clusters ne résolvent pas le problème des petits nombres de clusters. Le module signale une dimension comportant moins de 30 clusters : ce seuil est une convention d'alerte. Des effectifs de groupe déséquilibrés peuvent rendre l'inférence peu fiable au-delà de ce seuil. Une covariance indéfinie ou des variances non positives empêchent l'inférence ; le module ne corrige pas silencieusement les valeurs propres. Un GLM non convergent, de rang déficient ou présentant des probabilités binomiales ajustées extrêmes nécessite également un examen. Le moteur peut donc encore renvoyer une erreur d'ajustement ou de covariance.

La covariance robuste modifie l'incertitude des coefficients, pas le modèle de moyenne de travail. Elle n'estime ni effets aléatoires individuels, ni composantes de variance, ni ICC, ni prédictions propres à un groupe. Avec un lien non linéaire, les coefficients d'un modèle sans effets aléatoires peuvent différer des coefficients conditionnels du GLMM. Cette alternative est surtout pertinente lorsque les effets aléatoires constituent des paramètres de nuisance et que le modèle de moyenne reste pertinent scientifiquement. Elle ne corrige pas un biais dû à des variables omises ou à une moyenne mal spécifiée. Avec peu de clusters, envisagez des méthodes adaptées aux petits échantillons (par exemple CR2/Satterthwaite pour certains modèles à une dimension) ou des méthodes multi-dimensionnelles spécialisées ; ce moteur ne les implémente pas.

### 6. Diagnostics des moteurs mixtes

La section **Assumption checks** utilise les moyennes et variances conditionnelles ajustées. Les résidus quantiles comparent la distribution conditionnelle et l'observation ; le PIT des réponses discrètes est randomisé. La référence normale du graphique Q-Q reste approximative après estimation des paramètres et des effets aléatoires. Les résidus en fonction des valeurs ajustées et des prédicteurs révèlent d'éventuels motifs systématiques. Les résidus de Pearson utilisent la variance propre à la famille. Les VIF/GVIF décrivent la colinéarité des effets fixes. L'influence de travail constitue une approximation calculatoire, non un réajustement exact après retrait de chaque observation. Les graphiques Q-Q des effets aléatoires décrivent des modes estimés soumis à la rétraction ; ils ne constituent pas des tests formels de normalité.

Les simulations conditionnelles facultatives réutilisent un même ensemble de tirages sans réajuster les modèles. Elles fournissent des références ponctuelles à paramètres fixés et ne tiennent pas pleinement compte de l'incertitude d'estimation. Le nombre maximal de points affichés modifie seulement la représentation graphique. Les diagnostics de dépendance calculent des corrélations entre observations d'un même groupe, séparément pour chaque facteur. Les corrélations retardées nécessitent un ordre pertinent et se calculent au sein des groupes. Le retard désigne des positions, pas des durées physiques. Ces statistiques restent descriptives ; il ne s'agit ni d'un ICC résiduel, ni d'un test formel d'indépendance.

### 7. Exemple de rédaction

Lorsque le modèle mixte justifié demeure instable après examen du support des données et de la covariance, rapportez cette limite et précisez la quantité ciblée par l'alternative. Par exemple : « Nous avons ajusté un GLM Gamma avec un lien logarithmique pour le modèle de moyenne spécifié a priori. Pour tenir compte de la dépendance entre observations partageant un participant ou un stimulus, nous avons utilisé une covariance sandwich HC1 à deux dimensions et une inférence de Wald asymptotique. Nous rapportons le nombre de clusters dans chaque dimension, les estimations et les intervalles de confiance à 95 %. » Distinguez un éventuel GLMM d'analyse de sensibilité du GLM de travail principal.

### Références

- Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2011). Robust inference with multiway clustering. *Journal of Business & Economic Statistics*, 29(2), 238–249. https://doi.org/10.1198/jbes.2010.07136
- Zeileis, A., Köll, S., & Graham, N. (2020). Various versatile variances: An object-oriented implementation of clustered covariances in R. *Journal of Statistical Software*, 95(1). https://doi.org/10.18637/jss.v095.i01
- Structures de covariance de glmmTMB : https://glmmtmb.github.io/glmmTMB/articles/covstruct.html
- Documentation de sandwich : https://sandwich.r-forge.r-project.org/reference/vcovCL.html

## Effect sizes and response-scale effects

These optional outputs reuse the fitted model and its covariance matrix. No model is refitted. For the working GLM, the covariance is cluster-robust; for mixed models, it is model-based. All intervals are asymptotic and conditional on the fitted model, including any selected covariance rank.

- **Coefficient effect measures:** with a log link, exp(beta) is a conditional mean ratio and 100 × (exp(beta) − 1) is the corresponding percentage change for a one-unit change in a design column. For counts, it is an expected-count ratio; a rate ratio requires equal exposure or an appropriate offset. With a logit link, exp(beta) is an odds ratio for a binomial response (or an odds ratio of the mean for a continuous bounded response). With identity, beta is an unstandardised difference. Other links retain the coefficient on the link scale. Intercepts are excluded. Coding and interactions matter: sum-coded factor coefficients are not generally pairwise group comparisons. A separate table describes a fitted zero component, where present. Conditional component effects are distinct from effects on the overall expected response of a mixture.
- **Pairwise differences:** select variables in Estimated marginal means. The reference grid is transformed to the response scale before equal-weight averaging; pairwise differences are computed from these arithmetic means. For log and logit links, a separate table compares ratios of these arithmetic means or odds of these means. These need not equal exponentiated link-scale contrasts. The existing adjustment selection is passed to emmeans; emmeans may use a different adjustment for intervals where necessary. Up to 100 reference-grid means are supported.
- **Local slopes:** select one numeric variable in Estimated trends/conditional slopes and optional conditioning variables there. For a log link and a simple additive predictor, the derivative is beta × exp(eta). More generally it is the derivative of the inverse link times the derivative of eta, including interactions. emtrends approximates this derivative numerically on the response-scale reference grid. Intervals use the delta method.

For mixed models, reference-grid effects set random effects to zero. They are neither effects averaged across all observed rows nor effects integrated over the random-effects distribution. The conditional mean component is used for zero-inflated and hurdle models, excluding the separate zero component. A confidence interval can include values outside the natural support of a response-scale contrast because Wald inference is approximate. These outputs do not provide Cohen's d, partial R-squared, Nakagawa R-squared, or causal effects. No universal standardisation exists across these likelihoods. Interpret small-cluster, singular, and post-selection inference with caution.

Reference: emmeans documentation, Transformations and link functions (https://cran.r-project.org/package=emmeans).


## Tailles d’effet et effets sur l’échelle de la réponse

Ces sorties facultatives réutilisent le modèle ajusté et sa matrice de covariance, sans réajustement. Le GLM de travail utilise la covariance robuste multi-cluster ; les modèles mixtes utilisent leur covariance estimée. Les intervalles asymptotiques conditionnent l’inférence au modèle ajusté, y compris au rang sélectionné.

- **Mesures associées aux coefficients :** avec un lien log, exp(beta) est un rapport de moyennes conditionnelles et 100 × (exp(beta) − 1) la variation relative en pourcentage pour une unité de la colonne de la matrice de plan. Pour les comptages, il s’agit d’un rapport de nombres attendus ; un rapport de taux suppose des expositions identiques ou un offset adapté. Avec un lien logit, exp(beta) est un rapport de cotes pour une réponse binomiale (ou un rapport de cotes de la moyenne pour une réponse continue bornée). Avec un lien identité, beta est une différence non standardisée. Les autres liens conservent le coefficient sur l’échelle du lien. L’intercept est exclu. Le codage des facteurs et les interactions déterminent l’interprétation : avec des contrastes somme, un coefficient ne représente généralement pas une comparaison entre deux groupes. Une table distincte décrit la composante de zéros lorsqu’elle existe.
- **Différences deux à deux :** sélectionner les variables dans les moyennes marginales estimées. La transformation inverse du lien précède la moyenne arithmétique à poids égaux sur la grille de référence. Les différences portent sur ces moyennes. Avec les liens log et logit, une table distincte compare les rapports de ces moyennes arithmétiques ou de leurs cotes. Ces rapports peuvent différer des contrastes exponentiés sur l’échelle du lien. L’ajustement des comparaisons multiples est transmis à emmeans, qui peut adapter l’ajustement pour les intervalles. La table accepte au maximum 100 moyennes.
- **Pentes locales :** sélectionner une variable numérique dans les tendances estimées, puis éventuellement les variables de conditionnement. Avec un lien log et un prédicteur additif simple, la dérivée vaut beta × exp(eta). Plus généralement, elle multiplie la dérivée du lien inverse par celle du prédicteur linéaire, interactions comprises. emtrends approxime numériquement cette dérivée sur la grille de référence. Les intervalles reposent sur la méthode delta.

Dans les GLMM, les effets sur la grille fixent les effets aléatoires à zéro. Ils ne constituent ni des effets moyennés sur toutes les observations ni des effets intégrés sur la distribution des effets aléatoires. Dans les modèles à inflation de zéros ou hurdle, ils concernent la composante conditionnelle, sans la composante de zéros. Les intervalles de Wald peuvent dépasser le support naturel d’une différence. Cette extension ne fournit ni d de Cohen, ni R² partiel, ni R² de Nakagawa, ni effet causal. La standardisation dépend de la famille et de l’estimand. Interpréter avec prudence l’inférence après sélection de modèle, avec peu de clusters ou un ajustement singulier.

### Relative changes and finite predictor shifts

Relative change (%) = 100 × (ratio − 1). The confidence limits are obtained by applying the same monotonic transformation to the two ratio limits. With a log link, this applies to exp(beta) for each design column. For a logit link, exp(beta) is an odds ratio, not a ratio of means or a relative change in probability. Factor coding and interactions determine the meaning of a coefficient.

The pairwise response-scale option also reports ratios of arithmetic reference-grid means and their percentage changes whenever all compared means are strictly positive. This option is separate from the odds-ratio table. For binomial models, a ratio of probabilities is distinct from an odds ratio and a percentage change is distinct from a percentage-point difference. Interpret ratios only on scales with a meaningful zero. The selected EMM multiplicity adjustment is used where supported by emmeans.

Observed-profile factor comparisons use the factors selected in Estimated marginal means. Each factor is varied separately, assigning all fitted rows to one level and then another while retaining the other observed predictors. The first level in each displayed comparison is the numerator. The finite predictor shift uses the numeric variable selected in Estimated trends/conditional slopes, increasing it by the specified positive amount in original units. It compares each fitted row at x + step with that row at x. It also compares mean(x) + step with mean(x) on the reference grid, using the selected conditioning variables there. Extrapolation beyond the observed values or combinations is possible.

Two observed-profile estimands are reported, with equal weights for fitted rows: ratio of average means = mean(mu1)/mean(mu0), and average of profile ratios = mean(mu1/mu0). The latter corresponds to averaging the individual relative changes after multiplying (ratio − 1) by 100. The two can differ, particularly with interactions or nonlinear links. The observed-profile intervals use the delta method on the log-ratio scale, preserving covariance between the two predictions; they are pointwise, with no multiplicity correction. This is inference conditional on the fitted model and observed covariates, not a causal effect. Grouped binomial rows receive equal weight, not trial-count weights. The working GLM uses its cluster-robust covariance; mixed models use the fitted fixed-effect covariance.

Random effects are set to zero. These outputs concern the conditional component, not the mixture mean in zero-inflated or hurdle models. They do not integrate over the random-effects distribution. The observed-profile adapter requires raw predictors/interactions, a full-rank fixed-effect matrix, no offsets and strictly positive predicted means for all compared profiles. It verifies the reconstructed design against the fitted design and reports an error rather than silently using different contrast coding. Reference-grid ratios also require positive means. No model is refitted.


### Variations relatives et changements finis des prédicteurs

Variation relative (%) = 100 × (rapport − 1). Les deux bornes de l’intervalle de confiance reçoivent la même transformation monotone que le rapport. Avec un lien log, cette expression s’applique à exp(beta) pour chaque colonne du plan de régression. Avec un lien logit, exp(beta) représente un rapport de cotes, distinct du rapport de moyennes ou d’une variation relative de probabilité. Le codage des facteurs et les interactions déterminent l’interprétation du coefficient.

L’option de comparaisons par paires sur l’échelle de la réponse fournit aussi les rapports des moyennes arithmétiques de la grille de référence et leurs variations en pourcentage, lorsque toutes les moyennes comparées sont strictement positives. Les rapports de cotes restent dans une table distincte. Pour les modèles binomiaux, un rapport de probabilités diffère d’un rapport de cotes ; une variation en pourcentage diffère d’une différence en points de pourcentage. Les rapports s’interprètent sur une échelle dotée d’un zéro significatif. Les intervalles utilisent la correction de multiplicité des moyennes marginales lorsque emmeans la prend en charge.

Pour les comparaisons sur les profils observés, sélectionner les facteurs dans Estimated marginal means. Chaque facteur varie séparément : on attribue successivement deux modalités à toutes les lignes utilisées pour l’ajustement, en conservant les autres prédicteurs à leurs valeurs observées. La première modalité constitue le numérateur. Pour les changements finis, sélectionner un prédicteur continu dans Estimated trends/conditional slopes et préciser une augmentation strictement positive dans son unité initiale. La comparaison porte sur x + pas versus x pour chaque profil, ainsi que sur moyenne(x) + pas versus moyenne(x) dans la grille de référence, aux niveaux des variables de conditionnement sélectionnées. Ces comparaisons peuvent extrapoler au-delà des combinaisons ou valeurs observées.

Deux quantités sont calculées avec une pondération uniforme des lignes ajustées : le rapport des moyennes, moyenne(mu1)/moyenne(mu0), et la moyenne des rapports individuels, moyenne(mu1/mu0). La seconde donne la moyenne des variations relatives individuelles après transformation en pourcentage. Elles peuvent différer, en particulier en présence d’interactions ou de liens non linéaires. Les intervalles sur profils observés utilisent la méthode delta sur le logarithme du rapport, en conservant la covariance des deux prédictions. Ils sont ponctuels, sans correction de multiplicité. L’inférence conditionne sur le modèle et les covariables observées ; elle ne constitue pas un effet causal. Les lignes binomiales groupées reçoivent un poids égal et non un poids proportionnel au nombre d’essais. Le GLM de travail utilise sa covariance robuste multi-cluster ; les modèles mixtes utilisent la covariance estimée des effets fixes.

Les effets aléatoires sont fixés à zéro. Les résultats concernent la composante conditionnelle et non l’espérance globale des modèles à inflation de zéros ou hurdle. Ils n’intègrent pas la distribution des effets aléatoires. Le calcul sur profils observés exige des prédicteurs bruts et leurs interactions, une matrice des effets fixes de rang plein, l’absence d’offset et des moyennes prédites strictement positives pour chaque profil comparé. Il vérifie la concordance du plan reconstruit avec celui du modèle ajusté et signale une erreur en cas de divergence. Les rapports sur la grille de référence exigent également des moyennes positives. Aucun réajustement du modèle.
