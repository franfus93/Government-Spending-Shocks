**** work with 90-50 and 10-50 differences directly

clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

local ARn=2  /* lags of the dep var */
local MAn=20 /* MP shocks*/


local counter=1 
quiet foreach vvx in LNYBTIMP_SA LNSALARYIMP_SA LNTOTALEXP3_SA LNCONS_SA  {

noisily di "`vvx'"
use all_CEX_data_short, clear

				
local DP="`vvx'"

drop sh_rr
rename sh_pi sh_rr
replace sh_rr=-sh_rr



forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}

foreach j in 10 90 {
	forvalues i=1(1)`ARn' {
		gen D_P`j'_`DP'_L`i'=l`i'.D_P`j'_`DP'-l`i'.D_P50_`DP'
	}
}


foreach j in 10 90 {
	forvalues i=0(1)20 {
		gen D_P`j'_`DP'_F`i'=f`i'.D_P`j'_`DP'-f`i'.D_P50_`DP'
	}
}

keep year quarter t time sh_rr* D_P??_`DP'_*

reshape long D_P10_`DP'_F D_P90_`DP'_F, i(t) j(hor)

tsset hor t

compress
save temp0, replace

*** stack data
foreach k in 10 90 {
	use temp0, clear
	gen Y=D_P`k'_`DP'_F
	drop D_P*_`DP'_F
	gen pp=`k'
	
	forvalues i=0(1)`MAn' {
		rename sh_rr_L`i' sh_rr_L`i'_pp`k'
	}

	foreach j in 10 90 {
		forvalues i=1(1)`ARn' {
			replace D_P`j'_`DP'_L`i'=D_P`j'_`DP'_L`i'*(`j'==`k')
		}
	}


	save temp_`k', replace
}

use temp_10, clear
append using temp_90

forvalues i=0(1)`MAn' {
		replace sh_rr_L`i'_pp10=0 if sh_rr_L`i'_pp90~=. & (pp==90)
}
forvalues i=0(1)`MAn' {
		replace sh_rr_L`i'_pp90=0 if sh_rr_L`i'_pp10~=. & (pp==10)
}
	

foreach k in 10 90 {
	forvalues i=0(1)20 {
		forvalues j=1(1)`ARn' {
			gen _D_P`k'_`DP'_L`j'_H`i'=D_P`k'_`DP'_L`j'*(hor==`i')
		}
	}
}

foreach k in 10 90 {
	forvalues i=0(1)20 {
		forvalues j=0(1)`MAn' {
			gen _sh_rr_L`j'_H`i'_pp`k'=sh_rr_L`j'_pp`k'*(hor==`i')
		}
		
	}
}

egen tx=fill(1(1)10)
capture drop t0
gen t0=tx-1

egen ID=group(hor pp)
noisily tsset ID t

*====================================================================
*			construct cumulative impulse response
*====================================================================
noisily xtscc Y _sh*_pp* _D_P* , fe

foreach j in 10 90 {

	capture drop b_P`j'
	capture drop se_P`j'
	gen b_P`j'=.
	gen se_P`j'=.

	quiet forvalues i=0(1)20 {

		local str0="_sh_rr_L0_H0_pp`j'"
		forvalues k=1(1)`i' {
			local str0="`str0'" + "+_sh_rr_L0_H`k'_pp`j'"
		}
		lincom "`str0'"
		replace b_P`j'=r(estimate) if t0==`i'
		replace se_P`j'=r(se) if t0==`i'
		
		
	}
}

*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
quiet forvalues i=0(1)20 {
	local str0="_b[_sh_rr_L0_H0_pp90]-_b[_sh_rr_L0_H0_pp10]"
	forvalues j=1(1)`i' {
		local j1=`j'-1
		local str`j'="`str`j1''" + "+_b[_sh_rr_L0_H`j'_pp90]-_b[_sh_rr_L0_H`j'_pp10]"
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


		
*====================================================================
*			hypothesis testing for path being euqal to zero
*====================================================================		
gen b_P10_hi=b_P10+1*se_P10
gen b_P10_lo=b_P10-1*se_P10

gen b_P90_hi=b_P90+1*se_P90
gen b_P90_lo=b_P90-1*se_P90

if `counter'==1 {
	local title0="Income"
	local yx="off"
	}
if `counter'==2 {
	local title0="Earnings"
	local yx="order(1 2 3 5) label(1 P10-P50) label(2 P90-P50) label(3 CI 66%) label(5 CI 66%) rows(2) ring(0) position(7) rowgap(0.9) colgap(0.9)"
	}	
if `counter'==3 {
	local title0="Expenditure"
	local yx="off"
	}	
if `counter'==4 {
	local title0="Consumption"
	local yx="off"
	}	
	
twoway 	(line b_P10 t0 if t0<=20 & hor==0, lcolor(blue) lpattern(solid) lwidth(thick)) ///
		(line b_P90 t0 if t0<=20, lcolor(red) lpattern(solid) lwidth(thick)) ///	
		(line b_P10_hi t0 if t0<=20 & hor==0, lcolor(blue) lpattern(shortdash)) ///
		(line b_P10_lo t0 if t0<=20 & hor==0, lcolor(blue) lpattern(shortdash)) ///
		(line b_P90_hi t0 if t0<=20 & hor==0, lcolor(red) lpattern(longdash)) ///
		(line b_P90_lo t0 if t0<=20 & hor==0, lcolor(red) lpattern(longdash)) ///		
		, legend(`yx') ///
		xtitle("") name(`DP', replace) ///
		subtitle("`title0' (p-val = `rp')") ///
		saving("`path_graphs'\`DP'_percentiles.gph", replace)
		
local counter=`counter'+1
		
}

graph combine LNYBTIMP_SA LNSALARYIMP_SA LNTOTALEXP3_SA LNCONS_SA , imargin(tiny) name(x1, replace) rows(2)

  
