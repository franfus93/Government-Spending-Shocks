"""
impact_consumption_search.py
Search for informationally sufficient VARs (no factors) in which consumption falls ON IMPACT after a spending news shock.
Dimensions
  news measure : (a) F(1,4) with the SPF GDP growth forecast ordered before it [baseline identification]
                 (b) F(1,4) alone, no outlook control
                 (c) spending share, F(1,4) minus the GDP growth forecast
                 (d) F(1,4) minus last quarter's GDP growth forecast
                 (e) F(1,4) purged statically (OLS residual) of the GDP growth forecast
  consumption  : nondurables + services, services, nondurables
  extras       : every subset of up to five of twelve observables that contains an interest rate
Order: spending, [GDP growth forecast,] news, GDP, consumption, extras, inequality (s.d.). 4 lags, 1981Q4-2019Q4.
Step 1 (all specifications): OLS VAR; sufficiency test of the surprise, news (and GDP forecast) shocks against 1-4 lags of each
        of the seven FRED-QD factors at 10%; impact response of consumption from the Cholesky factor.
Step 2 (sufficient specifications with a negative OLS impact response, best 60 by that response): Minnesota prior (tightness 0.2),
        1,000 draws, to get bands for consumption and inequality.
Output: Tables/Table_Impact_Consumption_Search_Step1.csv, Tables/Table_Impact_Consumption_Search_Step2.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6; x["FYm_lag"]=x.FYm.shift(1)
d=d.merge(x[["TIME","FYm","FYm_lag"]],on="TIME",how="left")
d["S"]=d.F-d.FYm; d["S_lag"]=d.F-d.FYm_lag
X=np.column_stack([np.ones(len(d)),d.FYm]); bb=np.linalg.lstsq(X,d.F,rcond=None)[0]; d["F_res"]=d.F-X@bb; print("static slope of F on the GDP growth forecast: %.2f"%bb[1])
NEWS={"a F, GDP forecast first":(["FYm"],"F"),"b F alone":([],"F"),"c share F - FY":([],"S"),"d F - lagged FY":([],"S_lag"),"e F purged of FY (static)":([],"F_res")}
CONS={"nondurables + services":"C_ndsv","services":"C_sv","nondurables":"C_nd"}
POOL=["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S","SP500","CPIAUCSL_CH1","UNRATE","LINV","LWAGE","NX"]
mv="C_SD_LNCONS_SA"; p=4; T=len(d); FL=[np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]) for pc in range(NPC) for j in range(1,5)]
FLp=[(Z,np.linalg.pinv(Z),Z.shape[1]-1) for Z in FL]
def step1(cols,shocks):
    y=d[cols].to_numpy(float); Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]
    L=np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])); eta=np.linalg.solve(L,u.T).T; minp=1.0; rej=0
    for s in shocks:
        e=eta[:,s]; tss=((e-e.mean())**2).sum()
        for Z,Zp,j in FLp:
            rss=((e-Z@(Zp@e))**2).sum(); pv=1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1); minp=min(minp,pv); rej+=pv<0.10
    return L,rej,minp
t0=time.time(); rows=[]
for nk,(pre,nv) in NEWS.items():
    for ck,cv in CONS.items():
        for m in range(0,6):
            for sub in itertools.combinations(POOL,m):
                if not ("x10YBOND" in sub or "FED_FUNDS" in sub): continue
                cols=["FEDGOV"]+pre+[nv,"GDP",cv]+list(sub)+[mv]; s=cols.index(nv); L,rej,minp=step1(cols,list(range(s+1)))
                rows.append({"news":nk,"consumption":ck,"extras":" ".join(sub),"n":len(cols),"sufficiency_rejections":int(rej),"min_p":minp,
                             "ols_impact_c":L[cols.index(cv),s],"ols_impact_y":L[cols.index("GDP"),s],"ols_impact_ineq":L[cols.index(mv),s],"news_sd":L[s,s]})
    print(nk,len(rows),round(time.time()-t0),flush=True)
s1=pd.DataFrame(rows); s1.to_csv('Tables/Table_Impact_Consumption_Search_Step1.csv',index=False)
ok=s1[s1.sufficiency_rejections==0]; print("specifications",len(s1),"| sufficient",len(ok),"| sufficient with negative OLS impact",int((ok.ols_impact_c<0).sum()),flush=True)
print(ok.groupby(["news","consumption"]).ols_impact_c.agg(["count","min","median","max",lambda z:(z<0).sum()]).round(3).to_string(),flush=True)
cand=ok[ok.ols_impact_c<0].sort_values("ols_impact_c").head(60); rng=np.random.default_rng(484848); rows2=[]
for _,c in cand.iterrows():
    pre,nv=NEWS[c.news]; cv=CONS[c.consumption]; sub=c.extras.split() if isinstance(c.extras,str) else []; cols=["FEDGOV"]+pre+[nv,"GDP",cv]+sub+[mv]; s=cols.index(nv)
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,1000); r={"news":c.news,"consumption":c.consumption,"extras":c.extras,"n":len(cols),"min_p":c.min_p,"ols_impact_c":c.ols_impact_c}
    for v,l in [(cv,"c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g")]:
        z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[5,16,50,84,95],axis=0)
        for kk in (0,1,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
        r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows2.append(r); pd.DataFrame(rows2).to_csv('Tables/Table_Impact_Consumption_Search_Step2.csv',index=False)
print("done",len(rows2),round(time.time()-t0))
