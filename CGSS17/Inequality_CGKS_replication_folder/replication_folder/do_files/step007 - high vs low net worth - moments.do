* Compute mean responses of various spending and income components for various quintiles by consumption
clear all
set more off

/*
local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME/workfiles"

capture cd "`path0'"
capture cd "`path1'"
*/

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "`path0'"
capture cd "`path1'"

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** CONSUMPTION GROWTH RATES by quintile
use step001_temp, clear

*** append income data
capture drop _merge
joinby NEWIDunique quarter using step005_nofamilyincome_temp, unmatched(master)
tab _merge
drop _merge

/*
*** append income data (net of taxes estimated by TAXSIM)
capture drop _merge
joinby NEWIDunique quarter using step005_TAXSIM_temp, unmatched(master)
tab _merge
drop _merge
*/

drop if AGE_REF==.

keep if REF_RACE==1
keep if SEX_REF==1


sum NEWIDunique
tsset NEWIDunique quarter
capture drop tt
egen tt=group(quarter)

gen AGE=.
replace AGE=1 if AGE_REF>=30 & AGE_REF<=40
replace AGE=2 if AGE_REF>=55 & AGE_REF<=65
replace AGE=3 if AGE_REF>=66 & AGE_REF<=80

capture drop FF
gen FF=.
replace FF=(finance>0)

gen MM=.
replace MM=(mortgageint>0)

gen GR=.
replace GR=1 if FF==0 & MM==1 & AGE==1
replace GR=2 if FF==1 & MM==0 & AGE==2
replace GR=3 if FF==1 & MM==0 & AGE==3
replace GR=4 if GR==.

 
collapse (mean) LN* R_*  [fw=fwt], by(quarter GR)

compress
capture drop *tax*

rename LNincomebtIMP LNYbtIMP
rename LNES_incomebtIMP LNES_YbtIMP
rename R_incomebtIMP R_YbtIMP

rename LNtotalexp3 LNtotalexp
rename LNES_totalexp3 LNES_totalexp
rename R_totalexp3 R_totalexp


tsset GR quarter

reshape wide LN* R_*, i(quarter) j(GR)

drop R_YbtIMP*
drop LNYbtIMP4
drop LNYbtIMP3

compress

save step007_means_by_age, replace

export excel using "step007_means_by_age.xlsx", firstrow(variables) replace
export delimited using "step007_means_by_age.csv" ,  replace delimiter(",")

/*
export excel using "step007_means_by_age_s2.xls", firstrow(variables) replace

*/
