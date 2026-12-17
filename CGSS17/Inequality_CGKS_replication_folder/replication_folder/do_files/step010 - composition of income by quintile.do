* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Look at levels of inequality by quintile holding the composition of quintiles constant
clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"


capture cd "`path0'"
capture cd "`path1'"

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`
*	keep only quintile information from the consumption data

use step001, clear
keep NEWIDunique quarter nq_* totalexp3 cons durables nondur
compress
save temp_step020, replace

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** CONSUMPTION GROWTH RATES by quintile
* use temp1_income, clear
use step005_temp, clear
sum NEWIDunique
joinby NEWIDunique quarter using temp_step020
sum NEWIDunique

gen TY=salaryIMP + businessIMP + financeIMP + otherincIMP
gen s_salary = salaryIMP/TY
gen s_business = businessIMP/TY
gen s_finance  = financeIMP/TY
gen s_otherinc = otherincIMP/TY

save temp_step020A, replace

collapse (mean) s_* [fw=fwt], by(nq_totalexp3)
save step020A, replace

use temp_step020A, clear
collapse (mean) s_* [fw=fwt], by(nq_cons)
save step020B, replace

use temp_step020A, clear
collapse (mean) s_* [fw=fwt], by(nq_durables)
save step020C, replace

	
use temp_step020A, clear
keep if year>=1980
gen D=.
replace D=1 if (year>=1980 & year<=1989)
replace D=2 if (year>=1990 & year<=1999)
replace D=3 if (year>=2000 & year<=2008)
compress
collapse (mean) s_* (mean) totalexp3 [fw=fwt], by(nq_totalexp3 D)
save step020D, replace
	
*** Appendix Table 2	
use temp_step020A, clear
keep if year>=1980
gen D=.
replace D=1 if (year>=1980 & year<=1989)
replace D=2 if (year>=1990 & year<=1999)
replace D=3 if (year>=2000 & year<=2008)
drop if D==.
compress
collapse (mean) s_* (mean) nondur [fw=fwt], by(nq_nondur D)
save step020E, replace	
