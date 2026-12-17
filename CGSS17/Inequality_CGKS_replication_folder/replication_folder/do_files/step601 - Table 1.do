*** This file produces Table 1 and Appendix Table 1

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

capture drop dlnPGDP
gen dlnPGDP=d.lnPGDP*400
foreach var in C_SD_LNYBTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA ///
				C_GINI_YBTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA ///
				C_P9010_LNYBTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA ///
				dlnPGDP UE FFR {
				
				capture drop Y
				tsfilter hp Y = `var' if year>=1979 & year<2008, smooth(1600)
				
				replace `var'=Y
}				

***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel A
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
corr dlnPGDP C_SD_LNYBTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA 
corr dlnPGDP C_GINI_YBTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA 
corr dlnPGDP C_P9010_LNYBTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA 

***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel B
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
corr UE C_SD_LNYBTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA 
corr UE C_GINI_YBTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA 
corr UE C_P9010_LNYBTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA 

***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*** 							Panel C
***~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
corr FFR C_SD_LNYBTIMP2_SA C_SD_LNSALARYIMP_SA C_SD_LNTOTALEXP3_SA C_SD_LNCONS_SA
corr FFR C_GINI_YBTIMP2_SA C_GINI_SALARYIMP_SA C_GINI_TOTALEXP3_SA C_GINI_CONS_SA 
corr FFR C_P9010_LNYBTIMP2_SA C_P9010_LNSALARYIMP_SA C_P9010_LNTOTALEXP3_SA C_P9010_LNCONS_SA 

