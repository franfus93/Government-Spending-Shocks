"""
bvar_sufficient_search.py
Search over VARs WITHOUT factors, with the SPF GDP growth forecast (mean-based, built like F(1,4)) ordered before
unpurged F(1,4). Order: spending, GDP growth forecast, F(1,4), GDP, consumption ND+S, extra observables,
inequality (s.d.). Extra observables: every subset of up to six of: federal surplus, bond yield, fed funds rate,
real exchange rate, real corporate profits, consumer confidence, S&P 500, CPI inflation, unemployment rate,
investment, real wage, net exports.
A specification is kept if it contains an interest rate and is informationally sufficient: none of the three
shocks (surprise, GDP forecast, spending news) is predicted at the 10% level by 1-4 lags of any of the seven
FRED-QD factors (28 tests per shock).
Kept specifications: Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 500 draws each.
Output: Tables/Table_BVAR_Sufficient_Search.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left"); assert d.FYm.notna().all()
POOL=[c for c in ["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S","SP500","CPIAUCSL_CH1","UNRATE","LINV","LWAGE","NX"] if c in d.columns and d[c].notna().all()]; print("pool:",POOL)
mv="C_SD_LNCONS_SA"; cand=[]; n=0; t0=time.time()
for m in range(0,7):
    for sub in itertools.combinations(POOL,m):
        if not ("x10YBOND" in sub or "FED_FUNDS" in sub): continue
        n+=1; cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+list(sub)+[mv]; t=suff3(cols,0)
        rj=[int((t[k]<0.10).sum()) for k in ("surprise","macro","news")]
        if sum(rj)==0: cand.append((sub,min(t[k].min() for k in t)))
print(n,"specifications with an interest rate;",len(cand),"informationally sufficient for all three shocks; time",round(time.time()-t0),flush=True)
rng=np.random.default_rng(383838); rows=[]
for i,(sub,minp) in enumerate(cand):
    cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+list(sub)+[mv]; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,500)
    rate="FED_FUNDS" if "FED_FUNDS" in sub else "x10YBOND"; r={"extras":" ".join(sub),"n":len(cols),"min_sufficiency_p":minp,"rate":rate}
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
            z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,2,4,8): r[f"{sname}_{l}_h{kk}"],r[f"{sname}_{l}_lo_h{kk}"],r[f"{sname}_{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{sname}_{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{sname}_{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r)
    if i%25==0: pd.DataFrame(rows).to_csv('Tables/Table_BVAR_Sufficient_Search.csv',index=False); print(i,round(time.time()-t0),flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_BVAR_Sufficient_Search.csv',index=False); print("done",len(rows),round(time.time()-t0))
