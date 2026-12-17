# Fiscal anticipation and consumption inequality

Code and data for the empirical results in "Fiscal anticipation and consumption inequality"
(Dhamija, Fusari and Tara). This file explains how to reproduce every figure and number in the
current slides (`Slides/slides.tex`).

## Requirements

MATLAB, with no toolbox. The scripts also run in GNU Octave. Run them from the repository root:

```
>> slides_bvar
>> slides_favar
>> slides_model
```

Each script writes its figures to `Slides/Figures Slides/` and prints the numbers quoted in the
slides (median responses, 68% bands and posterior probabilities). The random numbers are seeded.

Two optional environment variables: `SLIDES_FIGURE_DIR` writes the figures to another folder,
and `SLIDES_DRAWS` sets the number of posterior draws (default 5,000) for a quick run.

To compile the slides: `cd Slides && pdflatex slides.tex` (twice).

## The three scripts behind the slides

| Script | What it does |
|---|---|
| `slides_bvar.m` | Baseline Bayesian VAR, 1981Q4-2019Q4: four lags, Minnesota prior, 5,000 draws, recursive identification of surprise and news shocks. Also the robustness checks, the shock series, the informational sufficiency test and the real-rate results. |
| `slides_favar.m` | The VAR with the federal funds rate, the federal surplus and the Baa spread, augmented with FRED-QD factors. With `NF = 'auto'` factors are added one at a time until the model is informationally sufficient. |
| `slides_model.m` | The three model figures (monetary-led regime). |

The functions they use are in `Functions/slides/` (all named `sl_*.m`):

| Function | Role |
|---|---|
| `sl_load_data` | Reads the data, builds consumption, the GDP growth forecasts and the real rates, and cleans the news variable |
| `sl_greenbook_gdp` | Greenbook GDP growth forecast made before each survey round |
| `sl_factors` | FRED-QD factors (EM principal components, Bai-Ng criterion) |
| `sl_posterior`, `sl_minnesota_irf`, `sl_irfs` | Minnesota-prior posterior and draws of the impulse responses |
| `sl_shock_series`, `sl_sufficiency` | Shock series at the posterior mean; informational sufficiency test |
| `sl_figure`, `sl_shock_figure`, `sl_legend` | Figures |
| `sl_report`, `sl_pctile`, `sl_fcdf`, `sl_read_csv` and the rest | Printing, percentiles, F distribution, file reading |

The news variable is the SPF mean forecast of federal spending growth over the next four
quarters, cleaned of the SPF GDP growth forecast and its revision (`sl_load_data`).

**How the MATLAB code was checked.** It was run in GNU Octave 8.4 and compared with the
earlier Python scripts that produced the current slide figures (since removed from the
repository; they remain in the git history). Everything that does not depend on random draws
matched exactly: the cleaning regressions, the shock values at the marked episodes and the
sufficiency test. The posterior medians, bands and probabilities agreed to within simulation
noise (about 0.01). It has not been run in MATLAB itself, and the figures were rendered with
Octave only, so check their appearance the first time you run it in MATLAB. The figures
currently in `Slides/Figures Slides/` are still the ones drawn by those earlier scripts; running
the MATLAB scripts overwrites them.

## Slide by slide

| Slide | Figure file | Script |
|---|---|---|
| The identified shocks | `bvar_shock_surprise.png`, `bvar_shock_news.png` | `slides_bvar.m` |
| A surprise shock reduces consumption inequality | `bvar_surprise_inequality.png` | `slides_bvar.m` |
| A news shock increases consumption inequality | `bvar_news_inequality.png` | `slides_bvar.m` |
| Model: aggregate responses | `model_aggregate.png` | `slides_model.m` |
| Model: consumption inequality | `model_inequality.png` | `slides_model.m` |
| A sufficient statistic: the cumulative real rate | `model_real_rate.png` | `slides_model.m` |
| Back to the data: real rates after a news shock | `bvar_news_realrate.png` | `slides_bvar.m` |
| Appendix: all responses, news and surprise | `bvar_news_full.png`, `bvar_surprise_full.png` | `slides_bvar.m` |
| Appendix: alternative inequality measures | `bvar_news_inequality_measures.png` | `slides_bvar.m` |
| Appendix: forecast revision as the news variable | `bvar_n_news_inequality.png` | `slides_bvar.m` |
| Appendix: growth forecast inside the VAR | `bvar_internal_news.png` | `slides_bvar.m` |
| Appendix: cleaning with the Fed staff forecast | `bvar_greenbook_news.png`, `bvar_greenbook_news_full.png` | `slides_bvar.m` |
| Appendix: cleaning with the previous SPF round | `bvar_prevspf_news.png`, `bvar_prevspf_news_full.png` | `slides_bvar.m` |
| Appendix: FAVAR | `favar_surprise_inequality.png`, `favar_news_inequality.png`, `favar_news_realrate.png`, `favar_news_full.png`, `favar_surprise_full.png` | `slides_favar.m` |

The fiscally-led regime figure in the appendix (`fig6_regimeF_ineq.jpg`) is the original model
output and is not regenerated here.

## Statements in the slides that are not figures

| Statement | Where |
|---|---|
| Informational sufficiency: the shocks are not predicted by FRED-QD factors | `slides_bvar.m`, section 8; `slides_favar.m`, section 4 |
| Real rates: "similar with the fed funds rate less year-on-year PCE inflation" | `slides_bvar.m`, section 9 |
| Real rates measured in the last month of each quarter | `sl_load_data.m` |

## Data

`Data/README.md` lists every file in the data folder, its content and its origin.

- **`Data/dataset.csv`** is one quarterly data set, 1980Q1 to 2026Q3, with all the series the
  VAR needs: government spending (total and federal), GDP, consumption, the federal balance,
  interest rates, confidence, the SPF and Greenbook forecasts, real rates, and both sets of
  inequality series. `build_dataset.m` writes it from the source files and prints a comparison
  with the earlier data file.
- **Main scripts and full scripts.** `slides_bvar.m` and `slides_favar.m` estimate the model
  under the main cleaning only and write two figures each, one for the news shock and one for
  the surprise shock (all variables), and print the main numbers and the sufficiency test.
  `slides_bvar_all.m` and `slides_favar_all.m` are the earlier, full versions: they also
  produce the robustness checks, the real-rate and shock-series figures and the other
  figures of the slides. All four have the same settings at the top.
- **Services counted once.** In the household file of Coibion et al. (2017) consumption is
  nondurables plus services plus small durables, where their "nondurables" already contains
  the services items, so services enter twice. The VAR scripts now use the measure with
  services counted once. `cex_inequality.m` builds both (columns ending in `_s1` count services
  once; the columns without it are the authors' measure, used for the comparison with their
  published series), and `slides_bvar.m` has a line `SERVICES_ONCE = true;` to go back.
- **Survey-redesign quarters.** In 1996Q1 and 2005Q1 the survey changed its sample and household
  identifiers, so only a fraction of households can be matched to the previous quarter (899 of
  4,262 and 1,505 of 5,909). The authors' code corrects the same problem in 1982Q1 and 1986Q1
  by interpolation but not in these two quarters; 2005Q1 shows a one-quarter spike in
  inequality. `slides_bvar.m` has a line `REDESIGN_FIX = false;`: with `true` it uses series
  in which 1996Q1 and 2005Q1 are interpolated too (columns ending in `_rd`).
- **Consumption without small durables.** `slides_bvar.m` has a line `SMALL_DURABLES = true;`.
  With `false`, the inequality series are those of consumption without furniture and household
  equipment, entertainment equipment and jewellery (columns ending in `_nodur` in
  `Tables/cex_inequality.csv`, built by `cex_inequality.m`), and the results go to a subfolder
  named `no_durables`.
- **Inequality series of the slides.** The slides use the series of Mangiante and Meichtry (those in
  `Data/data.xlsx`, to 2019Q4), who follow Coibion et al. `cex_inequality.m` reproduces them from the
  household files (columns `_mm`; correlation 0.993 for the standard deviation, no gap in the level).
  Four differences from the measure of Coibion et al. account for the gap between the two: trimming
  limits taken over the whole pooled sample; food at home scaled up by 13 percent from 1988 to 2007Q1;
  spending reported in interviews from April 2010 to the end of the Coibion et al. household file
  counted twice; services items whose code was introduced after 2010 left out. The third lowers measured
  inequality in 2010Q2-Q4 and the fourth raises it from 2013Q2.
  In `slides_bvar.m` and `slides_favar.m`, `SLIDES_INEQUALITY = true` uses their series, continued after
  2019Q4 with the reproduction; `SLIDES_INEQUALITY = 'replica'` uses the reproduction for the whole
  sample. Figures go to the subfolders `slides_inequality` and `slides_inequality_replica`. With
  `EXTRAS = {'SUR', 'FED_FUNDS', 'AAAFFM'}` and `TIGHTNESS = 0.2` the responses are close to those of
  the slides.
- **Households used and trimming.** Two settings in `slides_bvar.m` and `slides_favar.m`, for the rebuilt
  series (`SLIDES_INEQUALITY = false`). `PREVIOUS_QUARTER = false` uses every household with three months
  in the quarter, not only those also observed in the previous quarter as in Coibion et al.; the breaks in
  household identifiers then do not matter. `TRIMMING = 'quarter'` trims consumption to the 1st and 99th
  percentiles of each quarter instead of limits fixed in real terms. Figures go to the subfolders
  `all_households` and `trim_by_quarter`.
- **Inequality measure.** `MEASURE` in `slides_bvar.m` and `slides_favar.m` chooses the measure in the model:
  `'sd'` (main), `'9010'`, `'9050'`, `'5010'`, `'gini'` (Gini of consumption) or `'gini_log'` (Gini of log
  consumption, the "Gini" in the series of Mangiante and Meichtry). Their series have no Gini of consumption:
  with `SLIDES_INEQUALITY = true`, `'gini'` uses that of the reproduction. Figures for a measure other than
  `'sd'` go to a subfolder `measure_<name>`.
- **Estimation settings.** `slides_bvar.m` and `slides_favar.m` have three lines: `PRIOR`
  (`'minnesota'`, `'minnesota_soc'`, `'minnesota_soc_dio'` or `'flat'`), `TIGHTNESS` (a number, 0.2
  in the main results, or `'optimal'` to choose it by the marginal likelihood) and `LAGS`. The
  priors are described in `Functions/slides/sl_posterior.m`. Results for settings other than the
  main ones go to a subfolder named after them.
- **Linear trend.** `slides_bvar.m` has a line `TREND = false;`. With `true`, a linear time
  trend enters every equation of the VAR (diffuse prior on its coefficient, as for the
  intercept), and the results go to a subfolder named `trend`.
- **Variables of the BVAR and FAVAR.** `slides_bvar.m` and `slides_favar.m` have two more lines at the top: `SPENDING`
  (`'total'` government spending, as in the slides, or `'federal'`) and `EXTRAS`, the list of
  variables between consumption and inequality. The comment beside it lists the available
  ones. Any other name is looked up in the FRED-QD file, so every FRED-QD series can be
  used. The real-rate sections replace the bond yield in that list with the real rate.
- **Choice of news variable.** `slides_bvar.m` and `slides_favar.m` have a line
  `NEWS_MEASURE = 'cleaned';`. The alternatives are the unadjusted forecast (`'raw'`), three
  other cleanings (`'gdp_forecast'`, `'previous'`, `'greenbook'`) and the forecast revision
  with or without cleaning (`'revision'`, `'revision_cleaned'`). They are built in
  `Functions/slides/sl_news_measure.m`; results for a choice other than the main one go to a
  subfolder named after it.
- **News about total spending.** The line `NEWS = 'federal';` in the same two scripts chooses
  the SPF forecast behind the news variable. With `'total'` it is the forecast of total
  government spending, built in `build_dataset.m` from the SPF level forecasts of federal and
  of state and local spending.
- **The confidence variable of the slides is mis-dated** in `Data/data.xlsx` (monthly values
  in quarterly rows; see `Data/README.md`). With `INEQUALITY = 'cex'`, `CONF` is Michigan
  sentiment and `CCI` the OECD indicator, both correctly dated.
- **`slides_bvar.m` and `slides_favar.m` read it** when `INEQUALITY = 'cex'`, on the sample set
  by the line `SAMPLE = [1981 4; 2025 2];` at the top of each script (first and last quarter).
  The confidence variable is then Michigan sentiment, and when the sample includes 2020 the
  volatility of the Covid quarters is scaled (Lenza and Primiceri, 2022; `sl_covid_scale.m`,
  switched off with `cfg.covid = false` in `sl_config.m`). Results for a sample other than
  1981Q4-2019Q4 go to a subfolder named after the sample. The Greenbook robustness check is
  skipped when the sample goes beyond 2019, where the Greenbook data end.
- **With `INEQUALITY = 'data'`** these two scripts use the data set of the slides
  (`Data/data.xlsx` and the 2019 vintage of FRED-QD, 1981Q4-2019Q4) and ignore `SAMPLE`.
  The other VAR scripts (`checks_*.m`, `counterfactual_monetary.m`, `regime_zlb.m`) always
  use that data set, with the inequality series chosen by `INEQUALITY`.

## What is not reproduced here

- **The model simulations.** The Dynare code is not in this repository. The three model figures
  are drawn from `Tables/model_regimeM_*.csv`, whose values were recovered from the original
  model figures. Replace those files with the simulated responses to redraw the figures exactly.
- **The statement that the cumulative real rate accounts for about 93% of the impact response
  of inequality** comes from the model simulations and is not computed by any script here.

## Other code in the repository

- **Specification checks.** Three scripts rerun the checks made around the current baseline.
  Each has one section per check, runs both the BVAR and the FAVAR where the check does, and
  writes its tables to `Tables/` and its figures to `Figures/`.

  | Script | Checks |
  |---|---|
  | `checks_cleaning_forecasts.m` | News variable cleaned with the SPF nowcast, the Greenbook forecasts (GDP only and the full Romer-Romer set), real-time industrial production, the Business Outlook Survey, its own lags; the revision n cleaned in the same way as F |
  | `checks_cleaning_indicators.m` | News variable cleaned with FRED-MD indicators and factors, indicators selected by BIC and LASSO, the search over combinations, real-time capacity utilisation and unemployment, slack and outlook measures |
  | `checks_real_rate.m` | Real-rate measures after a news shock: Cleveland Fed rates at different maturities and within-quarter timing, fed funds rate less inflation, and the comparison with the model |

  `counterfactual_monetary.m` recomputes the responses to the news shock with the policy rate
  held fixed by offsetting monetary policy shocks (Sims and Zha, 2006), for the BVAR, the FAVAR
  and a version with the real rate. Its table and figures in `Tables/` and `Figures/`
  (`counterfactual_monetary*`) were produced with Octave.

  `regime_zlb.m` runs local projections on the news shock interacted with a zero-lower-bound
  indicator (2009Q1 to 2015Q4), and re-estimates the BVAR and FAVAR on the sample ending in
  2008Q4. Its tables and figure (`regime_zlb*`) were produced with Octave.

  Their helper functions are in `Functions/slides/` (`sl_check_*`, `sl_clean`, `sl_write_table`,
  `sl_fc_*`, `sl_md_*`, `sl_rr_*`). Set the environment variable `CHECKS_OUT_DIR` to write the
  output somewhere else and `SLIDES_DRAWS` for a quick run. In Octave the regressions, selected
  variables and correlations matched the existing tables exactly and the posterior numbers to
  within simulation noise; the scripts have not been run in MATLAB. The files now in `Tables/`
  and `Figures/` are still the earlier output. `Tables/` and `Figures/` also hold output of
  older checks, made for previous specifications, for which there is no code here; those
  scripts were in Python and remain in the git history.
- **Inequality measures.** Two scripts, with functions in `Functions/cex/`, build the
  consumption inequality measures from household data, following the do-files of Coibion,
  Gorodnichenko, Kueng and Silvia (2017) in `CGSS17/`.

  | Script | What it does |
  |---|---|
  | `cex_inequality.m` | Standard deviation, percentile gaps and Gini of household consumption by quarter, seasonally adjusted, 1980Q1 to 2025Q2. Uses the authors' household file to 2010Q4 and the households built from the raw survey from 2011Q1. Runs from the zipped inputs in `Data/cex/`. |
  | `cex_build_households.m` | Builds household consumption for 2006 onwards from the yearly Interview files of the Bureau of Labor Statistics (not in the repository; see the script header). Only needed to add years. |

  How it was checked (GNU Octave; not run in MATLAB):
  - 1980-2008 against the authors' published series: annual averages correlate above 0.999;
    quarter by quarter 0.997 to 0.999 (0.995 to 0.997 for quarterly changes). The seasonal
    adjustment is an additive X-11 written in `cx_x11.m`, the method their X-12 run applies;
    the small remaining gap is in its details.
  - 2007Q2-2010Q4, raw survey files against the authors' household file, before seasonal
    adjustment: correlation 0.9997 for the standard deviation and the Gini, 0.998 for the
    90-10 gap, with the same number of households.

  Things to know:
  - The authors' consumption measure gives services a weight of two (their "nondurables"
    already contains the services items). Both versions are built; the VAR scripts use the
    one with services counted once. `Data/cex/ucc_consumption_map.csv` lists the codes.
  - Two changes in the survey affect the last years: from 2023Q2 dining out is asked in a
    single question and reported spending on it is markedly higher; from 2024Q2 food at home
    is no longer collected and is approximated from total grocery purchases.
  - The series stop in 2025Q2: interviews were suspended in late 2025 and the following
    quarters have too few households.
  - Spending is deflated with the seasonally adjusted all-items CPI from FRED-MD (the authors
    use the unadjusted index); October 2025, not published, is interpolated.
  - The series in `Data/data.xlsx` used by the VAR scripts are a different construction and
    are not replaced by these.
- **Choosing the inequality series.** Each VAR script (`slides_bvar.m`, `slides_favar.m`, the
  `checks_*.m` scripts, `counterfactual_monetary.m`, `regime_zlb.m`) has a line near the top,
  `INEQUALITY = 'cex';`. With `'cex'`, the default, it uses the series rebuilt by
  `cex_inequality.m`; with `'data'`, the series in `Data/data.xlsx`, which are the ones behind
  the figures in the slides. With `'cex'`, figures and tables go to a subfolder named `cex`,
  so the slide figures are not overwritten. The two Gini series are different measures (see
  `Functions/slides/sl_inequality_source.m`).
- **Figures on screen.** Every script shows its figures in windows as it runs, each named
  after the file it is saved to, and leaves them open. To save the files without opening
  windows, set `tf = false` in `Functions/slides/sl_show_figures.m`, or for one session
  `setenv('SLIDES_SHOW_FIGURES', '0')`.
- **Search over specifications with federal spending.** `sufficiency_search.m` keeps federal
  spending, the news variable, GDP, consumption and inequality, adds every subset of two to
  five variables from a list of 15, and for each runs the Forni-Gambetti test (three
  inequality measures, 168 tests) and computes the responses at the posterior mean: of
  consumption and inequality to news, and of inequality to a surprise shock. It writes
  `Tables/cex/sufficiency_search.csv` and then estimates in full the specifications listed
  in `CHOSEN`. It has a `SAMPLE` line like `slides_bvar.m`. Any specification can be run in
  `slides_bvar.m` by setting `SPENDING = 'federal'` and `EXTRAS` to its list of variables.
- **Earlier MATLAB code.** `main_var.m`, `main_favar.m`, `run_all.m` and the files directly in
  `Functions/` implement the previous specification (Jeffreys prior, a different variable set)
  and produce the figures of the August 2026 draft of the paper, not the current slides.

## A note on the factors

`sl_factors.m` follows `Functions/get_factors.m` exactly, including how it lines up dates: the
factor rows kept are the FRED-QD quarters 1981Q3 to 2019Q3, which are then matched with the VAR
sample 1981Q4 to 2019Q4. The factors therefore enter the FAVAR and the sufficiency test one
quarter earlier than their FRED-QD date. This is inherited from the original code and has been
kept so that the results match the slides.

`Slides/` also contains the speaking track for the presentation (`speaking_track.md`, `.docx`,
`.pdf`).
