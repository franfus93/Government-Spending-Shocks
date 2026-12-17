**** work with 90 and 50 percentiles directly
*** test if the IRF of p90-p50=0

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


use all_CEX_data_short, clear
joinby year quarter using "macro_data_all" , unmatched(master)
tab year _merge
drop _merge


keep  t time year quarter sh_rr LNCONS_SA dlnNonDurables

gen D_P90_LNCONS_SA=d.LNCONS_SA
gen D_P50_LNCONS_SA=dlnNonDurables/100

local counter=1 
quiet foreach vvx in LNCONS_SA  {

noisily di "`vvx'"


				
local DP="`vvx'"


forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}

foreach j in 50 90 {
	forvalues i=1(1)`ARn' {
		gen D_P`j'_`DP'_L`i'=l`i'.D_P`j'_`DP'
	}
}


foreach j in 50 90 {
	forvalues i=0(1)20 {
		gen D_P`j'_`DP'_F`i'=f`i'.D_P`j'_`DP'
	}
}

keep year quarter t time sh_rr* D_P??_`DP'_*

reshape long D_P50_`DP'_F D_P90_`DP'_F, i(t) j(hor)

tsset hor t

compress
save temp0, replace

*** stack data
foreach k in 50 90 {
	use temp0, clear
	gen Y=D_P`k'_`DP'_F
	drop D_P*_`DP'_F
	gen pp=`k'
	
	forvalues i=0(1)`MAn' {
		rename sh_rr_L`i' sh_rr_L`i'_pp`k'
	}

	foreach j in 50 90 {
		forvalues i=1(1)`ARn' {
			replace D_P`j'_`DP'_L`i'=D_P`j'_`DP'_L`i'*(`j'==`k')
		}
	}


	save temp_`k', replace
}

use temp_50, clear
append using temp_90

forvalues i=0(1)`MAn' {
		replace sh_rr_L`i'_pp50=0 if sh_rr_L`i'_pp90~=. & (pp==90)
}
forvalues i=0(1)`MAn' {
		replace sh_rr_L`i'_pp90=0 if sh_rr_L`i'_pp50~=. & (pp==50)
}
	

foreach k in 50 90 {
	forvalues i=0(1)20 {
		forvalues j=1(1)`ARn' {
			gen _D_P`k'_`DP'_L`j'_H`i'=D_P`k'_`DP'_L`j'*(hor==`i')
		}
	}
}

foreach k in 50 90 {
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

foreach j in 50 90 {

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
*			hypothesis testing for path being equal to each other
*====================================================================		
quiet forvalues i=0(1)20 {
	local str0="_b[_sh_rr_L0_H0_pp90]-_b[_sh_rr_L0_H0_pp50]"
	forvalues j=1(1)`i' {
		local j1=`j'-1
		local str`j'="`str`j1''" + "+_b[_sh_rr_L0_H`j'_pp90]-_b[_sh_rr_L0_H`j'_pp50]"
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
*				plot IRFs with confidence bands
*====================================================================		
gen b_P50_hi=b_P50+1*se_P50
gen b_P50_lo=b_P50-1*se_P50

gen b_P90_hi=b_P90+1*se_P90
gen b_P90_lo=b_P90-1*se_P90

if `counter'==1 {
	local title0="Income"
	local yx="off"
	}
if `counter'==2 {
	local title0="Earnings"
	local yx="order(1 2 3 5) label(1 P50) label(2 P90) label(3 CI 66%) label(5 CI 66%) rows(2) ring(0) position(7) rowgap(0.9) colgap(0.9)"
	}	
if `counter'==3 {
	local title0="Expenditure"
	local yx="off"
	}	
if `counter'==4 {
	local title0="Consumption"
	local yx="off"
	}	
	
twoway 	(line b_P50 t0 if t0<=20 & hor==0, lcolor(blue) lpattern(solid) lwidth(thick)) ///
		(line b_P90 t0 if t0<=20, lcolor(red) lpattern(solid) lwidth(thick)) ///	
		(line b_P50_hi t0 if t0<=20 & hor==0, lcolor(blue) lpattern(shortdash)) ///
		(line b_P50_lo t0 if t0<=20 & hor==0, lcolor(blue) lpattern(shortdash)) ///
		(line b_P90_hi t0 if t0<=20 & hor==0, lcolor(red) lpattern(longdash)) ///
		(line b_P90_lo t0 if t0<=20 & hor==0, lcolor(red) lpattern(longdash)) ///		
		, legend(order(1 2 3 5) ///
			label(1 "CEX") label(2 "NIPA") ///
			label(3 "66% CI") label(5 "66% CI") ///
			ring(0) position(7) rows(2)) ///
		xtitle("") name(`DP', replace) ///
		subtitle("Consumption") ///
		saving("`path_graphs'\`DP'_percentiles.gph", replace)
		
local counter=`counter'+1
		
}

noisily di "p-value = `rp'"
  
