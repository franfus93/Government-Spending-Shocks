clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

local ARn=2
local MAn=20

*===========================================================================
*						merge data
*===========================================================================

use all_CEX_data_short, clear
keep year quarter t time sh_rr D_SD_LNCONS_SA

gen Z=l.sh_rr
replace sh_rr=Z
drop Z 
*** add macro data
joinby year quarter using "macro_data_all" , unmatched(master)
tab year _merge
drop _merge

tsset t

compress
save temp_step102, replace

*===========================================================================
*						merge data
*===========================================================================

use all_CEX_data_short, clear
keep year quarter t time sh_rr D_SD_LNCONS_SA

*** add macro data
joinby year quarter using "macro_data_all" , unmatched(master)
tab year _merge
drop _merge

tsset t

compress
save temp_step102C, replace

*############################################################################
*			results for series in first differences
*############################################################################

local counter=1

quiet foreach vvx in  lnGDP lnConsumption lnInvestment lnPGDP lnSP500 ///
	lnHousePrice lnHousePrice2 lnBusinessIncome lnWagesSalaries ///
	lnFinancialIncome lnTransferIncome ///
	lnDurables lnNonDurables lnServices UE {

use temp_step102, clear

gen dUE=d.UE

* quiet foreach vvx in  D_SD_LNYBTIMP2_SA  {
noisily di "`vvx'"				

local DP="d`vvx'"

*** create lags of the shock series
forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}
*** create lags of the depedent variable
forvalues i=1(1)`ARn' {
	gen `DP'_L`i'=l`i'.`DP'
}

*** create leads of the depedent variable
forvalues i=0(1)20 {
	gen `DP'_F`i'=f`i'.`DP'
}

keep if D_SD_LNCONS_SA~=.

keep year quarter t time sh_rr* `DP'_*

*** stack data by horizon
reshape long `DP'_F, i(t) j(hor)

tsset hor t

*** interact all lags with horizon dummy
*** lags of the dep variable
forvalues i=0(1)20 {
	forvalues j=1(1)`ARn' {

		gen _`DP'_L`j'_H`i'=`DP'_L`j'*(hor==`i')
	}
}
*** lags of the shock series
forvalues i=0(1)20 {
	forvalues j=0(1)`MAn' {

		gen _sh_rr_L`j'_H`i'=sh_rr_L`j'*(hor==`i')
	}
	
}

*** run the pooled regression
xtscc `DP'_F _sh* _`DP'* , fe


egen tx=fill(1(1)10)
capture drop t0
gen t0=tx-1

*====================================================================
*			construct cumulative impulse response
*====================================================================
capture drop b_
capture drop se_
gen b_=0 if t0<=20
gen se_=0 if t0<=20

quiet forvalues i=0(1)19 {

	local str0="_sh_rr_L0_H0"
	forvalues j=1(1)`i' {
		local str0="`str0'" + "+_sh_rr_L0_H`j'"
	}
	lincom "`str0'"
	replace b_=r(estimate) if t0==`i'+1
	replace se_=r(se) if t0==`i'+1
	
	
}

*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
quiet forvalues i=0(1)19 {
	local str0="_b[_sh_rr_L0_H0]"
	forvalues j=1(1)`i' {
		local j1=`j'-1
		local str`j'="`str`j1''" + "+_b[_sh_rr_L0_H`j']"
	}	
	 di "`str`i''"
	 di " "
}

local strM=" "
quiet forvalues i=0(1)19 {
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

if `counter'==1 {
	local title0="GDP"
	local yx="percentage points"
	}
if `counter'==2 {
	local title0="Consumption"
	local yx="percentage points"
	}	
if `counter'==3 {
	local title0="Investment"
	local yx="percentage points"
	}	
if `counter'==4 {
	local title0="GDP Deflator"
	local yx="percentage points"
	}	
if `counter'==5 {
	local title0="S&P 500"
	local yx="percentage points"
	}
if `counter'==6 {
	local title0="House Price (CS)"
	local yx="percentage points"
	}	
if `counter'==7 {
	local title0="House Price (2)"
	local yx="percentage points"
	}	
if `counter'==8 {
	local title0="Business Income"
	local yx="percentage points"
	}	
if `counter'==9 {
	local title0="Wages and Salaries"
	local yx="percentage points"
	}
if `counter'==10 {
	local title0="Financial Income"
	local yx="percentage points"
	}	
if `counter'==11 {
	local title0="Transfer Income"
	local yx="percentage points"
	}	
if `counter'==12 {
	local title0="Durables"
	local yx="percentage points"
	}	
if `counter'==13 {
	local title0="Nondurables"
	local yx="percentage points"
	}		
if `counter'==14 {
	local title0="Services"
	local yx="percentage points"
	}	
if `counter'==15 {
	local title0="Unemployment rate"
	local yx="percentage points"
	}
	
twoway 	(rarea b_lo90 b_hi90 t0 if t0<=20 & hor==0, color(gs14)) ///
		(rarea b_lo b_hi t0 if t0<=20 & hor==0, color(gs6)) ///
		(line b_ t0 if t0<=20 & hor==0, lcolor(black) lwidth(thick)) /// 
		, legend(off) yline(0) ///
		xtitle("") ytitle("`yx'") ///
		subtitle("`title0' (p-val = `rp')") ///
		saving("`path_graphs'\`DP'.gph", replace) ///
		name("`DP'", replace)
		

		
di "`path_graphs'\`DP'.gph"		
local counter=`counter'+1
}
	
*##########################################################################
*					results for series in levels
*##########################################################################
local counter=1
quiet foreach vvx in  UE {



* quiet foreach vvx in  D_SD_LNYBTIMP2_SA  {
noisily di "`vvx'"				

use temp_step102, clear
local DP="`vvx'"

*** create lags of the shock series
forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}
*** create lags of the depedent variable
forvalues i=1(1)`ARn' {
	gen `DP'_L`i'=l`i'.`DP'
}

*** create leads of the depedent variable
forvalues i=0(1)20 {
	gen `DP'_F`i'=f`i'.`DP'
}

keep if D_SD_LNCONS_SA~=.
keep year quarter t time sh_rr* `DP'_*

*** stack data by horizon
reshape long `DP'_F, i(t) j(hor)

tsset hor t

*** interact all lags with horizon dummy
*** lags of the dep variable
forvalues i=0(1)20 {
	forvalues j=1(1)`ARn' {

		gen _`DP'_L`j'_H`i'=`DP'_L`j'*(hor==`i')
	}
}
*** lags of the shock series
forvalues i=0(1)20 {
	forvalues j=0(1)`MAn' {

		gen _sh_rr_L`j'_H`i'=sh_rr_L`j'*(hor==`i')
	}
	
}

*** run the pooled regression
xtscc `DP'_F _sh* _`DP'* , fe

egen tx=fill(1(1)10)
capture drop t0
gen t0=tx-1

*====================================================================
*			construct cumulative impulse response
*====================================================================
capture drop b_
capture drop se_
gen b_=0  if t0<=20
gen se_=0 if t0<=20

quiet forvalues i=0(1)19 {
	local str0="_sh_rr_L0_H`i'"
	lincom "`str0'"
	replace b_=r(estimate) if t0==`i'+1
	replace se_=r(se) if t0==`i'+1	
}

*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
quiet forvalues i=0(1)19 {
	local str`i'="_b[_sh_rr_L0_H`i']"
	 di "`str`i''"
	 di " "
}

local strM=" "
quiet forvalues i=0(1)19 {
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

if `counter'==1 {
	local title0="Unemployment"
	local yx="percentage points"
	}

twoway 	(rarea b_lo90 b_hi90 t0 if t0<=20 & hor==0, color(gs14)) ///
		(rarea b_lo b_hi t0 if t0<=20 & hor==0, color(gs6)) ///
		(line b_ t0 if t0<=20 & hor==0, lcolor(black) lwidth(thick)) /// 
		, legend(off) yline(0) ///
		xtitle("") ytitle("`yx'") ///
		subtitle("`title0' (p-val = `rp')") ///
		saving("`path_graphs'\`DP'.gph", replace) ///
		name("`DP'", replace)
		

	
di "`path_graphs'\`DP'.gph"		
local counter=`counter'+1
}

	
*##########################################################################
*					results for series in levels
*					allow for contemporanous response
*##########################################################################
local counter=1
quiet foreach vvx in FFR DGS10 {



* quiet foreach vvx in  D_SD_LNYBTIMP2_SA  {
noisily di "`vvx'"				

use temp_step102C, clear
local DP="`vvx'"

*** create lags of the shock series
forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}
*** create lags of the depedent variable
forvalues i=1(1)`ARn' {
	gen `DP'_L`i'=l`i'.`DP'
}

*** create leads of the depedent variable
forvalues i=0(1)20 {
	gen `DP'_F`i'=f`i'.`DP'
}

keep if D_SD_LNCONS_SA~=.
keep year quarter t time sh_rr* `DP'_*

*** stack data by horizon
reshape long `DP'_F, i(t) j(hor)

tsset hor t

*** interact all lags with horizon dummy
*** lags of the dep variable
forvalues i=0(1)20 {
	forvalues j=1(1)`ARn' {

		gen _`DP'_L`j'_H`i'=`DP'_L`j'*(hor==`i')
	}
}
*** lags of the shock series
forvalues i=0(1)20 {
	forvalues j=0(1)`MAn' {

		gen _sh_rr_L`j'_H`i'=sh_rr_L`j'*(hor==`i')
	}
	
}

*** run the pooled regression
xtscc `DP'_F _sh* _`DP'* , fe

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
	local str0="_sh_rr_L0_H`i'"
	lincom "`str0'"
	replace b_=r(estimate) if t0==`i'
	replace se_=r(se) if t0==`i'	
}

*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
quiet forvalues i=0(1)20 {
	local str`i'="_b[_sh_rr_L0_H`i']"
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

if `counter'==1 {
	local title0="Fed funds rate"
	local yx="percentage points"
	}
if `counter'==2 {
	local title0="10yr Treasury"
	local yx="percentage points"
	}	
	

twoway 	(rarea b_lo90 b_hi90 t0 if t0<=20 & hor==0, color(gs14)) ///
		(rarea b_lo b_hi t0 if t0<=20 & hor==0, color(gs6)) ///
		(line b_ t0 if t0<=20 & hor==0, lcolor(black) lwidth(thick)) /// 
		, legend(off) yline(0) ///
		xtitle("") ytitle("`yx'") ///
		subtitle("`title0' (p-val = `rp')") ///
		saving("`path_graphs'\`DP'.gph", replace) ///
		name("`DP'", replace)
		
	
di "`path_graphs'\`DP'.gph"		
local counter=`counter'+1
}


*=========================================================================
* 						show merged figure
*=========================================================================

graph combine FFR dlnGDP dUE dlnHousePrice	///
	dlnConsumption dlnDurables dlnNonDurables dlnServices ///
	dlnBusinessIncome dlnWagesSalaries ///
	dlnFinancialIncome dlnTransferIncome, imargin(tiny) rows(3)
	
