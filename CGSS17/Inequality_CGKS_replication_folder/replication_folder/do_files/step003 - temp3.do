* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Look at levels of inequality by quintile holding the composition of quintiles constant

clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** Measures of inequality for LEVELS of variables: gini coefs

* use step001, clear
use step001_temp, clear


capture drop d?_*
capture drop p?_*

tsset    NEWIDunique quarter
capture drop tt
egen tt=group(quarter)
tsset    NEWIDunique quarter


foreach var in  /// 
			   ES_nondur ES_nondurables  ES_services ES_totalexp3  ES_expIS ES_expNIS  ///
			   {
			 
tempname 100 
postfile `100' str20 varname time c_gini p_gini  c_gini2 p_gini2 ///
		using "step003_levels_dynamics_aggregate2_`var'.dta", replace every(1)

		noisily sum `var'
	gen L_`var'=l.`var'

	forvalues t1=1(1)125 { 
			noisily di "`var':`t1':aggregate gini"
			
			local c_gini=.
			local p_gini=.
			local c_gini2=.
			local p_gini2=.
			
			* statistics for the current quarter: include zeros
			capture ineqdec0 `var'   [fw=fwt] if l.`var'~=. & `var'~=. & tt==`t1'
			local c_gini=r(gini)

			* statistics for the previous quarter: include zeros
			capture ineqdec0 L_`var' [fw=fwt] if l.`var'~=. & `var'~=. & tt==`t1'	
			local p_gini=r(gini)
		
			* statistics for the current quarter: exclude zeros
			capture ineqdec0 `var'   [fw=fwt] if l.`var'~=. & LN`var'~=. & tt==`t1'
			local c_gini2=r(gini)

			* statistics for the previous quarter: exclude zeros
			capture ineqdec0 L_`var' [fw=fwt] if l.LN`var'~=. & `var'~=. & tt==`t1'	
			local p_gini2=r(gini)
			
			post `100' ("`var'") (`t1')	(`c_gini') (`p_gini') 	(`c_gini2') (`p_gini2') 
	}
	postclose `100'
}


