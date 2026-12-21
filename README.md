# Fiscal anticipation and consumption inequality

Code and data for the empirical results in "Fiscal anticipation and consumption inequality"
(Dhamija, Fusari and Tara).

## Requirements

MATLAB, with no toolbox. The scripts also run in GNU Octave. Run them from the repository root.

## The scripts

| Script | Model | Output in `Figures/` |
|---|---|---|
| `slides_bvar.m` | Bayesian VAR: government spending, fiscal news, real GDP, consumption, 1-year Treasury rate, VIX, consumption inequality | `bvar_news.png`, `bvar_surprise.png`, `bvar_main.png` (the two shocks side by side, main variables), `bvar_full.png` (the same, all variables) |
| `slides_favar.m` | The same without the two financial variables, plus FRED-QD factors: as many as it takes for the model to be informationally sufficient at the 10% level | `favar_news.png`, `favar_surprise.png` |
| `slides_regime.m` | The BVAR estimated separately before and since 2020Q2, on 1981Q4-2025Q2 (with `REGIMES = 'rules'`: for the monetary-led and the fiscal-led policy mix, from Markov-switching policy rules) | `1981Q4-2025Q2/regime_dates/regime_news_paper.png`, `regime_surprise_paper.png`, `regime_news.png`, `regime_surprise.png` |
| `robustness.m` | The robustness checks of the appendix: FAVAR, flat prior, other inequality measures, the two halves of the distribution, other cleanings of the news variable, consumption with small durables, a sample that ends in 2008Q4 and the longest sample (to 2025Q2, Covid quarters scaled) | `robustness_favar.png`, `robustness_prior.png`, `robustness_inequality.png`, `robustness_cleaning_previous.png`, `robustness_cleaning_greenbook.png`, `robustness_durables.png`, `robustness_sample_2008.png`, `robustness_sample_long.png` |
| `model_figures.m` | The theoretical model (`Functions/model/tank.mod`, a copy of the model file in `TANK Model/`), solved with Dynare in the monetary-led and in the fiscally-led regime. Needs Dynare on the path | `model_monetary.png`, `model_fiscal.png`, `model_realrate.png`, `model_monetary_full.png`, `model_fiscal_full.png` (other variables, for the appendix) |
| `realrate.m` | The prediction of the model in the data: the BVAR with the Cleveland Fed 10-year real rate in place of the 1-year yield (1982Q1-2019Q4), and the responses of the real rate, of its cumulated value and of inequality to the two shocks | `realrate_data.png` |
| `shocks.m` | No new estimation: the news and the surprise shock of the BVAR over time, with the main fiscal episodes behind the news shock marked (the list of episodes is in the settings) | `shocks.png` |
| `spending_components.m` | Which part of government spending drives the surprise result: the BVAR with total, federal, defence, non-defence or state-and-local spending ordered first, and a BVAR with federal and state-and-local spending as separate variables (three shocks) | `components_inequality.png`, `components_surprise.png`, `components_news.png` |
| `figure_inequality.m` | No model: the inequality series of the paper, with its moving average and the NBER recessions | `inequality_series.png` |
| `figure_news.m` | No model: the fiscal news series, with the NBER recessions | `news_series.png` |

The first two print the median responses with 68% bands, the probability that inequality falls after a
surprise shock, and the informational sufficiency test (Forni and Gambetti, 2014). The random
numbers are seeded.

`slides_regime.m` asks whether the responses depend on the monetary-fiscal policy mix:

- **Regimes.** With `REGIMES = 'rules'` they come from Markov-switching policy rules, as in Davig
  and Leeper (2006, 2011): a rule for the federal funds rate (active when it responds strongly to
  inflation) and a rule for the federal surplus (passive when it rises with debt). The
  monetary-led mix is active monetary with passive fiscal policy; the fiscal-led mix the opposite.
  With `REGIMES = 'dates'` the two regimes are the quarters before and since `REGIME_START`.
- **Estimation.** The VAR is estimated once per regime on the whole sample, each quarter weighted
  by the probability of the regime (floor `FLOOR`, which shrinks a short regime towards the whole
  sample). `METHOD = 'lp'`, with `REGIMES = 'dates'`, uses local projections instead.
- The fiscal-led regime is short and overlaps with the financial crisis and the pandemic, so the
  results are descriptive.

Common features of the two VAR scripts:

- **Sample:** 1981Q4-2019Q4. The data go to 2025Q2; with a sample that includes 2020 the
  volatility of the Covid quarters is scaled as in Lenza and Primiceri (2022).
- **Fiscal news:** the SPF mean forecast of federal spending growth over the next four quarters,
  cleaned of the SPF forecast of GDP growth over the same quarters and of its revision.
- **Identification:** recursive. Surprise shock = innovation to government spending (ordered
  first); news shock = innovation to the news variable (ordered second).
- **Estimation:** four lags, Minnesota prior with overall tightness 0.5, 5,000 draws.
- **Consumption inequality:** standard deviation of log consumption of nondurables and services
  across households, from the Consumer Expenditure Survey (see below).

The settings are at the top of each script, with the choices explained beside them. Results for
settings other than the main ones go to a subfolder of `Figures/` named after them.

| Setting | Main value | Other choices |
|---|---|---|
| `SAMPLE` | 1981Q4-2019Q4 | any sample between 1981Q4 and 2025Q2 |
| `MEASURE` | `'sd'` | `'9010'`, `'9050'`, `'5010'`, `'gini'`, `'gini_log'` |
| `SMALL_DURABLES` | `false` | `true` adds furniture, entertainment equipment and jewellery to consumption |
| `PREVIOUS_QUARTER` | `true` | `false` uses every household with three months in the quarter |
| `TRIMMING` | `'pooled'` | `'quarter'` trims at the percentiles of each quarter |
| `SPENDING`, `NEWS` | `'total'`, `'federal'` | `'federal'`, `'total'` |
| `NEWS_MEASURE` | `'cleaned'` | `'raw'`, `'gdp_forecast'`, `'previous'`, `'greenbook'`, `'revision'`, `'revision_cleaned'` |
| `EXTRAS` | 1-year rate, VIX (BVAR); none (FAVAR) | any column of the data set or FRED-QD series |
| `PRIOR`, `TIGHTNESS`, `LAGS`, `TREND` | Minnesota, 0.5, 4, no trend | see the scripts; `TIGHTNESS = 'optimal'` maximises the marginal likelihood |
| `NF` (FAVAR) | `'auto'` | a number of factors from 0 to 6 |

Two optional environment variables: `SLIDES_FIGURE_DIR` writes the figures to another folder,
and `SLIDES_DRAWS` sets the number of posterior draws for a quick run.

## The data

`Data/dataset.csv` holds every series the two scripts read. It is rebuilt in three steps, each
needed only when its inputs change:

| Step | Script | Does | Writes |
|---|---|---|---|
| 1 | `cex_build_households.m` | Household consumption from the raw survey files, 2006 onwards | `Data/cex/CEX_households_raw.zip` |
| 2 | `cex_inequality.m` | Inequality measures by quarter, seasonally adjusted | `Tables/cex_inequality.csv`, `Figures/cex_inequality.png` |
| 3 | `build_dataset.m` | Joins the macro series, the SPF forecasts and the inequality measures | `Data/dataset.csv` |

Step 1 needs the yearly Interview files of the Bureau of Labor Statistics, which are not in the
repository; its output is, so the step is only for adding years. `Data/README.md` lists the
source files.

## Consumption inequality

`cex_inequality.m` follows Coibion, Gorodnichenko, Kueng and Silvia (2017): monthly household
spending summed to calendar quarters, trimmed at the 1st and 99th percentiles, weighted moments
across the households also observed in the previous quarter, seasonal adjustment with X-11.
Their household file is used to 2010Q4 and the raw survey files from 2011Q1. Two things differ
from their series, and both are fixed in the code:

- **Services are counted once.** In their consumption measure the services items enter twice.
- **The 1996Q1 and 2005Q1 quarters are interpolated.** Household identifiers change in those
  survey redesigns, as in 1982Q1 and 1986Q1, which they interpolate.

The main measure excludes small durables, whose purchases are lumpy and respond to interest
rates through timing; `SMALL_DURABLES = true` includes them.

## Folders

| Folder | Content |
|---|---|
| `Functions/slides/` | functions of the two VAR scripts and of `build_dataset.m` (`sl_*.m`) |
| `Functions/cex/` | functions of the two inequality scripts (`cx_*.m`) |
| `Data/` | source files and `dataset.csv` |
| `Tables/`, `Figures/` | output |
| `CGSS17/` | replication package of Coibion et al. (2017) |
| `Slides/` | the slides and their figures, made with an earlier version of the code |
