"""
two_candidates_consumption_measures.py
The two candidate specifications (FAVAR A, tightness 0.2; BVAR V1, tightness 0.4) with five consumption measures:
nondurables + services, nondurables, services, total (data.xlsx), durables. News shock, inequality = standard
deviation, 4 lags, 1981Q4-2019Q4, 5,000 draws, sufficiency re-tested.
Output: Tables/Table_Two_Candidates_Consumption_Measures.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
CM={"nondurables + services":"C_ndsv","nondurables":"C_nd","services":"C_sv","total":"CONS","durables":"C_dur"}
SP={"FAVAR A":(["SUR","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],0.2),"BVAR V1":(["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"],[],0.4)}
rng=np.random.default_rng(454545); rows=[]; mv="C_SD_LNCONS_SA"
for lab,(sub,pcs,lam) in SP.items():
    for cn,cv in CM.items():
        cols=["FEDGOV","FYm","F","GDP",cv]+sub+[mv]+pcs; t=suff3(cols,len(pcs)); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000); s=cols.index("F")
        r={"model":lab,"consumption":cn,"rejections":sum(int((t[k]<0.1).sum()) for k in t),"tests":3*len(t["news"])}
        for v,l in [(mv,"ineq"),(cv,"c"),("GDP","y"),("FED_FUNDS","rate")]:
            z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
        rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Two_Candidates_Consumption_Measures.csv',index=False)
        print(f"{lab} {cn:22s} rej {r['rejections']}/{r['tests']} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
