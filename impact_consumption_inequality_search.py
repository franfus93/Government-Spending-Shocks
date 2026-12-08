"""
impact_consumption_inequality_search.py
Among informationally sufficient VARs in which consumption falls on impact after a news shock (static purge and
spending-share news measures; see impact_consumption_search.py), look for those with the strongest and most
persistent rise in inequality. Consumption definitions: nondurables + services, services, nondurables, and total.
Every sufficient specification with a negative OLS impact response of consumption is re-estimated with the
Minnesota prior (tightness 0.2, 500 draws); nondurables are limited to the 60 with the largest OLS impact
response of inequality. Output: Tables/Table_Impact_Consumption_Inequality_Search.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd, itertools, time
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("t0=time.time(); rows=[]")])
CONS["total"]="CONS"; t0=time.time()
s1=pd.read_csv('Tables/Table_Impact_Consumption_Search_Step1.csv'); s1["extras"]=s1.extras.fillna("")
extra=[]
for nk in ("c share F - FY","e F purged of FY (static)"):
    pre,nv=NEWS[nk]
    for m in range(0,6):
        for sub in itertools.combinations(POOL,m):
            if not ("x10YBOND" in sub or "FED_FUNDS" in sub): continue
            cols=["FEDGOV"]+pre+[nv,"GDP","CONS"]+list(sub)+[mv]; si=cols.index(nv); L,rej,minp=step1(cols,list(range(si+1)))
            extra.append({"news":nk,"consumption":"total","extras":" ".join(sub),"n":len(cols),"sufficiency_rejections":int(rej),"min_p":minp,"ols_impact_c":L[cols.index("CONS"),si],"ols_impact_y":L[cols.index("GDP"),si],"ols_impact_ineq":L[cols.index(mv),si],"news_sd":L[si,si]})
s1=pd.concat([s1,pd.DataFrame(extra)],ignore_index=True); tot=s1[(s1.consumption=="total")&(s1.sufficiency_rejections==0)]
print("total consumption: sufficient %d, with negative OLS impact %d"%(len(tot),(tot.ols_impact_c<0).sum()),flush=True)
ok=s1[(s1.sufficiency_rejections==0)&(s1.ols_impact_c<0)&s1.news.isin(["c share F - FY","e F purged of FY (static)"])]
cand=pd.concat([ok[ok.consumption!="nondurables"],ok[ok.consumption=="nondurables"].sort_values("ols_impact_ineq",ascending=False).head(60)])
print(cand.groupby(["news","consumption"]).size().to_string(),flush=True); rng=np.random.default_rng(515151); rows=[]
for i,(_,c) in enumerate(cand.iterrows()):
    pre,nv=NEWS[c.news]; cv=CONS[c.consumption]; sub=c.extras.split(); cols=["FEDGOV"]+pre+[nv,"GDP",cv]+sub+[mv]; sh=cols.index(nv)
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,500); r={"news":c.news,"consumption":c.consumption,"extras":c.extras,"n":len(cols),"min_p":c.min_p}
    for v,l in [(cv,"c"),(mv,"ineq"),("GDP","y")]+([("LWAGE","w")] if "LWAGE" in sub else []):
        z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[16,50,84],axis=0)
        for kk in (0,1,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
        r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    r["ineq_qtrs_above"]=int((np.percentile(irf[:,:9,cols.index(mv),sh],16,axis=0)>0).sum()); rows.append(r)
    if i%50==0: pd.DataFrame(rows).to_csv('Tables/Table_Impact_Consumption_Inequality_Search.csv',index=False); print(i,round(time.time()-t0),flush=True)
t=pd.DataFrame(rows); t.to_csv('Tables/Table_Impact_Consumption_Inequality_Search.csv',index=False); print("done",len(t),round(time.time()-t0))
