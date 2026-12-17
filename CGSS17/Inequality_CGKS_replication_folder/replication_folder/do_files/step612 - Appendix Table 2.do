* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Look at levels of inequality by quintile holding the composition of quintiles constant
clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"



*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`
*	keep only quintile information from the consumption data

use step001, clear
keep NEWIDunique quarter nq_* totalexp3 cons durables nondur  nondurables services mortgageint vehpurch expIS

compress
save temp_step010, replace

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** CONSUMPTION GROWTH RATES by quintile
use step005_nofamilyincome_temp, clear
sum NEWIDunique
joinby NEWIDunique quarter using temp_step010
sum NEWIDunique

gen TY=salaryIMP + businessIMP + financeIMP + otherincIMP
gen s_salary = salaryIMP/TY
gen s_business = businessIMP/TY
gen s_finance  = financeIMP/TY
gen s_otherinc = otherincIMP/TY

save temp_step010A, replace

*======================================================
*					Appendix Table 2
*======================================================
use temp_step010A, clear
keep if year>=1980
gen D=.
replace D=1 if (year>=1980 & year<=1989)
replace D=2 if (year>=1990 & year<=1999)
replace D=3 if (year>=2000 & year<=2008)
drop if D==.
compress
collapse (mean) s_* (mean) nondur [fw=fwt], by(nq_nondur D)
save step010B, replace	

sort D nq_nondur

edit
