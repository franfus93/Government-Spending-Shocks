* Compute mean responses of various spending and income components for various quintiles by consumption
clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "`path0'"
capture cd "`path1'"

use step005_TAXSIM_aggregate, clear
export excel using "step005_TAXSIM_aggregate.xlsx", firstrow(variables) replace
export delimited using "step005_TAXSIM_aggregate.csv" ,  replace delimiter(",")

use step005_nofamilyincome_aggregate, clear
export excel using "step005_nofamilyincome_aggregate.xlsx", firstrow(variables) replace
export delimited using "step005_nofamilyincome_aggregate.csv" ,  replace delimiter(",")


use step005_aggregate, clear
export excel using "step005_aggregate.xlsx", firstrow(variables) replace
export delimited using "step005_aggregate.csv" ,  replace delimiter(",")


use step004_by_quintile, clear
export excel using "step004_by_quintile.xlsx", firstrow(variables) replace
export delimited using "step004_by_quintile.csv" ,  replace delimiter(",")

use step003_aggregate, clear
export excel using "step003_aggregate.xlsx", firstrow(variables) replace
export delimited using "step003_aggregate.csv" ,  replace delimiter(",")

use "CEXquarterly_transition_probabilities.dta", replace
export excel using "CEXquarterly_trans_prob.xlsx", firstrow(variables) replace
export delimited using "CEXquarterly_trans_prob.csv" ,  replace delimiter(",")

use "step007_means_by_age.dta", replace
export excel using "step007_means_by_age.xlsx", firstrow(variables) replace
export delimited using "step007_means_by_age.csv" ,  replace delimiter(",")

use "step008.dta", replace
export excel using "step008.xlsx", firstrow(variables) replace
export delimited using "step008.csv" ,  replace delimiter(",")

