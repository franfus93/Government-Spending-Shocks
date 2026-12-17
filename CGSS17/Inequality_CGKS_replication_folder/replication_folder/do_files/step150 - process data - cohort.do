clear all
set more off

local path_RR="C:\Dropbox\Oli\RRupdate\2015 update"
local str_path_cohort="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles\"

cd "`str_path_cohort'"

*=============================================================================
*						consumption data
*=============================================================================
local ff="`str_path_cohort'"+"STEP003_AGGREGATE_ALL_COHORT.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_ALL_COHORT") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_ALL_COHORT, replace

*=============================================================================
local ff="`str_path_cohort'"+"STEP003_AGGREGATE_GINI_COHORT.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_GINI_COHORT") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_GINI_COHORT, replace

*=============================================================================
local ff="`str_path0'"+"STEP003_AGGREGATE_PERCENTILES_ALL_COHORT.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_PERCENTILES_A") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_PERCENTILES_ALL_COHORT, replace


*======================================================================
*							merge data
*======================================================================

use STEP003_AGGREGATE_ALL_COHORT, clear
foreach var in ///
	STEP003_AGGREGATE_GINI_COHORT ///
	STEP003_AGGREGATE_PERCENTILES_ALL_COHORT ///
	{
	joinby year quarter using "`var'"
}

joinby year quarter using RR_shocks_cohort.dta, unmatched(both)
tab _merge
drop _merge

*==========================================================================
*			generate additional variables: baseline
*==========================================================================

sort year quarter
egen t= fill(1(1)10)
tsset t
gen time=year+(quarter-1)/4
*keep if year<=2008

 capture drop P9010_LNCONS_SA
 gen P9010_LNCONSA_SA=D_P90_LNCONSA_SA-D_P10_LNCONSA_SA
 gen P9010_LNCONSB_SA=D_P90_LNCONSB_SA-D_P10_LNCONSB_SA
 gen P9010_LNCONSC_SA=D_P90_LNCONSC_SA-D_P10_LNCONSC_SA
 
 capture drop P9010_LNTOTALEXP3_SA
 gen P9010_LNTOTALEXP3A_SA=D_P90_LNTOTALEXP3A_SA-D_P10_LNTOTALEXP3A_SA 
 gen P9010_LNTOTALEXP3B_SA=D_P90_LNTOTALEXP3B_SA-D_P10_LNTOTALEXP3B_SA
 gen P9010_LNTOTALEXP3C_SA=D_P90_LNTOTALEXP3C_SA-D_P10_LNTOTALEXP3C_SA
 

compress

save all_CEX_data_cohort, replace	
