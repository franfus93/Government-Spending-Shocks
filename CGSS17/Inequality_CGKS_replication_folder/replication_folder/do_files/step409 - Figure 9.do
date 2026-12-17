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

*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*								IRFs
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

local counter=1

quiet foreach vvx in  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA {

noisily di "`vvx'"				

use all_CEX_data_short, clear
local DP="`vvx'"

drop sh_rr
rename sh_pi sh_rr
replace sh_rr=-sh_rr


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

if `counter'==1 {
	local title0="IRF: Income"
	local yx="st.dev."
	}
if `counter'==2 {
	local title0="IRF: Earnings"
	local yx="st.dev."
	}	
if `counter'==3 {
	local title0="IRF: Expenditure"
	local yx="st.dev."
	}	
if `counter'==4 {
	local title0="IRF: Consumption"
	local yx="st.dev."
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
				
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*					VARIANCE DECOMPOSITION
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

local counter=1
  
quiet foreach DP in  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA {
			  
		use all_CEX_data_short, clear

		drop sh_rr
		rename sh_pi sh_rr
		replace sh_rr=-sh_rr


		quiet forvalues i=0(1)`MAn' {
			gen sh_rr_L`i'=l`i'.sh_rr
		}
		quiet forvalues i=1(1)`ARn' {
			gen `DP'_L`i'=l`i'.`DP'
		}

		quiet forvalues i=0(1)20 {
			gen `DP'_F`i'=f`i'.`DP'
		}
		keep year quarter t time sh_rr* `DP'_*

		reshape long `DP'_F, i(t) j(hor)

		tsset hor t

		quiet forvalues i=0(1)20 {
			forvalues j=1(1)`ARn' {
				gen _`DP'_L`j'_H`i'=`DP'_L`j'*(hor==`i')
			}
		}

		quiet forvalues i=0(1)20 {
			forvalues j=0(1)`MAn' {
				gen _sh_rr_L`j'_H`i'=sh_rr_L`j'*(hor==`i')
			}
		}

		quiet forvalues i=0(1)20 {
			gen _tr_H`i'=t*(hor==`i')
		}

		noisily xi: reg `DP'_F _sh* _`DP'* i.hor	

		*** generate residuals
		predict res if e(sample), resid
		
		tsset t hor
		
		*** cumulate residuals
		gen cum_res=res if hor==0
		
		quiet forvalues hh=1(1)20 {
			replace cum_res=res+l.cum_res if hor==`hh'
		}

		*** cumulate coefficients
		sum _sh_rr_L0_H0
		local SS=r(sd)^2
	
		collapse (sd) cum_res , by(hor)
		
		tsset hor
		
		gen cum_shock=_b[_sh_rr_L0_H0] if hor==0
		
		quiet forvalues hh=1(1)20 {
			replace cum_shock=l.cum_shock+_b[_sh_rr_L0_H`hh'] if hor==`hh'
		}
		
		gen cum_shock2=cum_shock^2 if hor==0
		replace cum_shock2=l.cum_shock2+cum_shock^2 if hor~=0
		
		gen cum_shock3=cum_shock2*`SS'
		
		gen cum_res2=cum_res^2
		
		gen contr=cum_shock3/(cum_res2+cum_shock^2*`SS')
		gen t0=hor
		

		if `counter'==1 {
			local title0="Var. Decomp.: Income"
			local yx="st.dev."
			}
		if `counter'==2 {
			local title0="Var. Decomp.: Earnings"
			local yx="st.dev."
			}	
		if `counter'==3 {
			local title0="Var. Decomp.: Expenditure"
			local yx="st.dev."
			}	
		if `counter'==4 {
			local title0="Var. Decomp.: Consumption"
			local yx="st.dev."
			}	
	
		twoway 	(line contr t0 if t0<=20, lcolor(black) lwidth(thick)) ///
				, legend(off) ///
				xtitle("") ytitle("contribution") name(`DP'_vardecomp, replace) ///
				subtitle("`title0'") ///
				saving("`path_graphs'\`DP'_vardecomp.gph", replace)
				
			
		di "`path_graphs'\`DP'.gph"		
		local counter=`counter'+1
}

*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*					HISTORICAL DECOMPOSITION
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


local counter=1
local ss=49

quiet foreach vvx in  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA {

use all_CEX_data_short, clear

drop sh_rr
rename sh_pi sh_rr
replace sh_rr=-sh_rr
		
*** create lags of the shock series
forvalues i=0(1)`MAn' {
	gen sh_rr_L`i'=l`i'.sh_rr
}

forvalues i=0(1)`MAn' {
	gen shX_rr_L`i'=l`i'.sh_rr
}

reg `vvx' l(1/`ARn').`vvx' sh_rr_L*

predict res0 if e(sample), resid

reg `vvx' l(1/`ARn').`vvx' sh_rr_L* res0
estimates store sheet

forecast create salesfcast, replace
forecast estimates sheet

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** solve the model with ALL shocks (reproduce actual series)
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
forecast solve, begin(`ss') log(off)
rename f_`vvx' f1_`vvx'

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
**** replace MP shocks to zero and generate an alternative path
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
forvalues i=0(1)`MAn' {
	replace sh_rr_L`i'=0
}
forecast solve, begin(`ss') log(off)
rename f_`vvx' f0_`vvx'

gen MP_`vvx'=f1_`vvx'-f0_`vvx'

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*		generate time series for figures
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

keep if t>=`ss'

foreach var in MP_`vvx' f1_`vvx' {
	gen `var'_MA3=(`var'+f.`var'+l.`var')/3
	gen `var'_MA5=(`var'+f.`var'+l.`var'+f2.`var'+l2.`var')/3
}



*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*		plot figures
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

if `counter'==1 {
	local title0="Hist. Decomp.: Income"
	local yx="log points"
	local legend0="off"
	}
if `counter'==2 {
	local title0="Hist. Decomp.: Earnings"
	local yx="log points"
	local legend0="off"	
	}	
if `counter'==3 {
	local title0="Hist. Decomp.: Expenditure"
	local yx="log points"
	local legend0="off"	
	}	
if `counter'==4 {
	local title0="Hist. Decomp.: Consumption"
	local yx="log points"
	local legend0="order(11 12) label(11 actual) label(12 {&pi}* contr.) ring(0) position(1) rows(2) rowgap(0.3) colgap(0.3)"
	}	


sum f1_`vvx'_MA5
local tx0=0.5
local tx1=0.6
local s_up=round((r(max)+`tx0'*r(sd))*100)/100
local s_lo=sign(r(min)-`tx1'*r(sd))*round(abs((r(min)-`tx1'*r(sd))*100))/100
di "`s_up' : `s_lo'"
twoway ///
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
		(line f1_`vvx'_MA5 time if time>=1980 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line MP_`vvx'_MA5 time if time>=1980 & time<=2010, lpattern(solid) lcolor(red)) ///
		, ///
		legend(`legend0') ///
		subtitle("`title0'") ///
		ylabel(`s_lo'(0.01)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		saving("`path_graphs'\`vvx'_hist_decomp.gph", replace) ///
		name("`vvx'_hist_decomp", replace)
				
local counter=`counter'+1

	
}

graph combine 	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA ///
				D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA  ///
				, imargin(tiny) rows(2)


*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*					PLOT ALL FIGURES TOGETHER
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

graph combine 	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///				
				///
				D_SD_LNYBTIMP2_SA_vardecomp D_SD_LNSALARYIMP_SA_vardecomp ///
				D_SD_LNTOTALEXP3_SA_vardecomp D_SD_LNCONS_SA_vardecomp ///
				///
				D_SD_LNYBTIMP2_SA_hist_decomp D_SD_LNSALARYIMP_SA_hist_decomp ///
				D_SD_LNTOTALEXP3_SA_hist_decomp D_SD_LNCONS_SA_hist_decomp  ///
				, imargin(tiny) rows(3) ///
				saving("`path_graphs'\Figure9.gph", replace) 
				
				
