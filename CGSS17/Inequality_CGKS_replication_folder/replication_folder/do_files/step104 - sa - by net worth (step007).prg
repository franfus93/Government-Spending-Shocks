' cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"

wfcreate(wf=temp) q 1979Q4 2012Q4 

'import(type=stata) step007_means_by_age_all @freq q 1979Q4 @smpl 1979Q4 2012Q4 
'import(type=excel) step007_means_by_age_all.xls @freq q 1979Q4 @smpl 1979Q4 2012Q4 
import(type=text) step007_means_by_age.csv  @freq q 1979Q4 @smpl 1979Q4 2012Q4 


%str0=@wlookup("LN*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

%str0=@wlookup("R*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

genr LNAAAA_SA=1
genr LNES_AAAA_SA=1
genr R_AAAA_SA=1


smpl 1980Q1 2008Q4

group _gr01A LNES_*_sa
write(t=xls) step007_means_by_age_ES.xls _gr01A
delete LNES_*

group _gr01B R_*_sa
write(t=xls) step007_means_by_age_R.xls _gr01B
delete R_*

group _gr01C LN*_sa
write(t=xls) step007_means_by_age_all.xls _gr01C
