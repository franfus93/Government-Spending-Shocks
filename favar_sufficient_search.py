"""
favar_sufficient_search.py
Search over FAVAR specifications with the SPF GDP growth forecast ordered before unpurged F(1,4).
Order: spending, GDP forecast, F(1,4), GDP, consumption ND+S, extra observables, inequality (s.d.), factors.
Extra observables: every subset of up to four of: federal surplus, bond yield, fed funds rate, real exchange
rate, real corporate profits, consumer confidence, S&P 500, CPI inflation, unemployment rate. Factors: 1 to 5.
A specification is kept if (i) it contains an interest rate and (ii) it is informationally sufficient: none of
the three shocks (surprise, macro news, spending news) is predicted at the 10% level by 1-4 lags of any of the
remaining FRED-QD factors (seven in total).
Kept specifications: Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 600 draws each.
Output: Tables/Table_FAVAR_Sufficient_Search.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
POOL=["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S","SP500","CPIAUCSL_CH1","UNRATE"]
assert d[POOL].notna().all().all(), d[POOL].isna().sum()
mv="C_SD_LNCONS_SA"; cand=[]; n=0
for k in range(1,6):
    for m in range(0,5):
        for sub in itertools.combinations(POOL,m):
            n+=1; cols=["FEDGOV","FY","F","GDP","C_ndsv"]+list(sub)+[mv]+[f"PC{i+1}" for i in range(k)]; t=suff3(cols,k)
            rj=[int((t[x]<0.10).sum()) for x in ("surprise","macro","news")]
            if sum(rj)==0 and ("x10YBOND" in sub or "FED_FUNDS" in sub): cand.append((k,sub,min(t[x].min() for x in t)))
print(n,"specifications;",len(cand),"sufficient for all three shocks with an interest rate",flush=True)
rng=np.random.default_rng(323232); rows=[]; t0=time.time()
for i,(k,sub,minp) in enumerate(cand):
    cols=["FEDGOV","FY","F","GDP","C_ndsv"]+list(sub)+[mv]+[f"PC{j+1}" for j in range(k)]; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,600)
    rate="x10YBOND" if "x10YBOND" in sub else "FED_FUNDS"; r={"factors":k,"extras":" ".join(sub),"n":len(cols),"min_sufficiency_p":minp,"rate":rate}
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
            z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,4,8): r[f"{sname}_{l}_h{kk}"],r[f"{sname}_{l}_lo_h{kk}"],r[f"{sname}_{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{sname}_{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{sname}_{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r)
    if i%20==0: pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Sufficient_Search.csv',index=False); print(i,round(time.time()-t0),flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Sufficient_Search.csv',index=False); print("done",len(rows),round(time.time()-t0))
