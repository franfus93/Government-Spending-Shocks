* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Look at levels of inequality by quintile holding the composition of quintiles constant

clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"


*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** 				MERGE ALL FILES
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``

*** for logs of variables
use "step003_levels_dynamics_aggregate_LNcons.dta", clear

foreach var in LNmortgageint LNdurables  LNenergy2  LNfood  LNnondur LNnondurables  LNservices LNtotalexp3  LNexpIS LNexpNIS /// 
			   R_cons  R_mortgageint R_durables  R_energy2  R_food  R_nondur R_nondurables  R_services R_totalexp3  R_expIS R_expNIS /// 
			   LNES_cons  LNES_mortgageint LNES_durables  LNES_energy2  LNES_food  LNES_nondur LNES_nondurables  LNES_services LNES_totalexp3  LNES_expIS LNES_expNIS ///
			   {
			append using "step003_levels_dynamics_aggregate_`var'.dta"
}
	
*** correct for missing value in 1986Q1
egen X1=group(varname)
tsset X1 time
			 
foreach var in p10 p50 p90 mean sd {
	replace c_`var' = (l.c_`var' + f.c_`var')/2 if time==26 | time==10
	replace p_`var' = (l.p_`var' + f.p_`var')/2 if time==26 | time==10
}

drop X1

* compute 90-10 difference		
gen c_p9010=c_p90-c_p10			
gen p_p9010=p_p90-p_p10			


				
foreach var in p10 p50 p90 p9010 mean sd  {
	gen d_`var' = c_`var' - p_`var'
}

keep  varname time  c_* d_* p_*

gen NN=	"_" + varname
egen NN1=group(NN)
tsset NN1 time

drop varname NN1 
reshape wide c_* d_* p_*, i(time) j(NN) string

compress
notes: "created by step003.do"	
save step003_aggregate1, replace


***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`
*** for levels of variables: gini
use "step003_levels_dynamics_aggregate2_cons.dta", clear

foreach var in mortgageint durables  energy2  food  nondur nondurables  services totalexp3  expIS expNIS /// 
			   ES_cons  ES_mortgageint ES_durables  ES_energy2  ES_food  ES_nondur ES_nondurables  ES_services ES_totalexp3  ES_expIS ES_expNIS ///
			   {
			append using "step003_levels_dynamics_aggregate2_`var'.dta"
}
	
*** correct for missing value in 1986Q1
egen X1=group(varname)
tsset X1 time
			 
foreach var in gini gini2 {
	replace c_`var' = (l.c_`var' + f.c_`var')/2 if time==26 | time==10
	replace p_`var' = (l.p_`var' + f.p_`var')/2 if time==26 | time==10
}

drop X1
		
foreach var in gini gini2 {
	gen d_`var' = c_`var' - p_`var'
}

keep  varname time  c_* d_* p_*

gen NN=	"_" + varname
egen NN1=group(NN)
tsset NN1 time

drop varname NN1 
reshape wide c_* d_* p_*, i(time) j(NN) string

compress
notes: "created by step003.do"	
save step003_aggregate2, replace

*** MERGE ALL FILES
use step003_aggregate1, clear
joinby time using step003_aggregate2
compress
notes: "created by step003.do"	
save step003_aggregate, replace
