* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Focus on residual inequality

clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"


    *======================
    * Inequality Measures *
    *======================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"
unzipfile CGK_Expenditures.zip

use "CGK_Expenditures.dta", clear

erase CGK_Expenditures.dta 

capture cd "`path0'"
capture cd "`path1'"


gen day = dofm(date)
format day %td
gen quarter = qofd(day)
format quarter %tq


*** set income to missing for interviews 3 and 4
*** keep only income information for the incoming interview (2) and outgoing interview (5)
gen flag=1

collapse (sum) ///
alcaway alchome babysit cashcont clothD clothS cons  durables  ///   
education elderly  energy  entertainD   entertainS   feenchrg    food   food_original   foodaway foodaway_original  foodhome   /// 
foodhome_original furniture   gasoline  healthexpD healthexpS /// 
healthins houseaway  houseexpD houseexpS household jewelry ///    
lifeinsur mealaspay    mortgageint noncons   nondur nondur_strict  ///                
nondurables  occupexp    occupexp_original pensions perscareD  ///
perscareS perscareS_original phone    proptax   proptax_original  ///              
pubtrans reading  rentalexpD  rentalexpS  rentaspay rentpaid  ///
services tobacco  totalexp   totalexp2 totalexp3  vehexpD  vehexpS vehpurch  water   ///
    (sum) flag (max) fwt , by(NEWIDunique quarter)
            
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

*==========================================================
* construct measures of itnerest sensitive spending
*==========================================================

gen expIS = mortgageint + houseexpS + houseexpD + furniture + vehpurch + entertainD + education
label var expIS " Interest sensitive expenditures"
gen expNIS = totalexp3 - expIS
			
gen energy2= energy + gasoline
	
gen day = dofq(quarter)
format day %td
gen year= year(day)
tab flag 
* drop households with less than 3 monthly expenditures due to calendar quarter matching
drop if flag!=3 
drop flag

tsset NEWIDunique quarter

forvalues var =80(1)203 {
	gen tx_`var'=(quarter==`var')
}
	

* winsorize variables
foreach var in cons  mortgageint durables  energy2  food  nondur nondurables  services totalexp3  expIS expNIS { 
	replace `var'=. if `var'<0 
	sum `var' [fw=fwt] if `var'>0, d
	replace `var'=r(p99) if `var'>r(p99) & `var'~=. & `var'>0
	replace `var'=r(p1)  if `var'<r(p1) & `var'~=. & `var'>0
	sum `var' [fw=fwt] if `var'>0, d
	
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
compress	
notes: "created by step001 - aggregate consumption data to quarterly frequency.do"	
capture cd "`path0'"
capture cd "`path1'"

save step001_temp, replace

	
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*	Construct quintiles of the data
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
use step001_temp, clear
egen tt=group(quarter)

foreach var in cons  mortgageint durables  energy2  food  nondur nondurables  services totalexp3  expIS expNIS /// 
			   R_cons  R_mortgageint R_durables  R_energy2  R_food  R_nondur R_nondurables  R_services R_totalexp3  R_expIS R_expNIS /// 
			   ES_cons  ES_mortgageint ES_durables  ES_energy2  ES_food  ES_nondur ES_nondurables  ES_services ES_totalexp3  ES_expIS ES_expNIS /// 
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


*foreach var in cons  nondur nondurables R_cons R_nondur R_nondurables ES_cons ES_nondur ES_nondurables   {
set more off
foreach var in nondur R_nondur ES_nondur   {

	noisily di "`var'"
	gen nqX_`var'=.

	quiet forvalues t1=79(1)203 {
		noisily di "quintiles: `var': `t1'"
		capture drop temp1
		capture xtile temp1=`var' if quarter==`t1'  [fw=fwt], nq(101)
		
		capture replace nqX_`var'=temp1 if  quarter==`t1' 

	}
	compress
}


drop tt	


notes: "created by step001 - aggregate consumption data to quarterly frequency.do"	
save step001, replace
