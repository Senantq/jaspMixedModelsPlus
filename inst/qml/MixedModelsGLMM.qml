// Plus UI help revision 09
//
// Copyright (C) 2013-2018 University of Amsterdam
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as
// published by the Free Software Foundation, either version 3 of the
// License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public
// License along with this program.  If not, see
// <http://www.gnu.org/licenses/>.
//
import QtQuick
import QtQuick.Layouts
import JASP
import JASP.Controls
import "./common"		as MM

Form {
	info: qsTr("Generalized Linear Mixed Models allow you to model a linear relationship between one or more explanatory variable(s) and a dependent variable in cases where the observations are not independent, but clustered within one or several random effects grouping factors (e.g., repeated measures across participants or items, children within schools). They are generalizations of Linear Mixed Models and allow you to model response variables that are not continuous using different likelihoods and link functions.") + "\n" +
	"## " + qsTr("Assumptions") + "\n" +
	"- " + qsTr("Linearity and additivity: The response variable is related to all predictors according to the link function and the effects of the predictors are additive on the linear scale.") + "\n" +
	"- " + qsTr("Independence of errors: The errors are uncorrelated with each other after taking the model (i.e., fixed effects and random effects structure) into account.") + "\n" +
	"- " + qsTr("Conditional variance: The variance follows the selected response family and dispersion model.") + "\n" +
	"- " + qsTr("Distribution of errors: The errors are distributed according to the distributional family.") + "\n\n" +
	qsTr("The analysis uses sum contrast encoding for categorical (nominal and ordinal) predictors (R uses dummy encoding by default). This scheme is used for better interpretability of models with interactions. However, the fixed and random effects estimates will differ from those obtained from R with default settings. We advise using the 'Estimated marginal means' section for obtaining mean estimates at individual factor levels. For comparing the mean estimates, use the contrasts option. To change the contrast encoding for the analysis use Factor contrast dropdown in the Options section.") + "\n\n" +
	qsTr("The analysis uses a long data format.")

	id: form
	property bool useTmb: mmBackend.currentValue === "glmmTMB"
    property bool useClusterRobust: mmBackend.currentValue === "clusterRobust"

	Formula
	{
		lhs: "dependent"
		rhs: form.useClusterRobust ? ["fixedEffects"] : ["fixedEffects", {randomEffects: "randomEffects"}]
	}

	Group
	{

		DropDown
        {
            info: qsTr("Choose the fitting engine before assigning variables. glmmTMB supports structured covariance, zero components and dispersion modelling. The lme4/afex engine retains the original JASP workflow."); name: "mmBackend"
            id: mmBackend
            label: qsTr("Estimation engine")
            indexDefaultValue: 0
            values: [ { label: "lme4 / afex", value: "lme4" }, { label: "glmmTMB", value: "glmmTMB" }, { label: qsTr("GLM with cluster-robust SE"), value: "clusterRobust" } ]
        }
        DropDown
		{
			name:				"family"
			label:				qsTr("Family"); info: qsTr("Distribution function whose likelihood will be used for the dependent variable. Several options are available.")
			id:					family
			indexDefaultValue:	0
			values: [
				{ label: qsTr("Bernoulli"),				value: "bernoulli"},
				{ label: qsTr("Binomial"),				value: "binomial"},
				{ label: qsTr("Gaussian"),				value: "gaussian"},
				{ label: qsTr("Gamma"),					value: "gamma"},
				{ label: qsTr("Inverse Gaussian"),		value: "inverseGaussian"},
				{ label: qsTr("Poisson"),				value: "poisson"},
                { label: qsTr("Negative binomial NB1 (glmmTMB)"), value: "nbinom1" },
                { label: qsTr("Negative binomial NB2 (glmmTMB)"), value: "nbinom2" },
                { label: qsTr("Beta (glmmTMB)"), value: "beta" }
			].filter(function(item) { return form.useTmb ? item.value !== "inverseGaussian" : ["nbinom1", "nbinom2", "beta"].indexOf(item.value) === -1 })

			property var familyMap:
			{
				"bernoulli":			["logit", "probit", "cauchit", "cloglog", "log"],
				"binomial":				["logit", "probit", "cauchit", "cloglog", "log"],
				"gaussian":				["identity", "log", "inverse"],
				"gamma":				["identity", "log", "inverse"],
				"inverseGaussian":		["identity", "log", "inverse"],
				"poisson":				["identity", "log", "sqrt"],
                "nbinom1": ["log", "identity", "sqrt"],
                "nbinom2": ["log", "identity", "sqrt"],
                "beta": ["logit", "probit", "cloglog", "cauchit"]
			}

			property var familyDefault:
			{
				"bernoulli":		"logit",
				"binomial":			"logit",
				"gaussian":			"identity",
				"gamma":			"log",
				"inverseGaussian":	"log",
				"poisson":			"log",
                "nbinom1": "log",
                "nbinom2": "log",
                "beta": "logit"
			}

			onCurrentValueChanged:
			{
				if (familyMap[currentValue] && !familyMap[currentValue].includes(link.value))
				{
					for (var i = 0; i < link.buttons.length; i++)
						if (familyMap[currentValue].includes(link.buttons[i].parent.value))
						{
							link.buttons[i].parent.click()
							break;
						}
				}
			}
		}

		RadioButtonGroup
		{
			id:						link
			name:					"link"
			title:					qsTr("Link"); info: qsTr("Link function that will be used to model the mean parameter of the selected distribution function.")
			radioButtonsOnSameRow:	true

			RadioButton
			{
				label:		qsTr("Logit")
				value:		"logit"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "logit"
			}

			RadioButton
			{
				label:		qsTr("Probit")
				value:		"probit"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "probit"
			}

			RadioButton
			{
				label:		qsTr("Cauchit")
				value:		"cauchit"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "cauchit"
			}

			RadioButton
			{
				label:		qsTr("Complementary LogLog")
				value:		"cloglog"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "cloglog"
			}

			RadioButton
			{
				label:		qsTr("Identity")
				value:		"identity"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "identity"
			}

			RadioButton
			{
				label:		qsTr("Log")
				value:		"log"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "log"
			}

			RadioButton
			{
				label:		qsTr("Sqrt")
				value:		"sqrt"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "sqrt"
			}

			RadioButton
			{
				label:		qsTr("Inverse")
				value:		"inverse"
				visible:	(family.familyMap[family.currentValue] || []).includes(value)
				checked:	family.familyDefault[family.currentValue] == "inverse"
			}
		}
	}

	VariablesForm
	{
		preferredHeight: 350 * jaspTheme.uiScale
		removeInvisibles: true

		AvailableVariablesList
		{
			name:				"allVariablesList"
		}

		AssignedVariablesList
		{
			name:				"dependent"
			title:				qsTr("Dependent variable"); info: qsTr("Dependent (response) variable.")
			allowedColumns: 	family.currentValue === "bernoulli" ? ["nominal"] : ["scale"]
			allowTypeChange:	true
			singleVariable:		true
		}

		AssignedVariablesList
		{
			visible:			active
			name:				"dependentAggregation"
			title:				qsTr("Number of trials"); info: qsTr("Number of trials, only applicable if the Binomial (aggregated) family is selected.")
			singleVariable:		true
			allowedColumns:		["scale"]

			onEnabledChanged: if (!enabled && count > 0) itemDoubleClicked(0)

			property bool active:	family.currentValue == "binomial"
			onActiveChanged:		if (!active && count > 0) itemDoubleClicked(0)
		}

		AssignedVariablesList
		{
			name:				"fixedVariables"
			title:				qsTr("Fixed effects variables"); info: qsTr("Variables used as the fixed effects predictors (the model terms can be specified under Model section). These are usually the variables of primary scientific interest.")
			allowedColumns:		["nominal", "scale"]
			allowTypeChange:	true
		}

		AssignedVariablesList
		{
			name:				"randomVariables"
			title: form.useClusterRobust ? qsTr("Cluster identifiers (1 to 4)") : qsTr("Random effects grouping factors"); info: qsTr("Categorical variable(s) specifying clusters of observations (i.e., several observations per level of a random effects grouping factor). These are typically variables, such as participants or items, one wants to generalize over. Factors with very few levels (i.e., fewer than five or six levels) should not be used as random effects grouping factors as the number of levels determines the power of the fixed effects tests (Westfall, Kenny, & Judd, 2014). The random effects structure (i.e., random intercepts, random slopes, and correlations among random effects parameters) can be specified under Model - Random effects. The default random effects structure is the automatically determined 'maximal random effects structure justified by the design' (Barr, Levy, Scheepers, & Tily, 2013).")
			allowedColumns:		["nominal"]
		}
	}

	Section
{
	title:			qsTr("Model")

	info: qsTr("Specify fixed effects and random-effect terms, then optionally override the covariance of one block. The original correlation setting applies to blocks without an explicit override.")
	property string analysisType:		"frequentist"

	VariablesForm
	{
		preferredHeight: jaspTheme.smallDefaultVariablesFormHeight

		AvailableVariablesList
		{
			name:	"availableModelComponents"
			title:	qsTr("Model components")
			info: qsTr("All the fixed effects variables that can be included in the model.")
			source:	"fixedVariables"
		}

		AssignedVariablesList
		{
			id:				fixedEffects
			name:			"fixedEffects"
			title:			qsTr("Fixed effects")
			info: qsTr("The independent variables in the model. By default, all the main effects of the specified independent variables and their interactions are included in the model. To include more interactions, click multiple variables (e.g., by holding the ctrl/cmd button on your keyboard while clicking) and drag those into the Fixed effects box.")
			listViewType:	JASP.Interaction
			allowTypeChange:false
			addInteractionsByDefault: false
		}

		CheckBox
		{
			label:		qsTr("Include intercept")
			info: qsTr("Include the intercept in the model.")
			name:		"includeIntercept"
			checked:	true
			visible:	analysisType == "frequentist" // stanova cannot summarize no-intercept models
		}
	}

	ComponentsList
	{
		id:					randomEffects
		title:				qsTr("Random effects")
		info: qsTr("The random effects organized by random effects grouping factors. By default, all of the random effects corresponding to the fixed effects are included and JASP internally checks and removes non-estimable random effects. That is, the default corresponds to the maximal random effects structure justified by the design. Unticking the boxes on the left of the variable names removes the random effect from the corresponding random effects grouping factor.")
		name:				"randomEffects"
		source:				"randomVariables"
		visible: count > 0 && !form.useClusterRobust
        enabled: visible
		property var alwaysAvailable:
		[
			{ label:	"Intercept",		value: "Intercept"}
		]

		rowComponent: Group
		{
			RowLayout
			{
				width:		randomComponentsList.width
				Label		{ text: qsTr("Random components (%1)").arg(rowValue);	width: parent.width / 2 }
				CheckBox	{ visible: !form.useTmb; label: qsTr("Correlations"); info: qsTr("For original block settings, estimate correlations among random coefficients. An explicit covariance override below determines the selected block instead. Other blocks keep their original settings.") ;name: "correlations"; checked: true; preferredWidth: parent.width / 2 }
			}

			VariablesList
			{
				id				: randomComponentsList
				name			: "randomComponents"
				source			: [{values: randomEffects.alwaysAvailable}, "fixedEffects"]
				listViewType	: JASP.AssignedVariables
				preferredHeight	: 120 * preferencesModel.uiScale
				preferredWidth	: randomEffects.availableWidth
				draggable		: false
				optionKey		: "value"
				interactionHighOrderCheckBox: "randomSlopes"

				rowComponent: CheckBox { name: "randomSlopes"; checked: true }
			}
		}
	}

    Group {
        title: qsTr("Legacy covariance override")
        visible: form.useTmb && mmTmbCovariance.currentValue !== "original"
        enabled: visible
        info: qsTr("For saved analyses only. Select Original block settings to switch to covariance by grouping factor.")
        DropDown {
            name: "mmTmbCovariance"
            id: mmTmbCovariance
            label: qsTr("Random-effects covariance")
            indexDefaultValue: 0
            values: [ { label: qsTr("Original block settings"), value: "original" }, { label: qsTr("Unstructured"), value: "us" }, { label: qsTr("Heterogeneous diagonal"), value: "diag" }, { label: qsTr("Homogeneous diagonal"), value: "homdiag" }, { label: qsTr("Compound symmetry"), value: "cs" }, { label: "AR(1)", value: "ar1" }, { label: qsTr("Toeplitz"), value: "toep" }, { label: qsTr("Reduced rank"), value: "rr" } ]
        }
        IntegerField { name: "mmTmbCovBlock"; label: qsTr("Random-effect block index"); defaultValue: 1; min: 1; max: 1000; visible: mmTmbCovariance.currentValue !== "original"; enabled: visible; info: qsTr("See the numbered random-effect blocks table. Other blocks keep their original covariance settings.") }
        Group {
            title: qsTr("Reduced-rank selection")
            visible: mmTmbCovariance.currentValue === "rr"
            enabled: visible
            DropDown {
                info: qsTr("AIC and BIC compare likelihood and complexity on identical data. Cross-validation selects by held-out RMSE. Manual rank fits only the requested rank."); name: "mmTmbRankCriterion"; id: mmTmbRankCriterion; label: qsTr("Rank selection"); indexDefaultValue: 0
                values: [ { label: "BIC", value: "BIC" }, { label: "AIC", value: "AIC" }, { label: qsTr("Cross-validation (RMSE)"), value: "CV" }, { label: qsTr("Manual rank"), value: "manual" } ]
            }
            IntegerField { name: "mmTmbRank"; label: qsTr("Rank"); defaultValue: 1; min: 1; max: 10000; visible: mmTmbRankCriterion.currentValue === "manual"; enabled: visible }
            DropDown {
                info: qsTr("Exhaustive search attempts every integer rank from one to the random-effect design dimension. Custom search only fits the supplied ranks."); name: "mmTmbRankCandidates"; id: mmTmbRankCandidates
                label: qsTr("Candidate ranks"); indexDefaultValue: 0
                visible: mmTmbRankCriterion.currentValue !== "manual"; enabled: visible
                values: [ { label: qsTr("All possible ranks"), value: "all" }, { label: qsTr("Custom ranks"), value: "custom" } ]
            }
            TextField {
                name: "mmTmbRankValues"; label: qsTr("Ranks"); defaultValue: "1"
                visible: mmTmbRankCriterion.currentValue !== "manual" && mmTmbRankCandidates.currentValue === "custom"; enabled: visible
                info: qsTr("Enter comma-separated integers or inclusive ranges, e.g. 1, 3, 5:8.")
            }
            DropDown {
                name: "mmTmbCVMode"; label: qsTr("Cross-validation target"); indexDefaultValue: 0
                visible: mmTmbRankCriterion.currentValue === "CV"; enabled: visible
                values: [ { label: qsTr("New groups (random effects set to zero)"), value: "newGroups" }, { label: qsTr("Within groups (training random effects)"), value: "withinGroups" } ]
            }
            IntegerField { name: "mmTmbFolds"; label: qsTr("Folds"); defaultValue: 5; min: 2; max: 100; visible: mmTmbRankCriterion.currentValue === "CV"; enabled: visible }


            Text { text: qsTr("Exhaustive selection attempts every rank from 1 to the random-effect design dimension. Custom selection attempts only the entered ranks. Both may require many model fits."); wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }

    }

    Group {
        title: qsTr("Covariance by grouping factor")
        visible: form.useTmb && mmTmbCovariance.currentValue === "original"
        enabled: visible
        info: qsTr("Choose covariance for each grouping factor. Original covariance preserves the saved correlation setting. A single grouping factor may use reduced rank; other factors may use any non-reduced-rank structure. Rank is searched within the chosen factor's design dimension.")
        ComponentsList {
            name: "mmTmbGroupCovariances"
            source: "randomVariables"
            visible: count > 0
            rowComponent: Group {
                Label { text: rowValue }
                DropDown {
                    name: "covKind"; id: covKind09; label: qsTr("Covariance"); indexDefaultValue: 0
                    values: [ {label: qsTr("Original covariance"), value: "original"}, {label: qsTr("Unstructured"), value: "us"}, {label: qsTr("Heterogeneous diagonal"), value: "diag"}, {label: qsTr("Homogeneous diagonal"), value: "homdiag"}, {label: qsTr("Compound symmetry"), value: "cs"}, {label: "AR(1)", value: "ar1"}, {label: qsTr("Toeplitz"), value: "toep"}, {label: qsTr("Reduced rank"), value: "rr"} ]
                }
                Group {
                    visible: covKind09.currentValue === "rr"; enabled: visible
                    DropDown {
                        name: "covRankCriterion"; id: covCriterion09; label: qsTr("Rank selection"); indexDefaultValue: 0
                        values: [ {label: "BIC", value: "BIC"}, {label: "AIC", value: "AIC"}, {label: qsTr("Cross-validation (RMSE)"), value: "CV"}, {label: qsTr("Manual rank"), value: "manual"} ]
                    }
                    IntegerField { name: "covRank"; label: qsTr("Rank"); defaultValue: 1; min: 1; max: 10000; visible: covCriterion09.currentValue === "manual"; enabled: visible }
                    DropDown {
                        name: "covRankCandidates"; id: covCandidates09; label: qsTr("Candidate ranks"); indexDefaultValue: 0
                        visible: covCriterion09.currentValue !== "manual"; enabled: visible
                        values: [ {label: qsTr("All possible ranks"), value: "all"}, {label: qsTr("Custom ranks"), value: "custom"} ]
                    }
                    TextField { name: "covRankValues"; label: qsTr("Ranks"); defaultValue: "1"; visible: covCriterion09.currentValue !== "manual" && covCandidates09.currentValue === "custom"; enabled: visible; info: qsTr("Enter integers or increasing inclusive ranges, e.g. 1,3,5:8.") }
                    DropDown {
                        name: "covCVMode"; label: qsTr("Cross-validation target"); indexDefaultValue: 0
                        visible: covCriterion09.currentValue === "CV"; enabled: visible
                        values: [ {label: qsTr("New groups (random effects set to zero)"), value: "newGroups"}, {label: qsTr("Within groups (training random effects)"), value: "withinGroups"} ]
                    }
                    IntegerField { name: "covFolds"; label: qsTr("Folds"); defaultValue: 5; min: 2; max: 100; visible: covCriterion09.currentValue === "CV"; enabled: visible }
                }
            }
        }
    }


    Group {
        title: qsTr("Zero component")

        info: qsTr("Model the probability of a structural zero separately from the conditional response. An intercept-only model assumes constant probability; independent terms allow it to depend on predictors.")
        visible: form.useTmb && ["poisson", "nbinom1", "nbinom2", "gamma"].indexOf(family.currentValue) !== -1
        enabled: visible
        DropDown {
            name: "mmTmbZI"
            id: mmTmbZI
            label: qsTr("Zero component")
            indexDefaultValue: 0
            values: [ { label: qsTr("None"), value: "none" }, { label: qsTr("Intercept only"), value: "intercept" }, { label: qsTr("All selected fixed effects"), value: "fixed" }, { label: qsTr("Independent predictor terms"), value: "drag" }, { label: qsTr("Legacy indexed terms"), value: "selected" } ].filter(function(item) { return ["poisson", "nbinom1", "nbinom2", "gamma"].indexOf(family.currentValue) !== -1 || item.value === "none" })
        }
        TextField { name: "mmTmbZITerms"; label: qsTr("Legacy predictor indices"); defaultValue: ""; visible: mmTmbZI.currentValue === "selected"; enabled: visible }
        VariablesForm {
            preferredHeight: jaspTheme.smallDefaultVariablesFormHeight
            visible: mmTmbZI.currentValue === "drag"
            enabled: visible
            AvailableVariablesList {
                name: "mmTmbZIAvailable"
                title: qsTr("Available predictors")
                source: "fixedVariables"
            }
            AssignedVariablesList {
                name: "mmTmbZIModelTerms"
                title: qsTr("Zero component terms")
                listViewType: JASP.Interaction
                allowTypeChange: false
                addInteractionsByDefault: false
                info: qsTr("Select multiple predictors and drag them together to add an interaction.")
            }
            CheckBox { name: "mmTmbZIIntercept"; label: qsTr("Include intercept"); checked: true }
        }

    }

    Group {
        title: qsTr("Dispersion model")

        info: qsTr("Model distribution-specific dispersion separately from the mean. For Gaussian models this controls residual variation; for negative binomial models the parameter has a family-specific interpretation.")
        visible: form.useTmb && ["gaussian", "gamma", "nbinom1", "nbinom2", "beta"].indexOf(family.currentValue) !== -1
        enabled: visible
        DropDown {
            name: "mmTmbDisp"
            id: mmTmbDisp
            label: qsTr("Dispersion model")
            indexDefaultValue: 0
            values: [ { label: qsTr("Constant"), value: "constant" }, { label: qsTr("All selected fixed effects"), value: "fixed" }, { label: qsTr("Independent predictor terms"), value: "drag" }, { label: qsTr("Legacy indexed terms"), value: "selected" }, { label: qsTr("Zero residual variance (Gaussian only)"), value: "zero" } ].filter(function(item) { return (["poisson", "bernoulli", "binomial"].indexOf(family.currentValue) === -1 && (item.value !== "zero" || family.currentValue === "gaussian")) || item.value === "constant" })
        }
        TextField { name: "mmTmbDispTerms"; label: qsTr("Legacy predictor indices"); defaultValue: ""; visible: mmTmbDisp.currentValue === "selected"; enabled: visible }
        VariablesForm {
            preferredHeight: jaspTheme.smallDefaultVariablesFormHeight
            visible: mmTmbDisp.currentValue === "drag"
            enabled: visible
            AvailableVariablesList {
                name: "mmTmbDispAvailable"
                title: qsTr("Available predictors")
                source: "fixedVariables"
            }
            AssignedVariablesList {
                name: "mmTmbDispModelTerms"
                title: qsTr("Dispersion terms")
                listViewType: JASP.Interaction
                allowTypeChange: false
                addInteractionsByDefault: false
                info: qsTr("Select multiple predictors and drag them together to add an interaction.")
            }
            CheckBox { name: "mmTmbDispIntercept"; label: qsTr("Include intercept"); checked: true }
        }

    }
}

	MM.MixedModelsOptions { title: qsTr("Statistics"); allMethodOptions: false; visible: !form.useTmb && !form.useClusterRobust; enabled: visible }

    Section {
        title: qsTr("Cluster-robust inference")
        visible: form.useClusterRobust
        enabled: visible
        info: qsTr("Fits a working GLM without random effects. One to four grouping factors define HC1 sandwich covariance, with cluster-count correction and asymptotic Wald inference. Coefficients need not target the same effects as a GLMM. Use Gaussian identity for a linear mixed-model alternative.")
        DropDown { name: "mmRobustContrast"; label: qsTr("Factor contrast"); indexDefaultValue: 0
            values: [ { label: qsTr("Sum"), value: "sum" }, { label: qsTr("Treatment"), value: "treatment" } ] }
        CIField { name: "mmRobustCI"; label: qsTr("Coefficient confidence interval") }
    }

    Section {
        title: qsTr("Estimation settings")
        expanded: false
        info: qsTr("Choose contrasts, optimiser, iteration budget and likelihood threads. A convergence code of zero is not sufficient if the Hessian is invalid.")
        visible: form.useTmb
        enabled: visible
        DropDown {
            name: "mmTmbContrast"
            label: qsTr("Factor contrast")
            indexDefaultValue: 0
            values: [ { label: qsTr("Sum"), value: "sum" }, { label: qsTr("Treatment"), value: "treatment" } ]
        }
        DropDown {
            info: qsTr("Select the numerical optimiser. Difficult fits may benefit from alternative optimisers or multiple residual-based starts. Check convergence and the Hessian."); name: "mmTmbOptimizer"
            label: qsTr("Optimizer")
            indexDefaultValue: 0
            values: [ { label: "nlminb", value: "nlminb" }, { label: "BFGS", value: "BFGS" }, { label: "L-BFGS-B", value: "L-BFGS-B" }, { label: "CG", value: "CG" }, { label: "Nelder-Mead", value: "Nelder-Mead" } ]
        }
        IntegerField { name: "mmTmbIterations"; label: qsTr("Optimizer iteration budget"); defaultValue: 1000; min: 10; max: 2147483647 }
        IntegerField { name: "mmTmbThreads"; label: qsTr("Likelihood threads (non-RR models)"); defaultValue: 1; min: 1; max: 128; enabled: mmTmbCovariance.currentValue !== "rr" }


        Group {
            title: qsTr("Reduced-rank initialisation")
            visible: form.useTmb
            enabled: visible
            DropDown {
                name: "mmTmbStart"; id: mmTmbStart; label: qsTr("Initialisation"); indexDefaultValue: 0
                values: [ { label: qsTr("Default"), value: "default" }, { label: qsTr("Residual-based"), value: "res" } ]
            }
            DoubleField { name: "mmTmbJitter"; label: qsTr("Initialisation jitter SD"); defaultValue: 0; min: 0; max: 10; decimals: 3; enabled: mmTmbStart.currentValue === "res" }
            IntegerField { name: "mmTmbStarts"; label: qsTr("Initialisations per rank"); defaultValue: 1; min: 1; max: 100; enabled: mmTmbStart.currentValue === "res" }

            IntegerField { name: "mmTmbRankSeed"; label: qsTr("Rank selection seed"); defaultValue: 42; min: 0; max: 2147483647 }
        }
}





    Section {
        title: qsTr("Statistics")
        expanded: false
        info: qsTr("Wald tests use the fitted covariance. Nested likelihood-ratio tests and parametric bootstrap require additional model fits. Inference after selecting a rank is conditional on the selected model.")
        visible: form.useTmb
        enabled: visible
        DropDown {
            name: "mmTmbWald"
            label: qsTr("Conditional omnibus Wald tests")
            indexDefaultValue: 0
            values: [ { label: qsTr("Type III"), value: "3" }, { label: qsTr("Type II"), value: "2" }, { label: qsTr("None"), value: "none" } ]
        }
        CheckBox { name: "mmTmbShowRE"; label: qsTr("Random effect estimates") }
        DropDown {
            name: "mmTmbNested"; id: mmTmbNested; label: qsTr("Additional nested fixed-effect tests"); indexDefaultValue: 0
            values: [ { label: qsTr("None"), value: "none" }, { label: qsTr("Likelihood ratio"), value: "lrt" }, { label: qsTr("Parametric bootstrap"), value: "bootstrap" } ]
        }
        IntegerField { name: "mmTmbBootSamples"; label: qsTr("Bootstrap samples"); defaultValue: 199; min: 20; max: 10000; enabled: mmTmbNested.currentValue === "bootstrap" }
        IntegerField { name: "mmTmbBootSeed"; label: qsTr("Bootstrap seed"); defaultValue: 42; min: 0; max: 2147483647; enabled: mmTmbNested.currentValue === "bootstrap" }
        DropDown {
            name: "mmTmbEmmComponent"; label: qsTr("Marginal means / trends component"); indexDefaultValue: 0
            values: [ { label: qsTr("Conditional"), value: "cond" }, { label: qsTr("Zero component"), value: "zi" }, { label: qsTr("Dispersion"), value: "disp" }, { label: qsTr("Expected response (including zeros)"), value: "response" } ]
        }
        CheckBox { name: "mmTmbEmmPlot"; label: qsTr("Plot estimated marginal means") }

    }
	MM.MixedModelsPlots { visible: !form.useTmb && !form.useClusterRobust; enabled: visible }

    Section {
        title: qsTr("Effect sizes and response-scale effects")
        expanded: false
        info: qsTr("Conditional effect measures and reference-grid effects. Inference uses the fitted covariance (cluster-robust for the working GLM). Random effects are set to zero for response-scale means and slopes; these are not sample-average or population-integrated effects.")
        CheckBox { name: "mmEffectCoefficients"; label: qsTr("Coefficient effect measures (mean ratios, odds ratios, differences)") }
        CheckBox { name: "mmEffectDifferences"; label: qsTr("Pairwise differences, ratios and relative changes on the response scale"); info: qsTr("Select the reference-grid variables in Estimated marginal means. Uses the conditional mean, excluding the separate zero component.") }
        CheckBox { name: "mmEffectSlopes"; label: qsTr("Local slopes on the response scale"); info: qsTr("Select a numeric predictor in Estimated trends/conditional slopes. Computes a derivative of the conditional mean on the response scale.") }
        CheckBox { name: "mmEffectObserved"; label: qsTr("Relative changes averaged over observed profiles (factors)"); info: qsTr("Select factors in Estimated marginal means. Each factor is varied separately, retaining the observed values of other predictors. Reports the ratio of average means and the average of profile ratios.") }
        CheckBox { id: mmEffectFiniteRelative; name: "mmEffectFinite"; label: qsTr("Relative change for a finite predictor shift"); info: qsTr("Select one numeric predictor in Estimated trends/conditional slopes. Compares x + step with x on the observed profiles, and mean(x) + step with mean(x) on the reference grid.")
            DoubleField { name: "mmEffectStep"; label: qsTr("Increase (original units)"); defaultValue: 1; min: 0.000001; max: 1000000000; decimals: 6; enabled: mmEffectFiniteRelative.checked }
        }
        CIField { name: "mmEffectCI"; label: qsTr("Confidence interval") }
    }

	Section
	{
		title:		qsTr("Estimated marginal means")
		expanded:	false

		VariablesForm
		{
			preferredHeight:	250 * jaspTheme.uiScale

			AvailableVariablesList
			{
				name:	"availableModelComponentsMeans"
				title:	qsTr("Model variables"); info: qsTr("Fixed effects variables that can be used for computing estimated marginal means.")
				source: [{ name: "fixedEffects", use: "noInteraction" }]
			}

			AssignedVariablesList
			{
				id:		marginalMeans
				name:	"marginalMeansTerms"
				title:	qsTr("Selected variables"); info: qsTr("Variables for which the estimated marginal means will be computed.")
			}
		}

		CIField
		{
			name:	"marginalMeansCiLevel"
			label:	qsTr("Confidence interval"); info: qsTr("Width of the confidence interval. Set at 95% by default, which can be changed by the user.")
		}

		DoubleField
		{
			id:				marginalMeansSD
			name:			"marginalMeansSd"
			label:			qsTr("SD factor covariates"); info: qsTr("Specifies the 'levels' of continuous variables (expressed in standard deviations) over which the estimated marginal means are computed.")
			defaultValue: 	1
			min:			0
			enabled:		marginalMeans.columnsTypes.includes("scale")
		}

		Group
		{
			columns: 2

			CheckBox
			{
				name:	"marginalMeansComparison"
				id:		marginalMeansCompare
				label:	qsTr("Compare marginal means to:"); info: qsTr("Value to which the estimated marginal means will be compared.")
			}

			DoubleField
			{
				enabled:	marginalMeansCompare.checked
				name:		"marginalMeansComparisonWith"
			}
		}

		CheckBox
		{
			name: "marginalMeansResponse"
			label: qsTr("Response scale"); info: qsTr("Whether the estimated marginal means should be computed on the response scale or untransformed linear scale. The response scale is selected by default.")
			checked: true
		}

		CheckBox
		{
			name:	"marginalMeansContrast"
			id:		marginalMeansContrast
			label:	qsTr("Specify contrasts"); info: qsTr("Creates a table for specifying contrasts based on the estimated marginal means. The first column contains row indices corresponding to the estimated marginal means output table. Columns with variable names show the levels of each variable for the respective marginal mean. Columns labeled ‘Contrast x’ are used to define contrasts. To specify a contrast between two marginal means, enter -1 and 1 in the corresponding rows. Interactions can be tested by defining differences in marginal means of one variable across levels of another.")
		}

		DropDown
		{
			name:	"marginalMeansPAdjustment"
			label:	qsTr("P-value adjustment"); info: qsTr("To correct for multiple comparison testing and avoid Type I errors, different methods for correcting the p-value are available.")
			values:
			[
				{ label: "Holm", info: qsTr("This method is also called sequential Bonferroni, and is considered less conservative than the Bonferroni method.")	,				value: "holm"},
				{ label: qsTr("Multivariate-t"), info: qsTr("Correction that takes into account that test results might be correlated. Best suited for multivariate models.")	,value: "mvt"},
				{ label: "Scheffé",	info: qsTr("Adjusting significance levels in a linear regression, to account for multiple comparisons. This method is considered to be quite conservative.")	,			value: "scheffe"},
				{ label: "Tukey", info: qsTr("Compare all possible pairs of group means. This correction can be used when the groups of the independent variable have an equal sample size and variance.")	,				value: "tukey"},
				{ label: qsTr("None"), info: qsTr("No adjustment is conducted.") ,				value: "none"},
				{ label: "Bonferroni", info: qsTr("This correction is considered conservative. The risk of Type I error is reduced, however, the statistical power decreases as well.")	,			value: "bonferroni"},
				{ label: "Hommel",	info: qsTr("This correction is considered to be more powerful but less conservative than Bonferroni and Holm corrections. Recommended for a small number of tests.")	,			value: "hommel"}
			]
		}

		CustomContrastsTableView
		{
			Layout.columnSpan:	2
			visible:			marginalMeansContrast.checked
			name:				"contrasts"
			source:				"marginalMeansTerms"
			scaleFactor:		marginalMeansSD.value
		}
	}

	Section
	{
		title:		qsTr("Estimated trends/conditional slopes")
		expanded:	false

		VariablesForm
		{
			preferredHeight: 100 * jaspTheme.uiScale

			AvailableVariablesList
			{
				name:	"availableModelComponentsTrends1"
				title:	qsTr("Continuous variables"); info: qsTr("Continuous fixed effects variables that can be used for estimating the conditional slopes.")
				source: [ { name: "fixedEffects", use: "type=scale"} ]
			}

			AssignedVariablesList
			{
				singleVariable:	true
				name:			"trendsTrendVariable"
				title:			qsTr("Trend variable"); info: qsTr("Variables for which the estimated conditional slopes will be computed.")
			}
		}

		VariablesForm
		{
			preferredHeight: 250 * jaspTheme.uiScale

			AvailableVariablesList
			{
				name:	"availableModelComponentsTrends2"
				title:	qsTr("Model variables"); info: qsTr("Fixed effects variables over which the conditional slopes can be computed.")
				source:	[{ name: "fixedEffects", use: "noInteraction" }]
			}

			AssignedVariablesList
			{
				id:		trendsVariables
				name:	"trendsVariables"
				title:	qsTr("Selected variables"); info: qsTr("Variables over which the conditional slopes will be computed.")
			}
		}

		CIField
		{
			name:	"trendsCiLevel"
			label:	qsTr("Confidence interval"); info: qsTr("Width of the confidence interval. Set at 95% by default, which can be changed by the user.")
		}

		DoubleField
		{
			id:				trendsSD
			name:			"trendsSd"
			label:			qsTr("SD factor covariates"); info: qsTr("Specifies the 'levels' of continuous variables (expressed in standard deviations) over which the conditional slopes are computed.")
			defaultValue:	1
			min:			0
			enabled:		trendsVariables.columnsTypes.includes("scale")
		}

		Group
		{
			columns: 2

			CheckBox
			{
				name:	"trendsComparison"
				id:		trendsCompare
				label:	qsTr("Compare trends to:"); info: qsTr("Value to which the estimated conditional slopes will be compared.")
			}

			DoubleField
			{
				enabled:	trendsCompare.checked
				name:		"trendsComparisonWith"
			}
		}

		CheckBox
		{
			name:	"trendsContrast"
			id:		trendsContrast
			label:	qsTr("Specify contrasts"); info: qsTr("Creates a table for specifying contrasts based on the estimated conditional slopes. The first column contains row indices corresponding to the estimated conditional slopes output table. Columns with variable names show the levels of each variable for the respective conditional slope. Columns labeled ‘Contrast x’ are used to define contrasts. To specify a contrast between two conditional slopes, enter -1 and 1 in the corresponding rows. Interactions can be tested by defining differences in conditional slopes of one variable across levels of another.")
		}

		DropDown
		{
			name:	"trendsPAdjustment"
			label:	qsTr("P-value adjustment"); info: qsTr("To correct for multiple comparison testing and avoid Type I errors, different methods for correcting the p-value are available.")
			values:
			[
				{ label: "Holm", info: qsTr("This method is also called sequential Bonferroni, and is considered less conservative than the Bonferroni method.")	,				value: "holm"},
				{ label: qsTr("Multivariate-t"), info: qsTr("Correction that takes into account that test results might be correlated. Best suited for multivariate models.")	,value: "mvt"},
				{ label: "Scheffé",	info: qsTr("Adjusting significance levels in a linear regression, to account for multiple comparisons. This method is considered to be quite conservative.")	,			value: "scheffe"},
				{ label: "Tukey", info: qsTr("Compare all possible pairs of group means. This correction can be used when the groups of the independent variable have an equal sample size and variance.")	,				value: "tukey"},
				{ label: qsTr("None"), info: qsTr("No adjustment is conducted.") ,				value: "none"},
				{ label: "Bonferroni", info: qsTr("This correction is considered conservative. The risk of Type I error is reduced, however, the statistical power decreases as well.")	,			value: "bonferroni"},
				{ label: "Hommel",	info: qsTr("This correction is considered to be more powerful but less conservative than Bonferroni and Holm corrections. Recommended for a small number of tests.")	,			value: "hommel"}
			]
		}

		CustomContrastsTableView
		{
			Layout.columnSpan:	2
			visible:			trendsContrast.checked
			name:				"trendsContrasts"
			source:				"trendsVariables"
			scaleFactor:		trendsSD.value
		}
	}


    Section {
        title: qsTr("Assumption checks")
        visible: !form.useClusterRobust
        enabled: visible
        info: qsTr("Analytical checks use the fitted conditional model without refitting. Optional simulation references condition on fitted random effects and parameters; they are not refitted bootstrap tests.")
        expanded: false
        CheckBox { name: "mmFastAll"; id: mmFastAll; label: qsTr("All applicable diagnostics") }
        CheckBox { name: "mmFastAssumptions"; label: qsTr("Assumption summary"); enabled: !mmFastAll.checked }
        CheckBox { info: qsTr("VIF and generalised VIF describe fixed-effect collinearity. Thresholds are heuristics rather than hypothesis tests."); name: "mmFastVIF"; label: qsTr("Multicollinearity (VIF/GVIF)"); enabled: !mmFastAll.checked }
        CheckBox { info: qsTr("Quantile residuals compare the observed conditional distribution with the fitted family. The reference is descriptive because random effects and parameters are estimated."); name: "mmFastQQ"; label: qsTr("Quantile residual Q-Q plot"); enabled: !mmFastAll.checked }
        CheckBox { visible: false; name: "mmFastPITHist"; label: qsTr("Residual distribution (PIT histogram)"); enabled: !mmFastAll.checked }
        CheckBox { name: "mmFastResidualFitted"; label: qsTr("Residuals vs. fitted (mean specification)"); enabled: !mmFastAll.checked }
        CheckBox { name: "mmFastPredictors"; label: qsTr("Residuals vs. predictors"); enabled: !mmFastAll.checked; info: qsTr("Inspect conditional Pearson residuals for each fitted predictor. Numeric predictors use all-row bin means and a capped scatter plot; factors use medians and interquartile ranges.") }
        CheckBox { name: "mmFastDependence"; id: mmFastDependence09; label: qsTr("Residual dependence"); enabled: !mmFastAll.checked; info: qsTr("Examine correlation among pairs within each grouping factor, optionally with lagged correlations in an explicitly specified observation order. No p-values are computed.") }
        Group {
            visible: mmFastDependence09.checked || mmFastAll.checked; enabled: visible
            DropDown {
                name: "mmFastOrderMode"; id: mmFastOrderMode09; label: qsTr("Observation order"); indexDefaultValue: 0
                values: [ {label: qsTr("Unordered groups only"), value: "none"}, {label: qsTr("Included row order"), value: "row"}, {label: qsTr("Numeric model predictor"), value: "variable"} ]
                info: qsTr("Specify an order only when the design has a meaningful sequence. Lag refers to observation positions, not elapsed time. Groups with tied or invalid ordering values are excluded from lagged calculations.")
            }
            DropDown {
                name: "mmFastOrderVariable"; label: qsTr("Order variable"); source: [{name: "fixedEffects", use: "noInteraction"}]; addEmptyValue: true
                visible: mmFastOrderMode09.currentValue === "variable"; enabled: visible
            }
            IntegerField { name: "mmFastMaxLag"; label: qsTr("Maximum lag"); defaultValue: 10; min: 1; max: 100; visible: mmFastOrderMode09.currentValue !== "none"; enabled: visible }
        }

        CheckBox { name: "mmFastVariance"; label: qsTr("Conditional variance pattern"); enabled: !mmFastAll.checked && family.currentValue !== "bernoulli" }
        CheckBox { visible: false; name: "mmFastDispersion"; label: qsTr("Overall dispersion"); enabled: !mmFastAll.checked && family.currentValue !== "bernoulli" }
        CheckBox { info: qsTr("Working influence is an approximation, not an exact case-deletion refit. Large values call for further examination."); name: "mmFastInfluence"; label: qsTr("Outliers and working influence"); enabled: !mmFastAll.checked }
        CheckBox { info: qsTr("Inspect the distribution of estimated random effects by coefficient. Shrinkage affects their empirical distribution; this is not a formal normality test."); name: "mmFastREQQ"; label: qsTr("Random effects Q-Q plots"); enabled: !mmFastAll.checked }
        CheckBox { name: "mmFastPredictive"; label: qsTr("Predictive distribution"); enabled: !mmFastAll.checked }
        CheckBox { name: "mmFastCalibration"; label: qsTr("Binned residuals"); enabled: !mmFastAll.checked }
        DropDown { visible: false;
            name: "mmFastResidualScale"
            label: qsTr("Residual reference scale")
            indexDefaultValue: 0
            values: [ { label: qsTr("Automatic"), value: "auto" }, { label: qsTr("Uniform PIT"), value: "uniform" }, { label: qsTr("Normal quantile"), value: "normal" } ]
        }
        CheckBox { info: qsTr("Reuse conditional simulations without refitting to add reference distributions. They do not account fully for estimation uncertainty."); name: "mmFastSimulate"; id: mmFastSimulate; label: qsTr("Add conditional simulation references (no refitting)"); checked: false }
        IntegerField { visible: mmFastSimulate.checked; name: "mmFastNSim"; label: qsTr("Simulations"); defaultValue: 100; min: 20; max: 2000; enabled: mmFastSimulate.checked }
        IntegerField { name: "mmFastMaxPoints"; label: qsTr("Maximum displayed points per series"); defaultValue: 4000; min: 100; max: 50000 }
        IntegerField { name: "mmFastSeed"; label: qsTr("Diagnostic seed"); defaultValue: 42; min: 0; max: 2147483647 }
    }
}
