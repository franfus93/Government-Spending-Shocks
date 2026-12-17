"""
internal_correction_search.py
Search for a fall in consumption after a spending news shock using only INTERNAL corrections: F(1,4) is left unpurged
and SPF forecasts of the outlook are ordered before it inside the VAR, so their weights are estimated.
Order: spending, [SPF outlook forecasts], F(1,4), GDP, consumption, extras, inequality (s.d.). 4 lags, 1981Q4-2019Q4.
Outlook sets ordered before F(1,4) (four-quarter-ahead forecasts; GDP growth from SPF means, the others from medians):
  K1 GDP growth                       K5 GDP growth + recession probability
  K2 GDP growth + GDP nowcast         K6 GDP growth + inflation + T-bill rate
  K3 GDP growth + unemployment        K7 GDP growth + consumption growth + unemployment
  K4 GDP growth + consumption growth  K8 consumption growth only
Consumption: nondurables + services, services, nondurables. Extras: every subset of up to four of twelve observables
containing an interest rate.
Step 1 (all): OLS VAR; sufficiency of every shock up to and including news (10%, 1-4 lags of each of seven factors);
        OLS responses of consumption and inequality to news at horizons 0-8.
Step 2: sufficient specifications ranked by the OLS cumulative consumption response over quarters 0-4; the 25 most negative
        per (outlook set, consumption) pair re-estimated with the Minnesota prior (0.2, 500 draws).
Output: Tables/Table_Internal_Correction_Search_Step1.csv, Tables/Table_Internal_Correction_Search_Step2.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("t0=time.time(); rows=[]")])
def spfm(n): z=pd.read_excel(f"Data/SPF_Median_{n}_Level.xlsx"); z["TIME"]=pd.to_datetime(dict(year=z.YEAR,month=3*z.QUARTER,day=1)); return z
c_=spfm("CPI"); c_["K_PI"]=c_[["CPI3","CPI4","CPI5","CPI6"]].mean(axis=1); tb=spfm("TBILL"); tb["K_TB"]=tb.TBILL6; un=spfm("UNEMP"); un["K_UN"]=un.UNEMP6
rc=spfm("RECESS"); rc["K_REC"]=rc[["RECESS2","RECESS3","RECESS4","RECESS5"]].mean(axis=1); co=spfm("RCONSUM"); co["K_C"]=400*np.log(co.RCONSUM6/co.RCONSUM2)
g=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); g["TIME"]=pd.to_datetime(dict(year=g.YEAR,month=3*g.QUARTER,day=1)); g["K_NOW"]=g.DRGDP2
for z,v in [(c_,"K_PI"),(tb,"K_TB"),(un,"K_UN"),(rc,"K_REC"),(co,"K_C"),(g,"K_NOW")]: d=d.merge(z[["TIME",v]],on="TIME",how="left")
KV=["K_PI","K_TB","K_UN","K_REC","K_C","K_NOW"]; assert d[KV].notna().all().all(), d[KV].isna().sum()
KSETS={"K1 GDP":["FYm"],"K2 GDP + nowcast":["K_NOW","FYm"],"K3 GDP + unemployment":["FYm","K_UN"],"K4 GDP + consumption":["FYm","K_C"],"K5 GDP + recession prob.":["FYm","K_REC"],
       "K6 GDP + inflation + T-bill":["FYm","K_PI","K_TB"],"K7 GDP + consumption + unemployment":["FYm","K_C","K_UN"],"K8 consumption":["K_C"]}
def ols(cols,s_news):
    y=d[cols].to_numpy(float); n=y.shape[1]; Xr=np.hstack([y[p-l:T-l] for l in range(1,p+1)]+[np.ones((T-p,1))]); B=np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; u=y[p:]-Xr@B
    L=np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])); eta=np.linalg.solve(L,u.T).T; minp=1.0; rej=0
    for sh in range(s_news+1):
        e=eta[:,sh]; tss=((e-e.mean())**2).sum()
        for Z,Zp,j in FLp:
            rss=((e-Z@(Zp@e))**2).sum(); pv=1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1); minp=min(minp,pv); rej+=pv<0.10
    A=np.zeros((n*p,n*p)); A[:n]=B[:n*p].T; A[n:,:-n]=np.eye(n*(p-1)); M=np.eye(n*p); out=np.empty((9,n))
    for h in range(9): out[h]=M[:n,:n]@L[:,s_news]; M=M@A
    return out,rej,minp
t0=time.time(); rows=[]
for kk,pre in KSETS.items():
    for ck,cv in CONS.items():
        for m in range(0,5):
            for sub in itertools.combinations(POOL,m):
                if not ("x10YBOND" in sub or "FED_FUNDS" in sub): continue
                cols=["FEDGOV"]+pre+["F","GDP",cv]+list(sub)+[mv]; sn=cols.index("F"); irf,rej,minp=ols(cols,sn); ic,ii=cols.index(cv),cols.index(mv)
                rows.append({"outlook":kk,"consumption":ck,"extras":" ".join(sub),"n":len(cols),"sufficiency_rejections":int(rej),"min_p":minp,"c_h0":irf[0,ic],"c_h2":irf[2,ic],"c_h4":irf[4,ic],"c_h8":irf[8,ic],
                             "c_cum_0_4":irf[:5,ic].sum(),"c_cum_0_8":irf[:9,ic].sum(),"ineq_h0":irf[0,ii],"ineq_h4":irf[4,ii],"ineq_cum_0_4":irf[:5,ii].sum(),"y_h0":irf[0,cols.index("GDP")]})
    print(kk,len(rows),round(time.time()-t0),flush=True)
s1=pd.DataFrame(rows); s1.to_csv('Tables/Table_Internal_Correction_Search_Step1.csv',index=False); ok=s1[s1.sufficiency_rejections==0]
print("specifications",len(s1),"| sufficient",len(ok),flush=True)
print(ok.groupby(["outlook","consumption"]).agg(n=("c_h0","size"),c_h0_min=("c_h0","min"),c_h0_med=("c_h0","median"),neg_impact=("c_h0",lambda z:(z<0).sum()),cum04_min=("c_cum_0_4","min"),cum04_med=("c_cum_0_4","median"),ineq_h0_med=("ineq_h0","median")).round(3).to_string(),flush=True)
cand=ok.sort_values("c_cum_0_4").groupby(["outlook","consumption"]).head(25); rng=np.random.default_rng(535353); rows2=[]
for i,(_,c) in enumerate(cand.iterrows()):
    pre=KSETS[c.outlook]; cv=CONS[c.consumption]; sub=c.extras.split() if isinstance(c.extras,str) else []; cols=["FEDGOV"]+pre+["F","GDP",cv]+sub+[mv]; sh=cols.index("F")
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,500); r={"outlook":c.outlook,"consumption":c.consumption,"extras":c.extras,"n":len(cols),"min_p":c.min_p}
    for v,l in [(cv,"c"),(mv,"ineq"),("GDP","y")]:
        z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[16,50,84],axis=0)
        for h in (0,1,2,4,8): r[f"{l}_h{h}"],r[f"{l}_lo_h{h}"],r[f"{l}_hi_h{h}"]=q[1,h],q[0,h],q[2,h]
        r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    r["ineq_qtrs_above"]=int((np.percentile(irf[:,:9,cols.index(mv),sh],16,axis=0)>0).sum()); r["c_first_qtr_below"]=next((h for h in range(17) if np.percentile(irf[:,h,cols.index(cv),sh],84)<0),99); rows2.append(r)
    if i%100==0: pd.DataFrame(rows2).to_csv('Tables/Table_Internal_Correction_Search_Step2.csv',index=False); print(i,round(time.time()-t0),flush=True)
pd.DataFrame(rows2).to_csv('Tables/Table_Internal_Correction_Search_Step2.csv',index=False); print("done",len(rows2),round(time.time()-t0))
