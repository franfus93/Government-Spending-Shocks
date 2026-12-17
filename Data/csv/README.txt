CSV copies of the spreadsheet inputs, read by the MATLAB slide scripts (Functions/slides/sl_load_data.m).
They hold the same numbers as the original files; if an original is updated, export it again.

  data.csv                  Data/data.xlsx, sheet "Import". TIME is replaced by YEAR and QUARTER.
  spf_mean_rgdp_growth.csv  Data/SPF_Mean_RGDP_Growth.xlsx
  greenbook_grgdp.csv       Data/greenbook/GBweb_Row_Format.xlsx, sheet "gRGDP"

The other inputs are already CSV files and are read from Data/ directly:
  FRED-QD.csv, REAINTRATREARAT10Y_monthly.csv, REAINTRATREARAT1YE_monthly.csv
