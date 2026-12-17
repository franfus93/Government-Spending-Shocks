clear all
set more off
 
local path0="C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
local path1="/accounts/projects/irisales/JME2/workfiles"

capture cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\source_files"
capture cd "/accounts/projects/irisales/JME2/source_files"
	
*==========================================================
* import daily data and aggregate to quarterly frequency
*==========================================================

import excel JMEinequality.xls , ///
	sheet(Daily) cellrange(A1) firstrow clear

gen year=year(DATE)
gen quarter=quarter(DATE)
collapse (mean) DGS10 SP500, by(year quarter)
compress
save daily, replace

*==========================================================
* import monthly data and aggregate to quarterly frequency
*==========================================================

import excel JMEinequality.xls , ///
	sheet(Monthly) cellrange(A1) firstrow clear

gen year=year(DATE)
gen quarter=quarter(DATE)
collapse (mean) CSUSHPISA FEDFUNDS PCEDGC96 UNRATE SPASTT01USM661N, by(year quarter)
compress
save monthly, replace

*==========================================================
* import quarterly data 
*==========================================================

import excel JMEinequality.xls , ///
	sheet(Quarterly) cellrange(A1) firstrow clear

gen year=year(DATE)
gen quarter=quarter(DATE)

joinby year quarter using daily, unmatched(both)
tab year _merge
drop _merge

joinby year quarter using monthly, unmatched(both)
tab year _merge
drop _merge

*==========================================================
* rename variables
*==========================================================


gen lnGDP=log(GDPC1)
gen lnConsumption=log(PCECC96)
gen lnInvestment=log(GPDIC96)
gen UE=UNRATE
gen lnPGDP=log(GDPDEF)

gen lnSP500=log(SPASTT01USM661N)
gen FFR=FEDFUNDS
* gen DGS10=DGS10
gen lnHousePrice=log(CSUSHPISA)
gen lnHousePrice2=log(USSTHPI)
gen lnBusinessIncome=log((PROPINC+CP)/GDPDEF)
gen lnWagesSalaries=log(A576RC1Q027SBEA/GDPDEF)
gen lnFinancialIncome=log(W210RC1Q027SBEA/GDPDEF)
gen lnTransferIncome=log(A577RC1Q027SBEA/GDPDEF)
gen lnDurables=log(PCDG/GDPDEF)
gen lnNonDurables=log(PCND/GDPDEF)
gen lnServices=log(PCESV/GDPDEF)

gen lnBusinessIncomeN=log(PROPINC+CP)
gen lnWagesSalariesN=log(A576RC1Q027SBEA)
gen lnFinancialIncomeN=log(W210RC1Q027SBEA)
gen lnTransferIncomeN=log(A577RC1Q027SBEA)

keep year quarter ln* UE FFR DGS10

sort year quarter
egen t=fill(1(1)10)
tsset t

foreach var in lnGDP lnConsumption lnInvestment lnPGDP lnSP500 ///
	lnHousePrice lnHousePrice2 lnBusinessIncome lnWagesSalaries ///
	lnFinancialIncome lnTransferIncome ///
	lnDurables lnNonDurables lnServices ///
	lnBusinessIncomeN  lnWagesSalariesN lnFinancialIncomeN lnTransferIncomeN ///
	{
	gen d`var'=d.`var'*100
	}
	
compress
notes: "step101 - import macro data"

capture cd "`path0'"
capture cd "`path1'"

save macro_data_all, replace
