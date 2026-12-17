clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

import excel Gorodnichenko_Weber_fed_funds_futures_shocks.xlsx , ///
	sheet(shocks) cellrange(A1) firstrow clear
	

capture cd "`path0'"
capture cd "`path1'"

notes: "step103 - import Gorodnichenko-Weber inflation shocks"

compress

rename TIGHT_SHOCK MP_FFF_GW
label var MP_FFF_GW "Monetary policy shock: Gorodnichenko-Weber"

gen year=year(DATE)
gen month=month(DATE)
gen quarter=quarter(DATE)

collapse (sum) MP_FFF_GW, by(year quarter) 
save MP_FFfutures_MP_shock, replace
