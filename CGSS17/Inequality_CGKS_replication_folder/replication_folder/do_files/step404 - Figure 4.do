**** variance decomposition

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


			  
* foreach DP in P9010_LNCONS_SA   {		
local counter=1

			  
quiet foreach DP in  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
				D_GINI_YBTIMP2_SA D_GINI_SALARYIMP_SA D_GINI_TOTALEXP3_SA D_GINI_CONS_SA ///
				P9010_LNYBTIMP2_SA P9010_LNSALARYIMP_SA P9010_LNTOTALEXP3_SA P9010_LNCONS_SA {

			
			  
		use all_CEX_data_short, clear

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
			local title0="Income"
			local yx="st.dev."
			}
		if `counter'==2 {
			local title0="Earnings"
			local yx="st.dev."
			}	
		if `counter'==3 {
			local title0="Expenditure"
			local yx="st.dev."
			}	
		if `counter'==4 {
			local title0="Consumption"
			local yx="st.dev."
			}	
		if `counter'==5 {
			local title0="Income"
			local yx="Gini"
			}
		if `counter'==6 {
			local title0="Earnings"
			local yx="Gini"
			}	
		if `counter'==7 {
			local title0="Expenditure"
			local yx="Gini"
			}	
		if `counter'==8 {
			local title0="Consumption"
			local yx="Gini"
			}	
		if `counter'==9 {
			local title0="Income"
			local yx="90-10"
			}
		if `counter'==10 {
			local title0="Earnings"
			local yx="90-10"
			}	
		if `counter'==11 {
			local title0="Expenditure"
			local yx="90-10"
			}	
		if `counter'==12 {
			local title0="Consumption"
			local yx="90-10"
			}	
	
	
		twoway 	(line contr t0 if t0<=20, lcolor(black) lwidth(thick)) ///
				, legend(off) ///
				xtitle("") ytitle("contribution") name(`DP', replace) ///
				subtitle("`title0': `yx'") ///
				saving("`path_graphs'\`DP'_vardecomp.gph", replace)
				
			
		di "`path_graphs'\`DP'.gph"		
		local counter=`counter'+1
}

cd "`path_graphs'"
graph combine ///
			  D_SD_LNYBTIMP2_SA D_SD_LNSALARYIMP_SA D_SD_LNTOTALEXP3_SA D_SD_LNCONS_SA ///
			  D_GINI_YBTIMP2_SA D_GINI_SALARYIMP_SA D_GINI_TOTALEXP3_SA D_GINI_CONS_SA ///
			  P9010_LNYBTIMP2_SA P9010_LNSALARYIMP_SA P9010_LNTOTALEXP3_SA P9010_LNCONS_SA  ///
			 , imargin(tiny) saving(Figure5, replace)
			 
			 
		
