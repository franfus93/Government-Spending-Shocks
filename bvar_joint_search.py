"""
bvar_joint_search.py
Wider search over VARs without factors for specifications where, after a spending news shock, aggregate
consumption falls AND consumption inequality rises. GDP growth forecast (SPF mean) ordered before F(1,4).
Dimensions: extra observables (every subset of up to six of twelve, with an interest rate), lag length (2, 3, 4),
inequality measure (standard deviation, 90-10 gap, Gini). A specification is kept only if it is informationally
sufficient at its own lag length: no shock (surprise, GDP forecast, news) predicted at 10% by 1-4 lags of any of
the seven FRED-QD factors. Stage 1: Minnesota prior lambda = 0.2, 300 draws. Stage 2: the 40 best by the joint
score min{P(consumption falls over 8 quarters), P(inequality rises over 4 quarters)} re-estimated with 3,000
draws for lambda = 0.1, 0.2, 0.4.
Output: Tables/Table_BVAR_Joint_Search_Stage1.csv, Tables/Table_BVAR_Joint_Search_Stage2.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
POOL=["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S","SP500","CPIAUCSL_CH1","UNRATE","LINV","LWAGE","NX"]
def stats(irf,cols,mv,rate):
    r={}
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
            z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,2,4,8): r[f"{sname}_{l}_h{kk}"],r[f"{sname}_{l}_lo_h{kk}"],r[f"{sname}_{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{sname}_{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{sname}_{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    r["P_c_falls_8"]=1-r["news_c_prob_pos_cum_0_8"]; r["P_ineq_rises_4"]=r["news_ineq_prob_pos_cum_0_4"]; r["joint"]=min(r["P_c_falls_8"],r["P_ineq_rises_4"]); return r
def suffp(cols,p):
    y=d[cols].to_numpy(float); T=len(y); m=max(p,4)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T[m-p:]; out={}
    for s_,nm in [(0,"surprise"),(1,"macro"),(2,"news")]:
        ps=[]; e=eta[:,s_]; tss=((e-e.mean())**2).sum()
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-m)]+[fac[m-l:T-l,pc] for l in range(1,j+1)]); b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum()
                ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
        out[nm]=np.array(ps)
    return out
t0=time.time(); cand=[]; n=0
for p in (2,3,4):
    for mn,mv in MEAS3.items():
        for m in range(0,7):
            for sub in itertools.combinations(POOL,m):
                if not ("x10YBOND" in sub or "FED_FUNDS" in sub): continue
                n+=1; cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+list(sub)+[mv]; t=suffp(cols,p)
                if sum(int((t[k]<0.10).sum()) for k in t)==0: cand.append((p,mn,mv,sub,min(t[k].min() for k in t)))
print(n,"specifications;",len(cand),"informationally sufficient; time",round(time.time()-t0),flush=True)
rng=np.random.default_rng(404040); rows=[]
for i,(p,mn,mv,sub,minp) in enumerate(cand):
    cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+list(sub)+[mv]; irf,_=minnesota_irf(d[cols].to_numpy(float),p,0.2,300); rate="FED_FUNDS" if "FED_FUNDS" in sub else "x10YBOND"
    r={"lags":p,"inequality":mn,"extras":" ".join(sub),"n":len(cols),"min_sufficiency_p":minp,"rate":rate}; r.update(stats(irf,cols,mv,rate)); rows.append(r)
    if i%100==0: pd.DataFrame(rows).to_csv('Tables/Table_BVAR_Joint_Search_Stage1.csv',index=False); print(i,round(time.time()-t0),flush=True)
s1=pd.DataFrame(rows); s1.to_csv('Tables/Table_BVAR_Joint_Search_Stage1.csv',index=False); print("stage 1 done",len(s1),round(time.time()-t0),flush=True)
top=s1.sort_values("joint",ascending=False).head(40); rows2=[]
for _,c in top.iterrows():
    sub=c.extras.split(); mv=MEAS3[c.inequality]; cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]
    for lam in (0.1,0.2,0.4):
        irf,_=minnesota_irf(d[cols].to_numpy(float),int(c.lags),lam,3000); r={"lags":int(c.lags),"inequality":c.inequality,"extras":c.extras,"n":len(cols),"min_sufficiency_p":c.min_sufficiency_p,"rate":c.rate,"lambda":lam}
        r.update(stats(irf,cols,mv,c.rate)); rows2.append(r)
    pd.DataFrame(rows2).to_csv('Tables/Table_BVAR_Joint_Search_Stage2.csv',index=False)
print("stage 2 done",round(time.time()-t0))
