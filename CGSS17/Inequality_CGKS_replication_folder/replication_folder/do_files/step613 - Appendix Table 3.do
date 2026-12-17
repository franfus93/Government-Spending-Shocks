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
*					Appendix Table 3
*======================================================
use temp_step010A, clear


gen TS1=nondurables+durables+services
gen s_nondurables=nondurables/TS1
gen s_durables=durables/TS1
gen s_services=services/TS1

foreach var in mortgageint vehpurch expIS {
	gen s_`var'=`var'/totalexp3
}

gen s_E2C=totalexp3/cons
gen s_E2NONDUR=totalexp3/nondur

keep if year>=1980
gen D=.
replace D=1 if (year>=1980 & year<=1989)
replace D=2 if (year>=1990 & year<=1999)
replace D=3 if (year>=2000 & year<=2008)
compress
drop if D==.
drop if nq_totalexp3==.
collapse (mean) s_* (mean) totalexp3 [fw=fwt], by(D nq_nondur)
save step021ESE, replace

drop s_salary s_business s_finance s_otherinc

order nq_nondur s_nondurables s_durables s_services s_expIS s_mortgageint s_vehpurch s_E2NONDUR

drop s_E2C totalexp3

list 

save step010C, replace	

erase temp_step010.dta
erase temp_step010A.dta
