* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME/workfiles"

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
* capture cd "`path0'"
local path1="/accounts/projects/irisales/JME2/workfiles"
* capture cd "`path1'"

*===================================================================
* Original data for income data collected at the FAMILY level 
*===================================================================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

unzipfile CEXmonthly.zip
use "CEXmonthly.dta", clear
erase CEXmonthly.dta

gen day = dofm(month)
format day %td
gen quarter = qofd(day)
format quarter %tq

* aggregation by calendar quarter

gen fwt0 = round(FINLWT21/3)

*** keep only income data
keep  FINCATAX FINCBTAX month NEWIDunique intno day quarter fwt0
compress
save step010AES, replace


*===================================================================
* Original data for income data collected at the individual level 
*===================================================================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

unzipfile CGK_Imputed.zip
use "CGK_Imputed.dta", clear
erase CGK_Imputed.dta


gen day = dofm(intdate)
format day %td
gen quarter = qofd(day)
format quarter %tq

* aggregation by calendar quarter

capture gen fwt = round(FINLWT21/3)
* to count number of month per quarter
gen flag = 1 

*** append data collected at the family level
joinby NEWIDunique intno day quarter using step010AES, unmatched(both)


*** set income to missing for interviews 3 and 4
*** keep only income information for the incoming interview (2) and outgoing interview (5)
keep if  intno==2 | intno==5

collapse (sum)  incomebt incomebtIMP incomeat incomeatIMP totaltax totaltaxIMP salary salaryIMP business businessIMP finance financeIMP otherinc otherincIMP flag FINCATAX FINCBTAX (max) fwt, by(NEWIDunique quarter)
				
gen day = dofq(quarter)
format day %td
gen year= year(day)

*=========================================================	
* Apply OECD equivalence scale
*=========================================================
capture cd "`path0'"
capture cd "`path1'"

joinby NEWIDunique quarter using FMLY_short_quarterly, unmatched(master)
tab _merge
tab quarter _merge
drop _merge

* construct variables which will be used later to control for in regressions
gen AGE_REF2= AGE_REF^2
gen AGE_REF3= AGE_REF^3
gen AGE_REF4= AGE_REF^4

forvalues var=2(1)6 {
	gen EDU_`var'=(EDUC_REF==`var')
}
replace EDU_6=1 if 	(EDUC_REF==7)

forvalues var=2(1)7 {
	gen SIZE_`var'=(FAM_SIZE==`var')
}
replace SIZE_7=1 if 	(FAM_SIZE>=7) & FAM_SIZE~=.

forvalues var=1(1)4 {
	gen KID_`var'=(PERSLT18==`var')
}
replace KID_4=1 if 	(PERSLT18>=4) & PERSLT18~=.


gen race_2=(REF_RACE==2)
gen race_4=(REF_RACE==4)
gen race_5=(REF_RACE==3 | REF_RACE==5 | REF_RACE==6)

 forvalues var=1(1)4 {
	gen Nearn_`var'=(NO_EARNR==`var')
}
replace Nearn_4=1 if 	(NO_EARNR>=4) & NO_EARNR~=.


*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
* winsorize vairables & apply scales

forvalues var =80(1)203 {
	gen tx_`var'=(quarter==`var')
}

* winsorize vairables
foreach var in incomebt incomebtIMP incomeat incomeatIMP totaltax totaltaxIMP ///
			   salary salaryIMP business businessIMP finance financeIMP otherinc otherincIMP ///
			   FINCATAX FINCBTAX { 
			   

	replace `var'=. if `var'<0 
	sum `var' if `var'>0, d
	replace `var'=r(p99) if `var'>r(p99) & `var'~=. & `var'>0
	replace `var'=r(p1)  if `var'<r(p1) & `var'~=. & `var'>0
	sum `var' if `var'>0, d
	
	
	* create logs of variables
	gen LN`var'=log(`var')
	
	
	**** compute residual uncertainty
	reg LN`var' tx_* Nearn_* race_* KID_* SIZE_* EDU_* AGE_REF4 AGE_REF3 AGE_REF2 AGE_REF SEX_REF [iw=fwt] 
	predict R_`var', res
	
	**** compute inequality after adjustment by OECD equivalence scale
	gen ES_`var'=`var'/OECD_ES
	gen LNES_`var'=log(ES_`var')
}

drop tx_*
	
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*	Construct quintiles of the data
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

foreach var in incomebt incomebtIMP incomeat incomeatIMP totaltax totaltaxIMP ///
			   salary salaryIMP business businessIMP finance financeIMP otherinc otherincIMP ///
			   FINCATAX FINCBTAX /// 
			   R_incomebt R_incomebtIMP R_incomeat R_incomeatIMP R_totaltax R_totaltaxIMP ///
			   R_salary R_salaryIMP R_business R_businessIMP R_finance R_financeIMP R_otherinc R_otherincIMP ///
			   R_FINCATAX R_FINCBTAX /// 
			   ES_incomebt ES_incomebtIMP ES_incomeat ES_incomeatIMP ES_totaltax ES_totaltaxIMP ///
			   ES_salary ES_salaryIMP ES_business ES_businessIMP ES_finance ES_financeIMP ES_otherinc ES_otherincIMP ///
			   ES_FINCATAX ES_FINCBTAX /// 
			   {
	
	noisily di "`var'"
	gen nq_`var'=.

	quiet forvalues t1=79(1)203 {
		noisily di "quintiles: `var': `t1'"
		capture drop temp1
		capture xtile temp1=`var' if quarter==`t1'  [fw=fwt], nq(5)
		
		capture replace nq_`var'=temp1 if  quarter==`t1' 

	}
	compress
}

notes: "created by step005"	
save step005_temp, replace

*===========================================================
*** 			collapse data
*===========================================================
*** for logs of variables

use step005_temp, clear
tsset    NEWIDunique quarter
capture drop tt
egen tt=group(quarter)
tsset    NEWIDunique quarter


quiet foreach var in LNincomebt LNincomebtIMP LNincomeat LNincomeatIMP LNtotaltax LNtotaltaxIMP ///
			   LNsalary LNsalaryIMP LNbusiness LNbusinessIMP LNfinance LNfinanceIMP LNotherinc LNotherincIMP ///
			   LNFINCATAX LNFINCBTAX /// 
			   R_incomebt R_incomebtIMP R_incomeat R_incomeatIMP R_totaltax R_totaltaxIMP ///
			   R_salary R_salaryIMP R_business R_businessIMP R_finance R_financeIMP R_otherinc R_otherincIMP ///
			   R_FINCATAX R_FINCBTAX /// 
			   LNES_incomebt LNES_incomebtIMP LNES_incomeat LNES_incomeatIMP LNES_totaltax LNES_totaltaxIMP ///
			   LNES_salary LNES_salaryIMP LNES_business LNES_businessIMP LNES_finance LNES_financeIMP LNES_otherinc LNES_otherincIMP ///
			   LNES_FINCATAX LNES_FINCBTAX /// 
			   {
 

					 

tempname 100 
postfile `100' str20 varname time c_p10 c_p50 c_p90 c_mean c_sd  ///
		using "step005_levels_dynamics_aggregateY_`var'.dta", replace every(1)

	gen F_`var'=(`var'>0) if `var'~=.

	forvalues t1=1(1)125 { 
			noisily di "collapse: `var':`t1'"
			
			local c_p10=.
			local c_p50=.
			local c_p90=.
			local c_mean=.
			local c_sd=.
	

			* statistics for the current quarter
			capture sum `var'  [fw=fwt] if tt==`t1', d
			
			local c_p10=r(p10)
			local c_p50=r(p50)
			local c_p90=r(p90)
			local c_mean=r(mean)
			local c_sd=r(sd)

		
			post `100' ("`var'") (`t1') (`c_p10') (`c_p50') (`c_p90') (`c_mean') (`c_sd')  
	}
}
	
postclose `100'
	
	
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** for level of variables: gini

use step005_temp, clear
tsset    NEWIDunique quarter
capture drop tt
egen tt=group(quarter)
tsset    NEWIDunique quarter


quiet foreach var in ///
			   incomebt incomebtIMP incomeat incomeatIMP totaltax totaltaxIMP ///
			   salary salaryIMP business businessIMP finance financeIMP otherinc otherincIMP ///
			   FINCATAX FINCBTAX /// 
			   ES_incomebt ES_incomebtIMP ES_incomeat ES_incomeatIMP ES_totaltax ES_totaltaxIMP ///
			   ES_salary ES_salaryIMP ES_business ES_businessIMP ES_finance ES_financeIMP ES_otherinc ES_otherincIMP ///
			   ES_FINCATAX ES_FINCBTAX /// 
			   {
 
tempname 100 
postfile `100' str20 varname time c_gini c_gini2 ///
		using "step005_levels_dynamics_aggregateY2_`var'.dta", replace every(1)

	gen F_`var'=(`var'>0) if `var'~=.

	forvalues t1=1(1)125 { 
			noisily di "gini: `var':`t1'"
			
			local c_gini=.
			local c_gini2=.
	
			* statistics for the current quarter: exclude zeros
			capture ineqdec0 `var'   [fw=fwt] if LN`var'~=. & tt==`t1'
			local c_gini2=r(gini)

			* statistics for the current quarter: include zeros
			capture ineqdec0 `var'   [fw=fwt] if `var'~=. & tt==`t1'
			local c_gini=r(gini)
	
			post `100' ("`var'") (`t1') (`c_gini') (`c_gini2')
	}
}
	
postclose `100'

	

	

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``
*** 				MERGE ALL FILES
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~``

*** for logs of variables
use "step005_levels_dynamics_aggregateY_LNincomebt.dta", clear

foreach var in LNincomebtIMP LNincomeat LNincomeatIMP LNtotaltax LNtotaltaxIMP ///
			   LNsalary LNsalaryIMP LNbusiness LNbusinessIMP LNfinance LNfinanceIMP LNotherinc LNotherincIMP ///
			   LNFINCATAX LNFINCBTAX /// 
			   R_incomebt R_incomebtIMP R_incomeat R_incomeatIMP R_totaltax R_totaltaxIMP ///
			   R_salary R_salaryIMP R_business R_businessIMP R_finance R_financeIMP R_otherinc R_otherincIMP ///
			   R_FINCATAX R_FINCBTAX /// 
			   LNES_incomebt LNES_incomebtIMP LNES_incomeat LNES_incomeatIMP LNES_totaltax LNES_totaltaxIMP ///
			   LNES_salary LNES_salaryIMP LNES_business LNES_businessIMP LNES_finance LNES_financeIMP LNES_otherinc LNES_otherincIMP ///
			   LNES_FINCATAX LNES_FINCBTAX ///
			   {
			append using "step005_levels_dynamics_aggregateY_`var'.dta"
}
	
*** correct for missing value in 1986Q1
egen X1=group(varname)
tsset X1 time
			 
foreach var in p10 p50 p90 mean sd {
	replace c_`var' = (l.c_`var' + f.c_`var')/2 if time==26
}

drop X1

* compute 90-10 difference		
gen c_p9010=c_p90-c_p10			

	
keep  varname time  c_*

gen NN=	"_" + varname
egen NN1=group(NN)
tsset NN1 time

drop varname NN1 
reshape wide c_* , i(time) j(NN) string

compress
notes: "created by step005.do"	
save step005_aggregate1, replace


***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`
*** for levels of variables: gini
use "step005_levels_dynamics_aggregateY2_incomebt.dta", clear

foreach var in incomebtIMP incomeat incomeatIMP totaltax totaltaxIMP ///
			   salary salaryIMP business businessIMP finance financeIMP otherinc otherincIMP ///
			   FINCATAX FINCBTAX /// 
			   ES_incomebt ES_incomebtIMP ES_incomeat ES_incomeatIMP ES_totaltax ES_totaltaxIMP ///
			   ES_salary ES_salaryIMP ES_business ES_businessIMP ES_finance ES_financeIMP ES_otherinc ES_otherincIMP ///
			   ES_FINCATAX ES_FINCBTAX ///
			   {
			append using "step005_levels_dynamics_aggregateY2_`var'.dta"
}
	
*** correct for missing value in 1986Q1
egen X1=group(varname)
tsset X1 time
			 
foreach var in gini gini2 {
	replace c_`var' = (l.c_`var' + f.c_`var')/2 if time==26
}

drop X1
		
keep  varname time  c_* 

gen NN=	"_" + varname
egen NN1=group(NN)
tsset NN1 time

drop varname NN1 
reshape wide c_* , i(time) j(NN) string

compress
notes: "created by step005.do"	
save step005_aggregate2, replace

*** MERGE ALL FILES
use step005_aggregate1, clear
joinby time using step005_aggregate2
compress
notes: "created by step003.do"	
save step005_aggregate, replace

	
	