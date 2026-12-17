clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
capture cd "`path0'"

local path1="/accounts/projects/irisales/JME2/workfiles"
capture cd "`path1'"

local path_graphs="C:\Dropbox\Inequality and Business Cycles\replication_folder\figures"

use all_CEX_data_short, clear

joinby year quarter using "macro_data_all" , unmatched(master)


***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel A
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
matrix A=(0, 0, 0 \ 0, 0, 0\ 0, 0 , 0 \ 0, 0, 0)

local col0=1
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	corr C_SD_LN`var'_SA C_GINI_`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local col0=2
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	corr C_SD_LN`var'_SA C_P9010_LN`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local col0=3
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	corr C_GINI_`var'_SA C_P9010_LN`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}
	
matrix li A, format(%3.2f)

***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel B
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

matrix A=(0, 0, 0 \ 0, 0, 0\ 0, 0 , 0 \ 0, 0, 0\ 0, 0, 0\ 0, 0, 0)

local col0=1
local row0=1
local indic="SD_LN"
local base0="YBTIMP2"
foreach var in  SALARYIMP TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="SALARYIMP"
foreach var in   TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="TOTALEXP3"
foreach var in    CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

*~~~~~~~~~~~~~~`
local col0=2
local row0=1
local indic="GINI_"
local base0="YBTIMP2"
foreach var in  SALARYIMP TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="SALARYIMP"
foreach var in   TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="TOTALEXP3"
foreach var in    CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

*~~~~~~~~~~~~~~`
local col0=3
local row0=1
local indic="P9010_LN"
local base0="YBTIMP2"
foreach var in  SALARYIMP TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="SALARYIMP"
foreach var in   TOTALEXP3 CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

local base0="TOTALEXP3"
foreach var in    CONS {
	corr C_`indic'`base0'_SA C_`indic'`var'_SA
	matrix A[`row0',`col0']=r(rho)
	local row0=`row0'+1
}

matrix li A, format(%3.2f)

***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel C
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

matrix A=(0, 0, 0 \ 0, 0, 0\ 0, 0 , 0 \ 0, 0, 0)

local col0=1
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	sum C_SD_LN`var'_SA 
	matrix A[`row0',`col0']=r(sd)
	local row0=`row0'+1
}

local col0=2
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	sum C_GINI_`var'_SA
	matrix A[`row0',`col0']=r(sd)
	local row0=`row0'+1
}

local col0=3
local row0=1
foreach var in YBTIMP2 SALARYIMP TOTALEXP3 CONS {
	sum C_P9010_LN`var'_SA
	matrix A[`row0',`col0']=r(sd)
	local row0=`row0'+1
}
	
matrix li A, format(%4.3f)
