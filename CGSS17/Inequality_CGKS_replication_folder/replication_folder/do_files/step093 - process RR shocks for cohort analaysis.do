clear all
set more off

local path_RR="C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
local str_path_cohort="C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\cohort\"

cd "`str_path_cohort'"

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME/workfiles"

capture cd "`path1'"
capture cd "`path0'"


*===========================================================================
*							cohort A
*===========================================================================
import excel using "`path_RR'\RR_MPshocks_Updated.xls", ///
	sheet("Sheet1") firstrow clear
	
gen quarter=1 if month==12 | month==11 | month==10
replace quarter=2 if month==1 | month==2 | month==3 
replace quarter=3 if month==4 | month==5 | month==6
replace quarter=4 if month==7 | month==8 | month==9 

egen t=fill(1(1)10)
tsset t
capture drop Z
gen Z=f3.year
replace year=Z
drop Z
	
collapse (sum) RR_shock, by(year quarter)

rename RR_shock RR_shock_cohortA

keep if year<=2008

save RR_shocks_cohortA, replace

*===========================================================================
*							cohort B
*===========================================================================
import excel using "`path_RR'\RR_MPshocks_Updated.xls", ///
	sheet("Sheet1") firstrow clear
	
gen quarter=1 if month==1 | month==12 | month==11
replace quarter=2 if month==2 | month==3 | month==4 
replace quarter=3 if month==5 | month==6 | month==7
replace quarter=4 if month==8 | month==9 | month==10 

egen t=fill(1(1)10)
tsset t
capture drop Z
gen Z=f2.year
replace year=Z
drop Z
	
collapse (sum) RR_shock, by(year quarter)

rename RR_shock RR_shock_cohortB

keep if year<=2008

save RR_shocks_cohortB, replace
	

*===========================================================================
*							cohort C
*===========================================================================
import excel using "`path_RR'\RR_MPshocks_Updated.xls", ///
	sheet("Sheet1") firstrow clear
	
gen quarter=1 if month==2 | month==1 | month==12
replace quarter=2 if month==3 | month==4 | month==5 
replace quarter=3 if month==6 | month==7 | month==8
replace quarter=4 if month==9 | month==10 | month==11 

egen t=fill(1(1)10)
tsset t
capture drop Z
gen Z=f.year
replace year=Z
drop Z
	
collapse (sum) RR_shock, by(year quarter)

rename RR_shock RR_shock_cohortC

keep if year<=2008

save RR_shocks_cohortC, replace
	
*=======================================================	
*			merge files
*=======================================================
use RR_shocks_cohortA
joinby year quarter using RR_shocks_cohortB
joinby year quarter using RR_shocks_cohortC

compress
save RR_shocks_cohort, replace
