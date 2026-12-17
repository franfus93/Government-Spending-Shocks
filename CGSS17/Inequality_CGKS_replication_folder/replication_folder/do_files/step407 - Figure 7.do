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

local counter=1

quiet foreach vvx in  P1_11_CONS_SA P1_22_CONS_SA P1_33_CONS_SA P1_44_CONS_SA P1_55_CONS_SA {

noisily di "`vvx'"				

use all_CEX_data_short, clear

gen `vvx'_F_MA3=(`vvx' + l.`vvx' + f.`vvx')/3

if `counter'==1 {
	local s_up=0.8
	local s_lo=0.7
}
if `counter'==2 {
	local s_up=0.54
	local s_lo=0.44
}	
if `counter'==3 {
	local s_up=0.46
	local s_lo=0.35
}	
if `counter'==4 {
	local s_up=0.48
	local s_lo=0.38
}	
if `counter'==5 {
	local s_up=0.7
	local s_lo=0.6
}	

if `counter'==1 {
	local title0="Q1 => Q1"
	local yx=" "
	}
if `counter'==2 {
	local title0="Q2 => Q2"
	local yx=" "
	}	
if `counter'==3 {
	local title0="Q3 => Q3"
	local yx=" "
	}	
if `counter'==4 {
	local title0="Q4 => Q4"
	local yx=" "
	}	
if `counter'==5 {
	local title0="Q5 => Q5"
	local yx=" "
	}


	
twoway 	///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs12) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs12) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs12) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs12) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs12) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs12) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs12) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs12) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs12) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs12) recast(area)) ///
		(line `vvx'_F_MA3 time if time>=1980 & time<=2011 , lcolor(black) lwidth(thick)) /// 
		, legend(off) ///
		xtitle("") ytitle("`yx'")  ylabel(,labsize(small)) ///
		subtitle("`title0'") ///
		saving("`path_graphs'\`vvx'_ts.gph", replace) ///
		name("`vvx'_ts", replace)
		

		
gen D_`vvx'=d.`vvx'
local DP="D_`vvx'"
replace sh_rr=sh_rr^2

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
				
	
graph combine 	P1_11_CONS_SA_ts D_P1_11_CONS_SA ///
				P1_22_CONS_SA_ts D_P1_22_CONS_SA ///
				P1_33_CONS_SA_ts D_P1_33_CONS_SA ///
				P1_44_CONS_SA_ts D_P1_44_CONS_SA ///
				P1_55_CONS_SA_ts D_P1_55_CONS_SA ///
	, imargin(tiny) rows(5) 
	
	

	
	
