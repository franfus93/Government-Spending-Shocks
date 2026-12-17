clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

use all_CEX_data_short, clear

quiet foreach vvx in  sh_rr {
				
					gen `vvx'_MA3=(`vvx'+l.`vvx'+f.`vvx')/3
}					

		
	
*=================================================================
*		Panel A: Coibion-Gorodnichenko inflation target shocks
*=================================================================

keep if year>=1979

capture drop ireland
gen ireland=d.PI_STAR_IRL_BACK

local s_up=1
local s_lo=-3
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
		(line sh_pi time if time>=1979 & time<=2010, lcolor(black)) ///
		(line ireland time if time>=1979 & time<=2010, lcolor(red)) ///
		, ///
		legend(order(11 12) label(11 "Coibion and Gorodnichenko (2011)") label(12 "Ireland (2006)") ring(0) position(4) rows(2) ) ///
		ylabel(`s_lo'(1)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Percent") ///
		saving("`path_graphs'\Appendix_Figure002.gph", replace) ///
		name(figure_target_cg, replace)
		
		

		
*=================================================================
*		Panel B: Coibion-Gorodnichenko inflation target (level)
*=================================================================
use all_CEX_data_short, clear
keep if year>=1969 & year<=2008


twoway ///
		(line pi_trend_cg time , lcolor(black)) ///
		(line PI_STAR_IRL_BACK time , lcolor(red)) ///
		, ///
		legend(order(1 2) label(1 "Coibion and Gorodnichenko (2011)") label(2 "Ireland (2006)") ring(0) position(1) rows(5) ) ///
		ylabel(0(1)10, labsize(small)) ///
		xlabel(1970(5)2010, labsize(small)) ///
		ytitle("Percent") xtitle("") ///
		saving("`path_graphs'\Appendix_Figure002_level.gph", replace) ///
		name(figure_target_cg_level, replace)
	
