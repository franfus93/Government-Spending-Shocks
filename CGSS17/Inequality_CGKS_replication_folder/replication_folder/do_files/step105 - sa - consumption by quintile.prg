' cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"

wfcreate(wf=temp) q 1979Q4 2012Q4 

' import(type=stata) step004_by_quintile @freq q 1979Q4 @smpl 1979Q4 2012Q4 
'import(type=excel)  step004_by_quintile.xls @freq q 1979Q4 @smpl 1979Q4 2012Q4 
import(type=text) step004_by_quintile.csv @freq q 1979Q4 @smpl 1979Q4 2012Q4 

' impute missing values for residual inequality
%str0=@wlookup("c_*") 
smpl 1982Q1 1982Q1
for %y2 {%str0}
	genr {%y2}=({%y2}(1)+{%y2}(-1))/2
next

%str0=@wlookup("d_*") 
smpl 1982Q1 1982Q1
for %y2 {%str0}
	genr {%y2}=({%y2}(1)+{%y2}(-1))/2
next

smpl @all
'Current levels
%str0=@wlookup("c_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

'Differences
%str0=@wlookup("d_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next



'====================================================

smpl 1980Q1 2008Q4

delete p_*

genr a_p10_r_aaa_sa=1
group _gr01B1 *_p10_r_*_sa  *_p10_lnes_*_sa 
write(t=xls) step004_quintile_B1.xls _gr01B1
delete(noerr)  *_p10_r_*_sa  *_p10_lnes_*_sa 

genr a_p25_r_aaa_sa=1
group _gr01B2 *_p25_r_*_sa  *_p25_lnes_*_sa 
write(t=xls) step004_quintile_B2.xls _gr01B2
delete(noerr)  *_p25_r_*_sa  *_p25_lnes_*_sa 

genr a_p50_r_aaa_sa=1
group _gr01B3 *_p50_r_*_sa  *_p50_lnes_*_sa 
write(t=xls) step004_quintile_B3.xls _gr01B3
delete(noerr)  *_p50_r_*_sa  *_p50_lnes_*_sa 

genr a_p75_r_aaa_sa=1
group _gr01B4 *_p75_r_*_sa  *_p75_lnes_*_sa 
write(t=xls) step004_quintile_B4.xls _gr01B4
delete(noerr)  *_p75_r_*_sa  *_p75_lnes_*_sa 

genr a_p90_r_aaa_sa=1
group _gr01B5 *_p90_r_*_sa  *_p90_lnes_*_sa 
write(t=xls) step004_quintile_B5.xls _gr01B5
delete(noerr)  *_p90_r_*_sa  *_p90_lnes_*_sa 

genr a_p9010_r_aaa_sa=1
group _gr01B6 *_p9010_r_*_sa  *_p9010_lnes_*_sa 
write(t=xls) step004_quintile_B6.xls _gr01B6
delete(noerr)  *_p9010_r_*_sa  *_p9010_lnes_*_sa 

genr a_mean_r_aaa_sa=1
group _gr01B7 *_mean_r_*_sa  *_mean_lnes_*_sa 
write(t=xls) step004_quintile_B7.xls _gr01B7
delete(noerr)  *_mean_r_*_sa  *_mean_lnes_*_sa 

genr a_iqr_r_aaa_sa=1
group _gr01B8 *_iqr_r_*_sa  *_iqr_lnes_*_sa 
write(t=xls) step004_quintile_B8.xls _gr01B8
delete(noerr)  *_iqr_r_*_sa  *_iqr_lnes_*_sa 

genr a_sd_r_aaa_sa=1
group _gr01B9 *_sd_r_*_sa  *_sd_lnes_*_sa 
write(t=xls) step004_quintile_B9.xls _gr01B9
delete(noerr)  *_sd_r_*_sa  *_sd_lnes_*_sa 

'====================================================
genr a_p10_aaa_sa=1
group _gr01A1 *_p10_*_sa 
write(t=xls) step004_quintile_A1.xls _gr01A1

genr a_p25_aaa_sa=1
group _gr01A2 *_p25_*_sa 
write(t=xls) step004_quintile_A2.xls _gr01A2

genr a_p50_aaa_sa=1
group _gr01A3 *_p50_*_sa  
write(t=xls) step004_quintile_A3.xls _gr01A3

genr a_p75_aaa_sa=1
group _gr01A4 *_p75_*_sa 
write(t=xls) step004_quintile_A4.xls _gr01A4

genr a_p90_aaa_sa=1
group _gr01A5 *_p90_*_sa 
write(t=xls) step004_quintile_A5.xls _gr01A5

genr a_p9010_aaa_sa=1
group _gr01A6 *_p9010_*_sa 
write(t=xls) step004_quintile_A6.xls _gr01A6

genr a_mean_aaa_sa=1
group _gr01A7 *_mean_*_sa 
write(t=xls) step004_quintile_A7.xls _gr01A7

genr a_iqr_aaa_sa=1
group _gr01A8 *_iqr_*_sa 
write(t=xls) step004_quintile_A8.xls _gr01A8

genr a_sd_aaa_sa=1
group _gr01A9 *_sd_*_sa 
write(t=xls) step004_quintile_A9.xls _gr01A9
