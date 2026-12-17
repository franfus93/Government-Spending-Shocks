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
local ss=49

quiet foreach vvx in  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA {

use all_CEX_data_short, clear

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
	local title0="Income"
	local yx="log points"
	local legend0="off"
	}
if `counter'==2 {
	local title0="Earnings"
	local yx="log points"
	local legend0="off"	
	}	
if `counter'==3 {
	local title0="Expenditure"
	local yx="log points"
	local legend0="off"	
	}	
if `counter'==4 {
	local title0="Consumption"
	local yx="log points"
	local legend0="order(11 12) label(11 actual) label(12 MP contribution) ring(0) position(1) rows(2)"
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
		saving("`path_graphs'\`vvx'.gph", replace) ///
		name("`vvx'", replace)
				
local counter=`counter'+1

	
}

graph combine 	D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA ///
				D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA  ///
				, imargin(tiny) rows(2) ///
				saving("`path_graphs'\Figure7.gph", replace)
