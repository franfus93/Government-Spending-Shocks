clear all
set more off

local path2="C:\Dropbox\Inequality and Business Cycles\replication_folder\do_files"

do "`path2'\step751 - Appendix Figure 8 - consumption - gini - stacked.do"
do "`path2'\step752 - Appendix Figure 8 - consumption - p9010 - stacked.do"
do "`path2'\step753 - Appendix Figure 8 - consumption - st dev - stacked.do"
do "`path2'\step754 - Appendix Figure 8 - expenditure - gini - stacked.do"
do "`path2'\step755 - Appendix Figure 8 - expenditure - p9010 - stacked.do"
do "`path2'\step756 - Appendix Figure 8 - expenditure - st dev - stacked.do"

graph combine cons_sd cons_gini cons_p9010 exp_sd exp_gini exp_p9010 , rows(2) imargin(tiny)
