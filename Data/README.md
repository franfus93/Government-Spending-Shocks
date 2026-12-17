# Data

`dataset.csv` is the quarterly data set for the VAR scripts, 1980Q1 to 2026Q3. It is written by
`build_dataset.m` from the source files below; the header of that script lists every column,
its definition and its source. Rerun it after updating a source file.

## Source files

| File | Content | Origin |
|---|---|---|
| `FRED-QD_2026-11.csv` | FRED-QD, November 2026 vintage (to 2026Q3): national accounts, interest rates, prices, sentiment | St. Louis Fed |
| `bea_table_1_1_3_real_gdp_quantity_indexes.csv` | NIPA Table 1.1.3: real GDP and components, quantity indexes | BEA interactive tables |
| `bea_table_3_2_federal_government_accounts.csv` | NIPA Table 3.2: federal receipts, expenditures, net lending | BEA interactive tables |
| `CSCICP03USM665S.csv` | OECD consumer confidence, quarterly; ends 2023Q4 | FRED |
| `REAINTRATREARAT10Y_monthly.csv`, `REAINTRATREARAT1YE_monthly.csv` | Cleveland Fed 10-year and 1-year real rates, monthly | FRED |
| `FRED-MD.csv`, `FRED-MD_tcodes.csv` | FRED-MD and its transformation codes (specification checks; consumer price index) | St. Louis Fed |
| `bos/bos_dif.csv` | Philadelphia Fed Business Outlook Survey | Philadelphia Fed |
| `csv/spf_mean_rfedgov_growth.csv`, `csv/spf_mean_rgdp_growth.csv` | SPF mean forecasts of federal spending growth and GDP growth | Philadelphia Fed (CSV copies of `spreadsheets/SPF_Mean_*.xlsx`) |
| `csv/spf_mean_rfedgov_level.csv`, `csv/spf_mean_rslgov_level.csv` | SPF mean level forecasts of federal and of state and local spending, used for the forecast of total government spending | Philadelphia Fed (CSV copies of `spreadsheets/SPF_Mean_*_Level.xlsx`) |
| `csv/spf_median_cpi_level.csv`, `csv/spf_median_tbill_level.csv` | SPF median forecasts of inflation and the Treasury bill rate | CSV copies of `spreadsheets/SPF_Median_*.xlsx` |
| `csv/greenbook_grgdp.csv`, `csv/greenbook_gpgdp.csv`, `csv/greenbook_unemp.csv` | Greenbook forecasts | sheets of `spreadsheets/GBweb_Row_Format.xlsx` |
| `csv/realtime_ipt.csv`, `csv/realtime_cum.csv` | real-time industrial production and capacity utilisation | `spreadsheets/iptMvMd.xlsx` (trimmed), `spreadsheets/cumMvMd.xlsx` |
| `csv/cgks_inequality_published.csv` | published inequality series of Coibion et al. (2017) | their replication package, `CGSS17/` |
| `cex/` | inputs of `cex_inequality.m` and `cex_build_households.m` | see the headers of those scripts |

`spreadsheets/` holds the original Excel files of which `csv/` has copies. MATLAB reads the
CSV copies; if an original is updated, export it again.

## Earlier data set, kept for the scripts that still read it

| File | Used by |
|---|---|
| `data.xlsx` and its copy `csv/data.csv` | the VAR scripts through `sl_load_data.m` (sample to 2019Q4), and the older `main_var.m`, `main_favar.m` |
| `FRED-QD.csv` (to 2019Q4) | the same scripts, for consumption and the FAVAR factors |

## Things to know

- **Consumer confidence in `data.xlsx` is mis-dated.** The column `CSCICP03USM665S` holds
  MONTHLY values of the indicator for October 1981 to June 1994, one per quarterly row, so
  the row for 1981Q4 is October 1981, 1982Q1 is November 1981, and so on. Evidence: against
  monthly Michigan sentiment taken month by month from October 1981 the correlation is 0.987,
  against the quarterly series 0.41. The column `UNRATE` has the same problem (correlation
  1.0000 with the monthly unemployment rate taken month by month from October 1981). The
  interest rates, the price index and the national accounts are dated correctly.
  `dataset.csv` carries the correctly dated OECD indicator (`CSCICP03USM665S`, ends 2023Q4),
  Michigan sentiment (`UMCSENT`, which it follows with correlation 0.998), and the mis-dated
  column as `CONF_data`, kept only to reproduce the slides.
- **Government spending.** `FEDGOV` in `data.xlsx` is total government consumption and
  investment (`GCEC1`), not federal. `dataset.csv` has both, as `GOV_TOTAL` and `GOV_FEDERAL`.
- **Federal balance.** `SUR` is net federal lending or borrowing (Table 3.2, line 49) as a
  percent of nominal GDP; it reproduces the series of `data.xlsx` (correlation 0.99998).
- **Revisions.** The national accounts in `dataset.csv` are a later vintage than those in
  `data.xlsx`, so GDP, consumption and government spending differ slightly on 1981-2019.
