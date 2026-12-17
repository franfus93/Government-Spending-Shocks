* Inequality.do : Computes evolution of inequality from the CEX 1980-2009.
* Focus on residual inequality

clear all
set more off
local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"




*============================================================================
*		Cohort A: January, April, July, October
*============================================================================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

unzipfile CGK_Expenditures.zip

use "CGK_Expenditures.dta", clear

erase CGK_Expenditures.dta 

capture cd "`path0'"
capture cd "`path1'"

gen day = dofm(date)
format day %td

*** month of the intereview
gen day1 = dofm(intdate)
format day1 %td
gen quarter = qofd(day1)
gen MM=month(day1)
keep if MM==1 | MM==4 | MM==7 | MM==10

*** set income to missing for interviews 3 and 4
*** keep only income information for the incoming interview (2) and outgoing interview (5)
gen flag=1

collapse (sum) cons  totalexp3 (sum) flag (max) fwt , by(NEWIDunique intdate)

gen day = dofm(intdate)
format day %td

gen quarter = qofd(day)
format quarter %tq
          
tab flag 

* drop households with less than 3 monthly expenditures due to calendar quarter matching
drop if flag!=3 
drop flag

tsset NEWIDunique quarter

* winsorize vairables
foreach var in cons  totalexp3 { 
	replace `var'=. if `var'<0 
	sum `var' [fw=fwt] if `var'>0, d
	replace `var'=r(p99) if `var'>r(p99) & `var'~=. & `var'>0
	replace `var'=r(p1)  if `var'<r(p1) & `var'~=. & `var'>0
	sum `var' [fw=fwt] if `var'>0, d
	
	* create logs of variables
	gen LN`var'=log(`var')

}

compress	
foreach var in cons totalexp3 LNcons LNtotalexp3 {
	rename `var' `var'A
}
	
notes: "created by step001: cohort A.do"	
save step001_cohortA, replace



*============================================================================
*		Cohort B: February, May, Aug, November
*============================================================================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

unzipfile CGK_Expenditures.zip

use "CGK_Expenditures.dta", clear

erase CGK_Expenditures.dta 

capture cd "`path0'"
capture cd "`path1'"

gen day = dofm(date)
format day %td

*** month of the intereview
gen day1 = dofm(intdate)
format day1 %td
gen quarter = qofd(day1)
gen MM=month(day1)
keep if MM==2 | MM==5 | MM==8 | MM==11

*** set income to missing for interviews 3 and 4
*** keep only income information for the incoming interview (2) and outgoing interview (5)
gen flag=1

collapse (sum) cons  totalexp3 (sum) flag (max) fwt , by(NEWIDunique intdate)

gen day = dofm(intdate)
format day %td

gen quarter = qofd(day)
format quarter %tq
          
tab flag 

* drop households with less than 3 monthly expenditures due to calendar quarter matching
drop if flag!=3 
drop flag

tsset NEWIDunique quarter

* winsorize vairables
foreach var in cons  totalexp3 { 
	replace `var'=. if `var'<0 
	sum `var' [fw=fwt] if `var'>0, d
	replace `var'=r(p99) if `var'>r(p99) & `var'~=. & `var'>0
	replace `var'=r(p1)  if `var'<r(p1) & `var'~=. & `var'>0
	sum `var' [fw=fwt] if `var'>0, d
	
	* create logs of variables
	gen LN`var'=log(`var')

}


compress	
notes: "created by step001: cohort B.do"	
foreach var in cons totalexp3 LNcons LNtotalexp3 {
	rename `var' `var'B
}

save step001_cohortB, replace

	

*============================================================================
* 		Cohort C: March, June, September, December
*============================================================================
capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"

unzipfile CGK_Expenditures.zip

use "CGK_Expenditures.dta", clear

erase CGK_Expenditures.dta 

capture cd "`path0'"
capture cd "`path1'"

gen day = dofm(date)
format day %td

*** month of the intereview
gen day1 = dofm(intdate)
format day1 %td
gen quarter = qofd(day1)
gen MM=month(day1)
keep if MM==3 | MM==6 | MM==9 | MM==12

*** set income to missing for interviews 3 and 4
*** keep only income information for the incoming interview (2) and outgoing interview (5)
gen flag=1

collapse (sum) cons  totalexp3 (sum) flag (max) fwt , by(NEWIDunique intdate)

gen day = dofm(intdate)
format day %td

gen quarter = qofd(day)
format quarter %tq
          
tab flag 

* drop households with less than 3 monthly expenditures due to calendar quarter matching
drop if flag!=3 
drop flag

tsset NEWIDunique quarter

* winsorize vairables
foreach var in cons  totalexp3 { 
	replace `var'=. if `var'<0 
	sum `var' [fw=fwt] if `var'>0, d
	replace `var'=r(p99) if `var'>r(p99) & `var'~=. & `var'>0
	replace `var'=r(p1)  if `var'<r(p1) & `var'~=. & `var'>0
	sum `var' [fw=fwt] if `var'>0, d
	
	* create logs of variables
	gen LN`var'=log(`var')

}

compress	
foreach var in cons totalexp3 LNcons LNtotalexp3 {
	rename `var' `var'C
}

notes: "created by step001: cohort C.do"	
save step001_cohortC, replace

	
