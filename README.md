# Fiscal anticipation and consumption inequality

Code and data for the empirical results in "Fiscal anticipation and consumption inequality"
(Dhamija, Fusari and Tara). This file explains how to reproduce every figure and number in the
current slides (`Slides/slides.tex`).

## Requirements

Python 3 with `numpy`, `pandas`, `scipy`, `matplotlib` and `openpyxl`. Run all scripts from the
repository root:

```
python slides_bvar.py
python slides_favar.py
python slides_model.py
```

Each script writes its figures to `Slides/Figures Slides/` and prints the numbers quoted in the
slides (median responses, 68% bands and posterior probabilities). The draws are seeded, so the
output is reproducible.

To compile the slides: `cd Slides && pdflatex slides.tex` (twice).

## The three scripts behind the slides

| Script | What it does |
|---|---|
| `slides_bvar.py` | Baseline Bayesian VAR, 1981Q4-2019Q4: four lags, Minnesota prior, 5,000 draws, recursive identification of surprise and news shocks. |
| `slides_favar.py` | The same VAR without the 10-year Treasury rate, augmented with three FRED-QD factors. Needs `test_macro_orthogonality.py` in the same folder for the factor extraction. |
| `slides_model.py` | The three model figures (monetary-led regime). |

The news variable is the SPF mean forecast of federal spending growth over the next four
quarters, cleaned of the SPF GDP growth forecast and its revision. The cleaning is done in
`load_data()` of the two VAR scripts.

## Slide by slide

| Slide | Figure file | Script |
|---|---|---|
| The identified shocks | `bvar_shock_surprise.png`, `bvar_shock_news.png` | `slides_bvar.py` |
| A surprise shock reduces consumption inequality | `bvar_surprise_inequality.png` | `slides_bvar.py` |
| A news shock increases consumption inequality | `bvar_news_inequality.png` | `slides_bvar.py` |
| Model: aggregate responses | `model_aggregate.png` | `slides_model.py` |
| Model: consumption inequality | `model_inequality.png` | `slides_model.py` |
| A sufficient statistic: the cumulative real rate | `model_real_rate.png` | `slides_model.py` |
| Back to the data: real rates after a news shock | `bvar_news_realrate.png` | `slides_bvar.py` |
| Appendix: all responses, news and surprise | `bvar_news_full.png`, `bvar_surprise_full.png` | `slides_bvar.py` |
| Appendix: alternative inequality measures | `bvar_news_inequality_measures.png` | `slides_bvar.py` |
| Appendix: forecast revision as the news variable | `bvar_n_news_inequality.png` | `slides_bvar.py` |
| Appendix: growth forecast inside the VAR | `bvar_internal_news.png` | `slides_bvar.py` |
| Appendix: cleaning with the Fed staff forecast | `bvar_greenbook_news.png`, `bvar_greenbook_news_full.png` | `slides_bvar.py` |
| Appendix: cleaning with the previous SPF round | `bvar_prevspf_news.png`, `bvar_prevspf_news_full.png` | `slides_bvar.py` |
| Appendix: FAVAR | `favar_surprise_inequality.png`, `favar_news_inequality.png`, `favar_news_realrate.png`, `favar_news_full.png`, `favar_surprise_full.png` | `slides_favar.py` |

The fiscally-led regime figure in the appendix (`fig6_regimeF_ineq.jpg`) is the original model
output and is not regenerated here.

## Statements in the slides that come from other scripts

| Statement | Script | Output |
|---|---|---|
| Informational sufficiency: the shocks are not predicted by FRED-QD factors | `gdp_only_romer_romer.py` | `Tables/` |
| Real rates: "similar with the fed funds rate less year-on-year PCE inflation" | `real_rate_ffr_inflation.py` | `Tables/real_rate_ffr_inflation.csv` |
| Real rates measured in the last month of each quarter | `real_rate_monthly_timing.py` | `Tables/real_rate_monthly_timing.csv` |
| 1-year and 10-year real rates, model against data | `real_rate_term_structure.py`, `model_long_rate.py` | `Tables/real_rate_term_structure.csv` |

## Data

| File | Source |
|---|---|
| `Data/data.xlsx` | Main data set: macro variables, SPF spending forecasts, CEX-based inequality measures |
| `Data/FRED-QD.csv` | FRED-QD (consumption of nondurables and services, prices, factors) |
| `Data/SPF_Mean_RGDP_Growth.xlsx` | Survey of Professional Forecasters, mean real GDP growth forecasts |
| `Data/greenbook/GBweb_Row_Format.xlsx` | Philadelphia Fed Greenbook data set |
| `Data/REAINTRATREARAT10Y_monthly.csv`, `Data/REAINTRATREARAT1YE_monthly.csv` | Cleveland Fed 10-year and 1-year real interest rates, monthly (FRED) |
| `Data/realtime/` | Philadelphia Fed real-time data (industrial production, capacity utilisation) |
| `Data/FRED-MD.csv`, `Data/FRED-MD_tcodes.csv` | FRED-MD and its transformation codes |
| `Data/bos/bos_dif.csv` | Philadelphia Fed Business Outlook Survey |

## What is not reproduced here

- **The model simulations.** The Dynare code is not in this repository. The three model figures
  are drawn from `Tables/model_regimeM_*.csv`, whose values were recovered from the original
  model figures. Replace those files with the simulated responses to redraw the figures exactly.
- **The statement that the cumulative real rate accounts for about 93% of the impact response
  of inequality** comes from the model simulations and is not computed by any script here.

## Other scripts

The remaining Python scripts in the root are the specification checks run while choosing the
baseline: alternative cleanings of the news variable (lagged forecasts, nowcast, industrial
production, FRED-MD indicators and factors, Business Outlook Survey, Greenbook variants), sample
splits, alternative consumption and real-rate measures. Each writes a table to `Tables/` and
figures to `Figures/`, and has a short description at the top of the file. They are not needed to
reproduce the slides.

The MATLAB files (`main_var.m`, `main_favar.m`, `run_all.m`, `Functions/`) are the earlier
implementation.

`Slides/` also contains the speaking track for the presentation (`speaking_track.md`, `.docx`,
`.pdf`).
