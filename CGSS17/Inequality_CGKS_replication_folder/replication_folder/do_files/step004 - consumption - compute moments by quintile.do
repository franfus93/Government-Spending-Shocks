* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Look at levels of inequality by quintile holding the composition of quintiles constant
clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** CONSUMPTION GROWTH RATES by quintile
use step001, clear

capture drop d?_*
capture drop p?_*

tsset    NEWIDunique quarter
capture drop tt
egen tt=group(quarter)
tsset    NEWIDunique quarter
 
foreach var in LNcons  LNmortgageint LNdurables  LNenergy2  LNfood  LNnondur LNnondurables  LNservices LNtotalexp3  LNexpIS LNexpNIS /// 
			   R_cons  R_mortgageint R_durables  R_energy2  R_food  R_nondur R_nondurables  R_services R_totalexp3  R_expIS R_expNIS /// 
			   LNES_cons  LNES_mortgageint LNES_durables  LNES_energy2  LNES_food  LNES_nondur LNES_nondurables  LNES_services LNES_totalexp3  LNES_expIS LNES_expNIS ///
			   {
					 				 
tempname 100 
postfile `100' str20 varname ///
		 time quintile0 ///
		 c_p10  c_p50  c_p90 c_mean c_sd ///
		 p_p10  p_p50  p_p90 p_mean p_sd ///
		using "step003_levels_dynamics_by_quintile_`var'.dta", replace every(1)
			
	gen L_`var'=l.`var'
	
	forvalues t1=1(1)125 { 
		foreach quintile0 in 1 2 3 4 5 {
			noisily di "`var':`t1':`quintile0'"
			* statistics for the current quarter
			quiet sum `var'  [fw=fwt] if l.nq_nondur==`quintile0' & L_`var'~=. & tt==`t1', d
			
			local c_p10=r(p10)
			local c_p50=r(p50)
			local c_p90=r(p90)
			local c_mean=r(mean)
			local c_sd=r(sd)
			
			* statistics for the previous quarter
			quiet sum L_`var'  [fw=fwt] if l.nq_nondur==`quintile0' & `var'~=. & tt==`t1', d
			
			local p_p10=r(p10)
			local p_p50=r(p50)
			local p_p90=r(p90)
			local p_mean=r(mean)
			local p_sd=r(sd)
			
			post `100' ("`var'") (`t1') (`quintile0') ///
					(`c_p10') (`c_p50') (`c_p90') (`c_mean') (`c_sd')  ///
					(`p_p10') (`p_p50') (`p_p90') (`p_mean') (`p_sd') 
					

		}
	}
	postclose `100'
}
	
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** 					CONSUMPTION by quintile
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

use "step003_levels_dynamics_by_quintile_LNcons.dta", clear

foreach var in LNmortgageint LNdurables  LNenergy2  LNfood  LNnondur LNnondurables  LNservices LNtotalexp3  LNexpIS LNexpNIS /// 
			   R_cons  R_mortgageint R_durables  R_energy2  R_food  R_nondur R_nondurables  R_services R_totalexp3  R_expIS R_expNIS /// 
			   LNES_cons  LNES_mortgageint LNES_durables  LNES_energy2  LNES_food  LNES_nondur LNES_nondurables  LNES_services LNES_totalexp3  LNES_expIS LNES_expNIS ///
			   {
			   append using "step003_levels_dynamics_by_quintile_`var'.dta"
}
	
*** correct for missing value in 1986Q1
egen X1=group(varname quintile)
tsset X1 time
			 
foreach var in p10 p50 p90 mean sd {
	replace c_`var' = (l.c_`var' + f.c_`var')/2 if time==26
	replace p_`var' = (l.p_`var' + f.p_`var')/2 if time==26
}

drop X1
* compute 90-10 difference					 
gen c_p9010=c_p90-c_p10			
gen p_p9010=p_p90-p_p10			

				
foreach var in p10  p50  p90 p9010 mean sd  {
	gen d_`var' = c_`var' - p_`var'
}

keep  varname time quintile0 c_* d_* p_*

gen NN=	"_" + varname + "_" + string(quintile0)
egen NN1=group(NN)
tsset NN1 time

drop varname quintile0 NN1 
reshape wide c_* d_* p_*, i(time) j(NN) string

compress
notes: "created by step004"	
save step004_by_quintile, replace
