clear all
set more off

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

use "step001.dta", clear

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*		compute transition probabilities
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
* Notation
* pX_YZ_VAR
* X = transing between period t and t+X
* Y = transition from quintile Y
* Z = transition to   quintile Z
* VAR = transition probability is computed for variable VAR

tsset NEWIDunique quarter

* one-quarter ahead
foreach var in cons {
	noisily di "`var'"
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {
			gen byte p1_`v1'`v2'_`var'=(l.nq_`var'==`v1' & nq_`var'==`v2') if nq_`var'~=. & l.nq_`var'~=.
		}
		gen byte  p1_`v1'X_`var'=(l.nq_`var'==`v1' & nq_`var'~=.) if nq_`var'~=. & l.nq_`var'~=.
	}
}
compress	

* two quarter ahead
foreach var in cons {
	noisily di "`var'"
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {
			gen byte  p2_`v1'`v2'_`var'=(l2.nq_`var'==`v1' & nq_`var'==`v2') if nq_`var'~=. & l2.nq_`var'~=.
		}
		gen byte  p2_`v1'X_`var'=(l2.nq_`var'==`v1' & nq_`var'~=.) if nq_`var'~=. & l2.nq_`var'~=.
	}
}
compress
	
* three quarter ahead	
foreach var in cons {
	noisily di "`var'"
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {
			gen byte  p3_`v1'`v2'_`var'=(l3.nq_`var'==`v1' & nq_`var'==`v2') if nq_`var'~=. & l3.nq_`var'~=.
		}
		gen byte  p3_`v1'X_`var'=(l3.nq_`var'==`v1' & nq_`var'~=.) if nq_`var'~=. & l3.nq_`var'~=.
	}
}
compress
	
*%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*					collapse data
*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**** TRANSITION PROBABILITIES
quiet foreach var in cons {

noisily di "   collapsing data..."
collapse (mean) p?_??_`var' [fw=fwt], by(quarter)

* normalize transition probabilities to sum up to one
noisily di "   normalizing transition probabilities to sum up to one..."
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {
			replace  p3_`v1'`v2'_`var'=p3_`v1'`v2'_`var'/p3_`v1'X_`var'
			replace  p1_`v1'`v2'_`var'=p1_`v1'`v2'_`var'/p1_`v1'X_`var'
			replace  p2_`v1'`v2'_`var'=p2_`v1'`v2'_`var'/p2_`v1'X_`var'	
		}
	}
 
	sort  quarter
	compress
	save "step000_transition_probabilities_`var'.dta", replace
}

sort  quarter
compress

egen tt=fill(1(1)10)
tsset tt

*=========================================================================
*			 impute missing values for the break in 1986Q1
*=========================================================================

foreach var in cons  {
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {

			replace  p1_`v1'`v2'_`var'=(l.p1_`v1'`v2'_`var'+f.p1_`v1'`v2'_`var')/2 if tt==26 & p1_`v1'`v2'_`var'==.
			
			replace  p2_`v1'`v2'_`var'=(l.p2_`v1'`v2'_`var'+f.p2_`v1'`v2'_`var')/2 if tt==10 & p2_`v1'`v2'_`var'==.
			
			replace  p3_`v1'`v2'_`var'=(2/3*l.p3_`v1'`v2'_`var'+1/3*f2.p3_`v1'`v2'_`var') if tt==10 & p3_`v1'`v2'_`var'==.
			replace  p3_`v1'`v2'_`var'=(1/3*l2.p3_`v1'`v2'_`var'+2/3*f.p3_`v1'`v2'_`var') if tt==11 & p3_`v1'`v2'_`var'==.
			
			replace  p2_`v1'`v2'_`var'=(2/3*l.p2_`v1'`v2'_`var'+1/3*f2.p2_`v1'`v2'_`var') if tt==26 & p2_`v1'`v2'_`var'==.
			replace  p2_`v1'`v2'_`var'=(1/3*l2.p2_`v1'`v2'_`var'+2/3*f.p2_`v1'`v2'_`var') if tt==27 & p2_`v1'`v2'_`var'==.

			replace  p3_`v1'`v2'_`var'=(3/4*l.p3_`v1'`v2'_`var'+1/4*f3.p3_`v1'`v2'_`var')  if tt==26 & p3_`v1'`v2'_`var'==.
			replace  p3_`v1'`v2'_`var'=(2/4*l2.p3_`v1'`v2'_`var'+2/4*f2.p3_`v1'`v2'_`var') if tt==27 & p3_`v1'`v2'_`var'==.
			replace  p3_`v1'`v2'_`var'=(1/4*l3.p3_`v1'`v2'_`var'+3/4*f.p3_`v1'`v2'_`var')  if tt==28 & p3_`v1'`v2'_`var'==.
					
		}
	}
}

*=========================================================================
*** 					Misc. breaks in the data
*=========================================================================

foreach var in cons {
	foreach v1 in 1 2 3 4 5 {
		foreach v2 in 1 2 3 4 5 {
			* redesign of the sample in 1996Q3

			replace  p3_`v1'`v2'_`var'=(l.p3_`v1'`v2'_`var'+f.p3_`v1'`v2'_`var')/2 if tt==68 
			
			replace  p3_`v1'`v2'_`var'=(l.p3_`v1'`v2'_`var'+f.p3_`v1'`v2'_`var')/2 if tt==104

					
		}
	}
}

compress
save "CEXquarterly_transition_probabilities.dta", replace


	