clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

* use all_CEX_data, clear
use all_CEX_data_short, clear

quiet foreach vvx in  C_SD_LNYBTIMP2_SA  C_SD_LNINCNTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA ///
				C_GINI_YBTIMP2_SA  C_GINI_INCNTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA ///
				C_GINI2_YBTIMP2_SA C_GINI2_INCNTIMP2_SA C_GINI2_SALARYIMP_SA C_GINI2_TOTALEXP3_SA C_GINI2_CONS_SA ///			
				C_P9010_LNYBTIMP2_SA C_P9010_LNINCNTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA ///
				{
				
					gen `vvx'_MA3=(`vvx'+l.`vvx'+f.`vvx')/3
}					
				
*=================================================================
*		Panel A: Cross-sectional standard deviation
*=================================================================

local s_up=1.2
local s_lo=0.6
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_SD_LNYBTIMP2_SA time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_SD_LNINCNTIMP2_SA time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///
		(line C_SD_LNSALARYIMP_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_SD_LNTOTALEXP3_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_SD_LNCONS_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel A: Cross-sectional standard deviation") ///
		ylabel(`s_lo'(0.1)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Standard deviation") ///
		saving("`path_graphs'\Figure001_panelA.gph", replace) ///
		name(figure_sd, replace)
		

*=================================================================
*		Panel B: Gini coefficients
*=================================================================

local s_up=0.5
local s_lo=0.3
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_GINI2_YBTIMP2_SA time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_GINI2_INCNTIMP2_SA time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///		
		(line C_GINI2_SALARYIMP_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_GINI2_TOTALEXP3_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_GINI2_CONS_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel B: Gini coefficients") ///
		ylabel(`s_lo'(0.05)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Gini coefficient") ///
		saving("`path_graphs'\Figure001_panelB.gph", replace) ///
		name(figure_gini, replace)
	
*=================================================================
*		Panel B: Gini coefficients (iclude zeros)
*=================================================================

local s_up=0.65
local s_lo=0.3
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_GINI_YBTIMP2_SA time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_GINI_INCNTIMP2_SA time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///				
		(line C_GINI_SALARYIMP_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_GINI_TOTALEXP3_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_GINI_CONS_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel B: Gini coefficients") ///
		ylabel(`s_lo'(0.05)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Gini coefficient") ///
		saving("`path_graphs'\Figure001_panelB_zeros.gph", replace) ///
		name(figure_gini_zeros, replace)


*=================================================================
*		Panel C: 90th-10th percentiles
*=================================================================

local s_up=2.9
local s_lo=1.5
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_P9010_LNYBTIMP2_SA time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_P9010_LNINCNTIMP2_SA time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///				
		(line C_P9010_LNSALARYIMP_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_P9010_LNTOTALEXP3_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_P9010_LNCONS_SA time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel C: 90th-10th percentiles") ///
		ylabel(`s_lo'(0.2)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("90th-10th percentiles") ///
		saving("`path_graphs'\Figure001_panelC.gph", replace) ///
		name(figure_9010, replace)
		
		
*$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$				
*$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
*
*			MOVING AVERAGE VERSION OF THE FIGURES
* 
*$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
*$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
*=================================================================
*		Panel A: Cross-sectional standard deviation
*=================================================================

local s_up=1.2
local s_lo=0.6
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_SD_LNYBTIMP2_SA_MA3 time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_SD_LNINCNTIMP2_SA_MA3 time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///		
		(line C_SD_LNSALARYIMP_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_SD_LNTOTALEXP3_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_SD_LNCONS_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel A: Cross-sectional standard deviation") ///
		ylabel(`s_lo'(0.1)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Standard deviation") ///
		saving("`path_graphs'\Figure001_panelA_MA3.gph", replace) ///
		name(figure_sd_MA3, replace)
		

*=================================================================
*		Panel B: Gini coefficients
*=================================================================

local s_up=0.5
local s_lo=0.3
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_GINI2_YBTIMP2_SA_MA3 time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_GINI2_INCNTIMP2_SA_MA3 time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///		
		(line C_GINI2_SALARYIMP_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_GINI2_TOTALEXP3_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_GINI2_CONS_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel B: Gini coefficients") ///
		ylabel(`s_lo'(0.05)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Gini coefficient") ///
		saving("`path_graphs'\Figure001_panelB_MA3.gph", replace) ///
		name(figure_gini_MA3, replace)
	
*=================================================================
*		Panel B: Gini coefficients (iclude zeros)
*=================================================================

local s_up=0.65
local s_lo=0.3
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_GINI_YBTIMP2_SA_MA3 time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_GINI_INCNTIMP2_SA_MA3 time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///				
		(line C_GINI_SALARYIMP_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_GINI_TOTALEXP3_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_GINI_CONS_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel B: Gini coefficients") ///
		ylabel(`s_lo'(0.05)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("Gini coefficient") ///
		saving("`path_graphs'\Figure001_panelB_zeros_MA3.gph", replace) ///
		name(figure_gini_zeros_MA3, replace)


*=================================================================
*		Panel C: 90th-10th percentiles
*=================================================================

local s_up=2.9
local s_lo=1.5
di "`s_up' : `s_lo'"
twoway ///
		(scatteri `s_up' 1980    `s_up' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1981.75 `s_up' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 1990.5  `s_up' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2001.0  `s_up' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_up' 2007.75 `s_up' 2009.25, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1980    `s_lo' 1980.50, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1981.75 `s_lo' 1982.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 1990.5  `s_lo' 1991.00, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2001.0  `s_lo' 2001.75, bcolor(gs11) recast(area)) ///
		(scatteri `s_lo' 2007.75 `s_lo' 2009.25, bcolor(gs11) recast(area)) ///
		(line C_P9010_LNYBTIMP2_SA_MA3 time if time>=1979 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_P9010_LNINCNTIMP2_SA_MA3 time if time>=1979 & time<=2010, lpattern(dash) lcolor(cyan)) ///				
		(line C_P9010_LNSALARYIMP_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_P9010_LNTOTALEXP3_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_P9010_LNCONS_SA_MA3 time if time>=1979 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(off) ///
		subtitle("Panel C: 90th-10th percentiles") ///
		ylabel(`s_lo'(0.2)`s_up', labsize(small)) ///
		xlabel(1980(5)2010, labsize(small)) ///
		ytitle("90th-10th percentiles") ///
		saving("`path_graphs'\Figure001_panelC_MA3.gph", replace) ///
		name(figure_9010_MA3, replace)
		
		
		
*=======================================================================		
*		legend panel
*=======================================================================
local s_up=2.9
local s_lo=1.5
di "`s_up' : `s_lo'"
twoway ///
		(line C_P9010_LNYBTIMP2_SA_MA3 time if time>=2011 & time<=2010, lwidth(thick) lcolor(black)) ///
		(line C_GINI2_INCNTIMP2_SA_MA3 time if time>=2011 & time<=2010, lpattern(dash) lcolor(cyan)) ///				
		(line C_P9010_LNSALARYIMP_SA_MA3 time if time>=2011 & time<=2010, lpattern(solid) lcolor(red)) ///
		(scatter C_P9010_LNTOTALEXP3_SA_MA3 time if time>=2011 & time<=2010, lpattern(solid) lcolor(blue) msymbol(o) mcolor(blue) mfcolor(white) connect(direct)) ///
		(scatter C_P9010_LNCONS_SA_MA3 time if time>=2011 & time<=2010, lpattern(solid) lcolor(green) msymbol(x) mcolor(green)  connect(direct)) ///
		, ///
		legend(order(1 2 3 4 5) label(1 "Income (before tax)") ///
					label(2 "Income (after tax)") ///
					label(3 Earnings) ///
					label(4 Expenditures) ///
					label(5 Consumption) ///
					ring(0) position(0) rows(5) col(1)) ///
		subtitle("") ///
		ylabel(none) yscale(off) ///
		xlabel(none) xscale(off) ///
		ytitle("") xtitle("") ///
		graphregion(color(none) fcolor(none)) ///
		plotregion(color(none) fcolor(none)) ///
		saving("`path_graphs'\Figure001_panelD_legend.gph", replace) ///
		name(figure_legend, replace)



graph combine figure_sd figure_gini_zeros ///
		figure_9010 figure_legend, ///
		rows(2) imargin(tiny) name(all1, replace)

graph combine figure_sd_MA3 figure_gini_zeros_MA3 ///
				figure_9010_MA3 figure_legend, ///
				rows(2) imargin(tiny) name(all2, replace)

		
