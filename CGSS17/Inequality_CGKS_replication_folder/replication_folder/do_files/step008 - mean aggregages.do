clear all
set more off
set matsize 11000

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "`path0'"
capture cd "`path1'"


use step001.dta

tsset    NEWIDunique quarter
capture drop tt
egen tt=group(quarter)
tsset    NEWIDunique quarter

collapse (mean) cons [fw=fwt], by(tt)
 
save step008, replace 
