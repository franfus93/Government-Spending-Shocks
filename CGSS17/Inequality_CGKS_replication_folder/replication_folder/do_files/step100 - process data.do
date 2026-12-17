clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "`path0'"
capture cd "`path1'"

local str_path="`path0'\"


*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_ALL.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_ALL") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_ALL, replace


*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_ES.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_ES") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_ES, replace


*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_R.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_R") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_R, replace


*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_GINI.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_GINI") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_GINI, replace


*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_PERCENTILES_ALL.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_PERCENTILES_A") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_PERCENTILES_ALL, replace

*=============================================================================
local ff="`str_path'"+"STEP007_MEANS_BY_AGE_ALL.XLSX"
import excel using "`ff'", sheet("STEP007_MEANS_BY_AGE_ALL") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP007_MEANS_BY_AGE_ALL, replace

*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_PERCENTILES_LNES.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_PERCENTILES_L") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_PERCENTILES_LNES, replace



*=============================================================================
local ff="`str_path'"+"STEP003_AGGREGATE_PERCENTILES_R.XLSX"
import excel using "`ff'", sheet("STEP003_AGGREGATE_PERCENTILES_R") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP003_AGGREGATE_PERCENTILES_R, replace


*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_ALL.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_ALL") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_ALL, replace


*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_ES.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_ES") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_ES, replace

*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_GINI.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_GINI") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_GINI, replace

*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_R.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_R") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_R, replace

*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_PERCENTILES_ALL.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_PERCENTILES_A") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_PERCENTILES_ALL, replace

*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_PERCENTILES_LNES.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_PERCENTILES_L") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_PERCENTILES_LNES, replace


*=============================================================================
local ff="`str_path'"+"STEP005_AGGREGATE_PERCENTILES_R.XLSX"
import excel using "`ff'", sheet("STEP005_AGGREGATE_PERCENTILES_R") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_AGGREGATE_PERCENTILES_R, replace


*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_ALL.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_ALL") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_ALL, replace


*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_ES.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_ES") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_ES, replace


*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_GINI.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_GINI") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_GINI, replace

*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_PERCENTILES_ALL.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_PERCEN") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_PERCENTILES_ALL, replace

*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_PERCENTILES_LNES.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_PERCEN") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_PERCENTILES_LNES, replace

*=============================================================================
local ff="`str_path'"+"STEP005_TAXSIM_AGGREGATE_PERCENTILES_R.XLSX"
import excel using "`ff'", sheet("STEP005_TAXSIM_AGGREGATE_PERCEN") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP005_TAXSIM_AGGREGATE_PERCENTILES_R, replace

*=============================================================================
*		transition probabilities for consumption
*=============================================================================
local ff="`str_path'"+"STEP002_ALL_.XLSX"
import excel using "`ff'", sheet("STEP002_ALL_") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP002_ALL_, replace

*=============================================================================
*		Quintiles: mean consumtpion
*=============================================================================
local ff="`str_path'"+"STEP004_QUINTILE_A7.XLSX"
import excel using "`ff'", sheet("STEP004_QUINTILE_A7") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

save STEP004_QUINTILE_A7, replace

*=============================================================================
*		mean moment
*=============================================================================

local ff="`str_path'"+"STEP008_SA.XLSX"
import excel using "`ff'", sheet("STEP008_SA") firstrow cellrange("A1") clear

gen year=substr(OBS,1,4)
destring year, force replace

gen quarter=substr(OBS,6,1)
destring quarter, force replace

gen LNCONS_SA=log(CONS_SA)

save STEP008_SA, replace



*======================================================================
*							merge data
*======================================================================

use STEP005_AGGREGATE_ALL, clear
foreach var in ///
	STEP005_AGGREGATE_ES ///
	STEP005_AGGREGATE_GINI ///
	STEP005_AGGREGATE_PERCENTILES_ALL ///
	STEP005_AGGREGATE_PERCENTILES_LNES ///
	STEP005_AGGREGATE_PERCENTILES_R ///
	STEP003_AGGREGATE_ALL ///
	STEP003_AGGREGATE_ES ///
	STEP003_AGGREGATE_R ///
	STEP003_AGGREGATE_GINI ///
	STEP003_AGGREGATE_PERCENTILES_ALL ///
	STEP003_AGGREGATE_PERCENTILES_LNES ///
	STEP003_AGGREGATE_PERCENTILES_R ///
	STEP005_TAXSIM_AGGREGATE_ALL ///
	STEP005_TAXSIM_AGGREGATE_ES ///
	STEP005_TAXSIM_AGGREGATE_GINI ///
	STEP005_AGGREGATE_R ///
	STEP005_TAXSIM_AGGREGATE_PERCENTILES_ALL ///
	STEP005_TAXSIM_AGGREGATE_PERCENTILES_LNES ///
	STEP005_TAXSIM_AGGREGATE_PERCENTILES_R ///
	STEP007_MEANS_BY_AGE_ALL ///
	STEP002_ALL_ ///
	STEP004_QUINTILE_A7 ///
	STEP008_SA ///
	{

	joinby year quarter using "`var'"
}

joinby year quarter using "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files\RR_shocks_updated.dta", unmatched(both)
tab _merge
drop _merge


*==========================================================================
*			generate additional variables: baseline
*==========================================================================

sort year quarter
egen t= fill(1(1)10)
tsset t
gen time=year+(quarter-1)/4
capture drop D_SD_LNYBTIMP2_SA
gen D_SD_LNYBTIMP2_SA=d.C_SD_LNYBTIMP2_SA

capture drop D_SD_LNSALARYIMP_SA
gen D_SD_LNSALARYIMP_SA=d.C_SD_LNSALARYIMP_SA

capture drop D_GINI_YBTIMP2_SA
gen D_GINI_YBTIMP2_SA=d.C_GINI_YBTIMP2_SA

capture drop D_GINI_SALARYIMP_SA
gen D_GINI_SALARYIMP_SA=d.C_GINI_SALARYIMP_SA


 capture drop P9010_LNCONS_SA
 gen P9010_LNCONS_SA=D_P90_LNCONS_SA-D_P10_LNCONS_SA 
 
 capture drop P9010_LNTOTALEXP3_SA
 gen P9010_LNTOTALEXP3_SA=D_P90_LNTOTALEXP3_SA-D_P10_LNTOTALEXP3_SA 
 
 capture drop P9010_LNSALARYIMP_SA
 gen P9010_LNSALARYIMP_SA=d.C_P9010_LNSALARYIMP_SA
 
 capture drop P9010_LNYBTIMP2_SA
 gen P9010_LNYBTIMP2_SA=d.C_P9010_LNYBTIMP2_SA

*** changes for percentiles
 foreach j in 10 50 90 {
	gen D_P`j'_LNYBTIMP_SA=d.C_P`j'_LNYBTIMP_SA
	gen D_P`j'_LNSALARYIMP_SA=d.C_P`j'_LNSALARYIMP_SA
}

foreach var in _SD_LNINCNTIMP2_SA _GINI_INCNTIMP2_SA _P9010_LNINCNTIMP2_SA {
	gen D`var'=d.C`var'
}
 
gen DLNCONS_SA=d.LNCONS_SA

*==========================================================================
*		generate additional variables: Appendix Figure 4
*==========================================================================

gen D_SD_LNES_YBTIMP2_SA = C_SD_LNES_YBTIMP2_SA-l.C_SD_LNES_YBTIMP2_SA
gen D_SD_R_YBTIMP2_SA = C_SD_R_YBTIMP2_SA-l.C_SD_R_YBTIMP2_SA


gen D_SD_LNES_SALARYIMP_SA=C_SD_LNES_SALARYIMP_SA-l.C_SD_LNES_SALARYIMP_SA
gen D_SD_R_SALARYIMP_SA=C_SD_R_SALARYIMP_SA-l.C_SD_R_SALARYIMP_SA


*==========================================================================
*		join trend inflation shocks
*==========================================================================
capture drop _merge

joinby year quarter using trend_inflation_shock, unmatched(both)
tab year _merge
drop _merge
		
compress

save all_CEX_data, replace	

use all_CEX_data, clear
keep year quarter t pi_trend_cg PI_TARGET PI_STAR_IRL_BACK sh_pi time t sh_rr ///
	C_SD_LNYBTIMP2_SA  C_SD_LNINCNTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA ///
	C_GINI_YBTIMP2_SA  C_GINI_INCNTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA ///
	C_GINI2_YBTIMP2_SA C_GINI2_INCNTIMP2_SA C_GINI2_SALARYIMP_SA C_GINI2_TOTALEXP3_SA C_GINI2_CONS_SA ///			
	C_P9010_LNYBTIMP2_SA C_P9010_LNINCNTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA ///
	D_SD_LNCONS_SA  ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
	D_GINI_YBTIMP2_SA D_GINI_SALARYIMP_SA D_GINI_TOTALEXP3_SA D_GINI_CONS_SA ///
	P9010_LNYBTIMP2_SA P9010_LNSALARYIMP_SA P9010_LNTOTALEXP3_SA P9010_LNCONS_SA ///
	D_P??_LNYBTIMP_SA D_P??_LNSALARYIMP_SA D_P??_LNTOTALEXP3_SA D_P??_LNCONS_SA ///
	P1_11_CONS_SA P1_22_CONS_SA P1_33_CONS_SA P1_44_CONS_SA P1_55_CONS_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
	D_GINI_YBTIMP2_SA D_GINI_SALARYIMP_SA D_GINI_TOTALEXP3_SA D_GINI_CONS_SA ///
	P9010_LNYBTIMP2_SA P9010_LNSALARYIMP_SA P9010_LNTOTALEXP3_SA P9010_LNCONS_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA  ///
	LNCONS2_SA LNCONS1_SA  LNYBTIMP2_SA LNYBTIMP1_SA   LNSALARYIMP2_SA LNSALARYIMP1_SA  LNTOTALEXP2_SA LNTOTALEXP1_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA  ///
	D_SD_LNCONS_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
	D_GINI_YBTIMP2_SA D_GINI_SALARYIMP_SA D_GINI_TOTALEXP3_SA D_GINI_CONS_SA ///
	P9010_LNYBTIMP2_SA P9010_LNSALARYIMP_SA P9010_LNTOTALEXP3_SA P9010_LNCONS_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
	D_SD_LNES_YBTIMP2_SA D_SD_LNES_SALARYIMP_SA D_SD_LNES_TOTALEXP3_SA D_SD_LNES_CONS_SA ///
	D_SD_R_YBTIMP2_SA D_SD_R_SALARYIMP_SA D_SD_R_TOTALEXP3_SA D_SD_R_CONS_SA ///
	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA  ///
	LNCONS_SA  ///
	D_SD_LNINCNTIMP2_SA D_GINI_INCNTIMP2_SA D_P9010_LNINCNTIMP2_SA
	
compress	
save all_CEX_data_short, replace	
	
				
