# Data

`dataset.csv` is the quarterly data set for `slides_bvar.m` and `slides_favar.m`, from 1980Q1.
It is written by `build_dataset.m` from the source files below; the header of that script lists
every column, its definition and its source. Rerun it after updating a source file.

## Source files

| File | Content | Origin |
|---|---|---|
| `FRED-QD_2026-11.csv` | FRED-QD, November 2026 vintage (to 2026Q3): national accounts, interest rates, prices, sentiment; also the source of the factors | St. Louis Fed |
| `bea_table_1_1_3_real_gdp_quantity_indexes.csv` | NIPA Table 1.1.3: real GDP and components, quantity indexes | BEA interactive tables |
| `bea_table_3_2_federal_government_accounts.csv` | NIPA Table 3.2: federal receipts, expenditures, net lending | BEA interactive tables |
| `CSCICP03USM665S.csv` | OECD consumer confidence, quarterly; ends 2023Q4 | FRED |
| `csv/spf_mean_rfedgov_growth.csv`, `csv/spf_mean_rgdp_growth.csv` | SPF mean forecasts of federal spending growth and GDP growth | Philadelphia Fed (CSV copies of `spreadsheets/SPF_Mean_*.xlsx`) |
| `csv/spf_mean_rfedgov_level.csv`, `csv/spf_mean_rslgov_level.csv` | SPF mean level forecasts of federal and of state and local spending, used for the forecast of total government spending | Philadelphia Fed (CSV copies of `spreadsheets/SPF_Mean_*_Level.xlsx`) |
| `csv/greenbook_grgdp.csv` | Greenbook forecasts of GDP growth | sheet of `spreadsheets/GBweb_Row_Format.xlsx` |
| `csv/greenbook_grgovf.csv` | Greenbook forecasts of real federal spending growth | sheet `gRGOVF` of `spreadsheets/GBweb_Row_Format.xlsx` |
| `csv/cgks_inequality_published.csv` | published inequality series of Coibion et al. (2017), for comparison | their replication package, `CGSS17/` |
| `cex/CGK_Expenditures.zip` | household file of Coibion et al. (2017), to 2011 | their replication package |
| `cex/CEX_households_raw.zip` | household consumption from the raw survey files, 2006 onwards | `cex_build_households.m` |
| `cex/ucc_consumption_map.csv`, `cex/cpi_all_items.csv` | expenditure codes that make up consumption; consumer price index | inputs of `cex_build_households.m` |

`spreadsheets/` holds the original Excel files of which `csv/` has copies. MATLAB reads the
CSV copies; if an original is updated, export it again.

## Things to know

- **Government spending.** `GOV_TOTAL` is total government consumption and investment
  (`GCEC1`); `GOV_FEDERAL` is the federal part.
- **Federal balance.** `SUR` is net federal lending or borrowing (Table 3.2, line 49) as a
  percent of nominal GDP.
- **Inequality.** The columns `SD`, `P9010`, `P9050`, `P5010`, `GINI` and `GINILN` come from
  `Tables/cex_inequality.csv`; the suffixes `_nodur`, `_np` and `_tq` are explained in
  `cex_inequality.m`. They end in 2025Q2: interviews were suspended in late 2025.
- **Survey changes.** From 2023Q2 dining out is asked in one question that includes alcohol, and
  from 2024Q2 food at home is no longer collected and is approximated from grocery purchases.
  A sample that ends in 2023Q1 avoids both.
