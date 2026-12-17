'cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
wfcreate(wf=temp) q 1979Q4 2012Q4 

' import(type=stata) step002 @freq q 1979Q4 @smpl 1979Q4 2012Q4 
'import(type=excel) CEXquarterly_trans_prob @freq q 1979Q4 @smpl 1979Q4 2012Q4 
import(type=text) CEXquarterly_trans_prob.csv @freq q 1979Q4 @smpl 1979Q4 2012Q4 

delete *_1x_*
delete *_2x_*
delete *_3x_*
delete *_4x_*
delete *_5x_*

smpl @all

'one quarter ahead
%str0=@wlookup("p1_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

'two quarter ahead
%str0=@wlookup("p2_*") 
for %y2 {%str0}
	{%y2}.x12(mode=a,save="d10 d11")
next

'=======================================
smpl 1980Q1 2008Q4

genr  	p1_11_aaa_sa=1
group _gr01C p1_*_*_sa 
write(t=xls) step002_all_.xls _gr01C
