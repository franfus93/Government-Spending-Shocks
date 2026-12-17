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
*		Romer and Romer shocks
*=================================================================

keep if year>=1979

local s_up=3
local s_lo=-4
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
		(line sh_rr time if time>=1979 & time<=2010, lcolor(black)) ///
		, ///
		legend(off) ///
		ylabel(`s_lo'(1)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Percent") ///
		saving("`path_graphs'\Appendix_Figure001.gph", replace) ///
		name(figure_sd, replace)
		
