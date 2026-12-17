clear all
set more off

 
local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"
	

import excel Trend_inflation_shocks_CG.xlsx , ///
	sheet(Sheet1) cellrange(A1) firstrow clear
	
notes: "step102 - import trend inflation shocks"

compress

* label var pi_target_CG "Inflation target: Coibion and Gorodnichenko (AER 2011)"
label var PI_STAR_IRL_BACK "Inflation target: Ireland"
label var PI_TARGET "Inflation target: Cogley, Primiceri and Sargent (AEJ-Macro)"
label var pi_trend_cg "Inflation target: Coibion and Gorodnichenko (AER 2011)"


capture cd "`path0'"
capture cd "`path1'"

save trend_inflation_shock, replace
