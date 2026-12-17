' cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"

wfcreate(wf=temp) q 1979Q4 2012Q4 

' import(type=stata) step005_aggregate @freq q 1979Q4 @smpl 1979Q4 2012Q4 
'import(type=excel) step005_aggregate.xls @freq q 1979Q4 @smpl 1979Q4 2012Q4 
import(type=text) step005_aggregate.csv @freq q 1979Q4 @smpl 1979Q4 2012Q4 

smpl 1980Q1 2003Q3 2006Q1 @last
equation _eq01.ls c_p9010_lnincomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_P9010_lnBUSINESS C_P9010_lnSALARY C_P9010_lnOTHERINC C_P9010_lnFINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq02.ls c_sd_lnincomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_sd_lnBUSINESS C_sd_lnSALARY C_sd_lnOTHERINC C_sd_lnFINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq03.ls c_gini_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_gini_BUSINESS C_gini_SALARY C_gini_OTHERINC C_gini_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq04.ls c_gini2_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_gini2_BUSINESS C_gini2_SALARY C_gini2_OTHERINC C_gini2_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

'~~~~~~~~~~~~~~~~~~~~~~~~~`
equation _eq01A.ls c_p9010_lnes_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_P9010_lnes_BUSINESS C_P9010_lnes_SALARY C_P9010_lnes_OTHERINC C_P9010_lnes_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq02A.ls c_sd_lnes_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_sd_lnes_BUSINESS C_sd_lnes_SALARY C_sd_lnes_OTHERINC C_sd_lnes_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq03A.ls c_gini_es_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_gini_es_BUSINESS C_gini_es_SALARY C_gini_es_OTHERINC C_gini_es_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq04A.ls c_gini2_es_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_gini2_es_BUSINESS C_gini2_es_SALARY C_gini2_es_OTHERINC C_gini2_es_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

'~~~~~~~~~~~~~~~~~~~~~~~~~`
equation _eq01B.ls c_p9010_r_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_P9010_r_BUSINESS C_P9010_r_SALARY C_P9010_r_OTHERINC C_P9010_r_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

equation _eq02B.ls c_sd_r_incomebtimp C @SEAS(2) @SEAS(3) @SEAS(4) @TREND C_sd_r_BUSINESS C_sd_r_SALARY C_sd_lnes_OTHERINC C_sd_r_FINANCE C_MEAN_lnBUSINESS C_MEAN_lnSALARY C_MEAN_lnOTHERINC C_MEAN_lnFINANCE

'~~~~~~~~~~~~~~~~~~~~~~~~~`

smpl 2003Q4 2005Q4
 _eq01.fit C_P9010_LNYBTIMP2
 _eq02.fit C_SD_LNYBTIMP2
 _eq03.fit c_gini_Ybtimp2
 _eq04.fit c_gini2_Ybtimp2

 _eq01A.fit c_p9010_lnes_Ybtimp2 
 _eq02A.fit c_sd_lnes_Ybtimp2
 _eq03A.fit c_gini_es_Ybtimp2
 _eq04A.fit c_gini2_es_Ybtimp2

 _eq01B.fit c_p9010_r_Ybtimp2 
 _eq02B.fit c_sd_r_Ybtimp2


smpl @all


for %y1 p10 p50 p90 p9010  sd mean
		rename c_{%y1}_LNincomebt c_{%y1}_LNYBT
		rename c_{%y1}_LNincomebtimp c_{%y1}_LNYBTimp

		rename c_{%y1}_LNincomeAt c_{%y1}_LNYAT
		rename c_{%y1}_LNincomeatimp c_{%y1}_LNYATimp

		rename c_{%y1}_LNES_incomebt c_{%y1}_LNES_YBT
		rename c_{%y1}_LNES_incomebtimp c_{%y1}_LNES_YBTimp

		rename c_{%y1}_LNES_incomeAt c_{%y1}_LNES_YAT
		rename c_{%y1}_LNES_incomeatimp c_{%y1}_LNES_YATimp
next

for %y1 gini gini2 
		rename c_{%y1}_incomebt c_{%y1}_YBT
		rename c_{%y1}_incomebtimp c_{%y1}_YBTimp

		rename c_{%y1}_incomeAt c_{%y1}_YAT
		rename c_{%y1}_incomeatimp c_{%y1}_YATimp

		rename c_{%y1}_ES_incomebt c_{%y1}_ES_YBT
		rename c_{%y1}_ES_incomebtimp c_{%y1}_ES_YBTimp

		rename c_{%y1}_ES_incomeAt c_{%y1}_ES_YAT
		rename c_{%y1}_ES_incomeatimp c_{%y1}_ES_YATimp
next

for %y1 p10 p50 p90 p9010  sd mean
		rename c_{%y1}_R_incomebt c_{%y1}_R_YBT
		rename c_{%y1}_R_incomebtimp c_{%y1}_R_YBTimp

		rename c_{%y1}_R_incomeAt c_{%y1}_R_YAT
		rename c_{%y1}_R_incomeatimp c_{%y1}_R_YATimp
 next
 
'stop 
'Current levels
%str0=@wlookup("c_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11") 
next



genr LNAAAA_SA=1
genr A_lnes_AA_SA=1
genr A_P10_SA=1
genr A_P10_SA=1
genr A_GINI_SA=1
genr A_P10_LNES_AAA_SA=1
genr A_P10_R_AAA_SA=1
genr A_R_AAA_SA=1

smpl 1980Q1 2008Q4

group _gr01A *gini*_sa
write(t=xls) step005_aggregate_gini.xls _gr01A
delete *gini*

group _gr01B1 *_p??_r_*_sa *_p9010_r_*_sa
write(t=xls) step005_aggregate_percentiles_r.xls _gr01B1
delete(noerr) *_p??_r_*_sa *_p9010_r_*_sa *_p??_r_*_sf *_p9010_r_*_sf

group _gr01B2 *_p??_lnes_*_sa *_p9010_lnes_*_sa
write(t=xls) step005_aggregate_percentiles_lnes.xls _gr01B2
delete(noerr) *_p??_lnes_*_sa *_p9010_lnes_*_sa *_p??_lnes_*_sf *_p9010_lnes_*_sf

group _gr01B3 *_p??_*_sa *_p9010_*_sa
write(t=xls) step005_aggregate_percentiles_all.xls _gr01B3
delete(noerr) *_p??_*_sa *_p9010_*_sa *_p??_*_sf *_p9010_*_sf

group _gr01C *_lnes_*_sa
write(t=xls) step005_aggregate_es.xls _gr01C
delete  *_lnes_*_sa   *_lnes_*_sf

group _gr01D *_r_*_sa
write(t=xls) step005_aggregate_r.xls _gr01D
delete  *_r_*_sa  *_r_*_sf

group _gr01E  *_ln*_sa
write(t=xls) step005_aggregate_all.xls _gr01E
'delete  *_ln_*_sa
