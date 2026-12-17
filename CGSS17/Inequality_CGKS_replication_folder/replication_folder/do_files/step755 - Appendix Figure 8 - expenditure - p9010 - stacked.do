* clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME/workfiles"
capture cd "`path1'"
capture cd "`path0'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

local ARn=2
local MAn=20

local counter=1

quiet foreach vvx in  D_P9010_LNTOTALEXP3A_SA D_P9010_LNTOTALEXP3B_SA D_P9010_LNTOTALEXP3C_SA ///
	{

noisily di "`vvx'"				

use all_CEX_data_cohort, clear
local DP="`vvx'"

gen Y=`vvx'

if `counter'==1 | `counter'==4 {
	gen sh_rr=RR_shock_cohortA
}

if `counter'==2 | `counter'==5 {
	gen sh_rr=RR_shock_cohortB
}

if `counter'==3 | `counter'==6 {
	gen sh_rr=RR_shock_cohortC
}

	
*** create lags of the shock series
forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}
*** create lags of the depedent variable
forvalues i=1(1)`ARn' {
	gen Y_L`i'=l`i'.Y
}

*** create leads of the depedent variable
forvalues i=0(1)20 {
	gen Y_F`i'=f`i'.Y
}

keep year quarter t time sh_rr* Y_*

*** stack data by horizon
reshape long Y_F, i(t) j(hor)

tsset hor t

*** interact all lags with horizon dummy
*** lags of the dep variable
forvalues i=0(1)20 {
	forvalues j=1(1)`ARn' {

		gen _Y_L`j'_H`i'=Y_L`j'*(hor==`i')
	}
}
*** lags of the shock series
forvalues i=0(1)20 {
	forvalues j=0(1)`MAn' {

		gen _sh_rr_L`j'_H`i'=sh_rr_L`j'*(hor==`i')
	}
	
}

gen cohort=`counter'
save temp_`counter', replace
local counter=`counter'+1
}

use temp_1, clear
append using temp_2
append using temp_3

egen ID=group(hor cohort)

tsset ID t
*** run the pooled regression
xi: xtscc Y_F _sh* _Y* i.hor

tab cohort if e(sample)
tab hor if e(sample)

egen tx=fill(1(1)10)
capture drop t0
gen t0=tx-1

*====================================================================
*			construct cumulative impulse response
*====================================================================
capture drop b_
capture drop se_
gen b_=.
gen se_=.

quiet forvalues i=0(1)20 {

	local str0="_sh_rr_L0_H0"
	forvalues j=1(1)`i' {
		local str0="`str0'" + "+_sh_rr_L0_H`j'"
	}
	lincom "`str0'"
	replace b_=r(estimate) if t0==`i'
	replace se_=r(se) if t0==`i'
	
	
}

*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
quiet forvalues i=0(1)20 {
	local str0="_b[_sh_rr_L0_H0]"
	forvalues j=1(1)`i' {
		local j1=`j'-1
		local str`j'="`str`j1''" + "+_b[_sh_rr_L0_H`j']"
	}	
	 di "`str`i''"
	 di " "
}

local strM=" "
quiet forvalues i=0(1)20 {
	local strM="`strM'"+"`str`i''="
}
local strM="`strM'"+"0"
test "`strM'"
	
quiet {	
	noisily di "F-stat =  " r(F)
	noisily di "p-value = " r(p)
}
local rp=string(r(p),"%4.3f")

capture drop b_hi
capture drop b_lo
gen b_lo=b_+se_
gen b_hi=b_-se_

capture drop b_hi90
capture drop b_lo90
gen b_lo90=b_+1.65*se_
gen b_hi90=b_-1.65*se_

local title0="Expenditure"
local yx="P90-P10"
	

twoway 	(rarea b_lo90 b_hi90 t0 if t0<=20 & hor==0, color(gs14)) ///
		(rarea b_lo b_hi t0 if t0<=20 & hor==0, color(gs6)) ///
		(line b_ t0 if t0<=20 & hor==0, lcolor(black) lwidth(thick)) /// 
		, legend(off) yline(0) ///
		xtitle("") ytitle("`yx'") ///
		subtitle("`title0' (p-val = `rp')") ///
		saving("`path_graphs'\exp_p9010.gph", replace) ///
		name("exp_p9010", replace)
		
	
di "`path_graphs'\`DP'.gph"		
