"""
bvar_joint_search_no_nx.py
Informationally sufficient VARs without factors and WITHOUT net exports (from bvar_joint_search.py, stage 1),
re-estimated with Minnesota prior tightness 0.4 (and 0.2 for comparison), 1,000 draws, 4 lags.
Output: Tables/Table_BVAR_Joint_Search_NoNX.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('bvar_joint_search.py').read(); exec(s[s.index("import warnings"):s.index("def suffp")])
s1=pd.read_csv('Tables/Table_BVAR_Joint_Search_Stage1.csv'); s1["extras"]=s1.extras.fillna(""); s1=s1[~s1.extras.str.split().apply(lambda z:"NX" in z)]
print(len(s1),"sufficient specifications without net exports",flush=True); rng=np.random.default_rng(424242); rows=[]
for _,c in s1.iterrows():
    sub=c.extras.split(); mv=MEAS3[c.inequality]; cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]
    for lam in (0.2,0.4):
        irf,_=minnesota_irf(d[cols].to_numpy(float),int(c.lags),lam,1000); r={"lags":int(c.lags),"inequality":c.inequality,"extras":c.extras,"n":len(cols),"min_sufficiency_p":c.min_sufficiency_p,"rate":c.rate,"lambda":lam}
        r.update(stats(irf,cols,mv,c.rate)); rows.append(r)
    pd.DataFrame(rows).to_csv('Tables/Table_BVAR_Joint_Search_NoNX.csv',index=False)
print("done")
