'cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
wfcreate(wf=temp) q 1979Q4 2012Q4 

' import(type=stata) step003_aggregate @freq q 1979Q4 @smpl 1979Q4 2012Q4 
'import(type=excel) step003_aggregate.xlsx @freq q 1979Q4 @smpl 1979Q4 2012Q4 
import(type=text) step003_aggregate.csv @freq q 1979Q4 @smpl 1979Q4 2012Q4 

'Current levels
%str0=@wlookup("c_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

'Previous levels
%str0=@wlookup("p_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

'Differences
%str0=@wlookup("d_*") 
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
write(t=xls) step003_aggregate_gini.xls _gr01A
delete *gini*

group _gr01B1 *_p??_r_*_sa *_p9010_r_*_sa
write(t=xls) step003_aggregate_percentiles_r.xls _gr01B1
delete(noerr) *_p??_r_*_sa *_p9010_r_*_sa *_p??_r_*_sf *_p9010_r_*_sf

group _gr01B2 *_p??_lnes_*_sa *_p9010_lnes_*_sa
write(t=xls) step003_aggregate_percentiles_lnes.xls _gr01B2
delete(noerr) *_p??_lnes_*_sa *_p9010_lnes_*_sa *_p??_lnes_*_sf *_p9010_lnes_*_sf

group _gr01B3 *_p??_*_sa *_p9010_*_sa
write(t=xls) step003_aggregate_percentiles_all.xls _gr01B3
delete(noerr) *_p??_*_sa *_p9010_*_sa *_p??_*_sf *_p9010_*_sf

group _gr01C *_lnes_*_sa
write(t=xls) step003_aggregate_es.xls _gr01C
delete  *_lnes_*_sa   *_lnes_*_sf

group _gr01D *_r_*_sa
write(t=xls) step003_aggregate_r.xls _gr01D
delete  *_r_*_sa  *_r_*_sf

group _gr01E  *_ln*_sa
write(t=xls) step003_aggregate_all.xls _gr01E
delete  *_ln_*_sa
