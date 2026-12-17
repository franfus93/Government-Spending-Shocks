*** compute OECD equivlance scale
* The OECD equivalence scale assigns a value of 1.0 to the head of the household, 
* a value of 0.7 to each additional adult (17+), and a value of 0.5 to each child.

local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"


capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"
unzipfile FMLY.zip

use FMLY.dta, clear

erase FMLY.dta 

gen day = dofm(intdate)
format day %td
gen quarter = qofd(day)
format quarter %tq

collapse (max)  AGE_REF EDUC_REF  FAM_SIZE  NO_EARNR PERSLT18 PERSOT64 REF_RACE SEX_REF, by(NEWIDunique quarter)

replace PERSLT18=FAM_SIZE-1 if PERSLT18>=FAM_SIZE & FAM_SIZE~=. & PERSLT18~=. // those are HHs wit head age 16 or 1y
gen OECD_ES=1+0.5*(FAM_SIZE-1)+0.2*(FAM_SIZE-PERSLT18)

capture cd "`path0'"
capture cd "`path1'"
save FMLY_short_quarterly.dta, replace



