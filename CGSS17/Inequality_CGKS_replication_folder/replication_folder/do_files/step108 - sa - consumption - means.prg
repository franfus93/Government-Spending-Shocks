' cd "C:\Dropbox\Inequality and Business Cycles\JME Revision\Code_2016_01_27\workfiles"
cd "C:\Dropbox\Inequality and Business Cycles\replication_folder\workfiles"
wfcreate(wf=temp) q 1979Q4 2012Q4 

import(type=text) step008.csv @freq q 1979Q4 @smpl 1979Q4 2012Q4 

smpl 1980Q1 @last

cons.x12(mode=m,save="d10 d11") 

smpl 1980Q1 2008Q4

group _gr01A cons_sa
write(t=xls) step008_SA.xls _gr01A
