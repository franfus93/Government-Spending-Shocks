CSV copies of the spreadsheet inputs, read by the MATLAB slide scripts (Functions/slides/sl_load_data.m).
They hold the same numbers as the original files; if an original is updated, export it again.

  data.csv                  Data/data.xlsx, sheet "Import". TIME is replaced by YEAR and QUARTER.
  spf_mean_rgdp_growth.csv  Data/SPF_Mean_RGDP_Growth.xlsx
  greenbook_grgdp.csv       Data/greenbook/GBweb_Row_Format.xlsx, sheet "gRGDP"

Read by the specification checks (checks_*.m):
  greenbook_gpgdp.csv         Data/greenbook/GBweb_Row_Format.xlsx, sheet "gPGDP"
  greenbook_unemp.csv         Data/greenbook/GBweb_Row_Format.xlsx, sheet "UNEMP"
  realtime_ipt.csv            Data/realtime/iptMvMd.xlsx, rows 1979:01 to 2019:12, vintages of the first
                              and second month of each quarter, 1981 to 2019
  realtime_cum.csv            Data/realtime/cumMvMd.xlsx
  spf_median_tbill_level.csv  Data/SPF_Median_TBILL_Level.xlsx
  spf_median_cpi_level.csv    Data/SPF_Median_CPI_Level.xlsx

The other inputs are already CSV files and are read from Data/ directly:
  FRED-QD.csv, REAINTRATREARAT10Y_monthly.csv, REAINTRATREARAT1YE_monthly.csv

Read by cex_inequality.m:
  cgks_inequality_published.csv  four series from CGSS17/.../workfiles/all_CEX_data_short.dta (Coibion et al., 2017)
