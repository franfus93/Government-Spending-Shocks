"""
sufficiency_search.py
Search for informationally sufficient VARs without factors (static purge, nondurables + services).
Small scale: core [spending, purged news, GDP, consumption, inequality] plus subsets of the six
remaining medium-VAR variables. Large scale: the 11-variable VAR plus subsets of further series.
Test: OLS VAR(4) surprise and news shocks on lags 1..j (j=1..4) of each of seven FRED-QD factors.
Output: Tables/Table_Sufficiency_Search.csv
"""
import itertools
import numpy as np, pandas as pd
from scipy.stats import f as fdist
bsrc=open('baseline_purged.py').read()
exec(bsrc.split("# ---- baseline (two-step purge) for both inequality measures")[0])
NPC=fac.shape[1]
d["LWAGE"]=100*np.log(d.LES1252881600Q); d["LINV"]=d.GPDI
MEAS3={"standard deviation":"C_SD_LNCONS_SA","90-10 gap":"C_9010_LNCONS_SA","50-10 gap":"C5010x"}
def suff(cols,p=4):
    y=d[cols].to_numpy(float); T=len(y)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; out=[]
    for s,name in [(0,"surprise"),(1,"news")]:
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                out.append((name,pc+1,j,1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1)))
    return out
rows=[]
def scan(scale,core,cands):
    for r in range(len(cands)+1):
        for sub in itertools.combinations(cands,r):
            rec={"scale":scale,"added":" ".join(sub),"n":len(core)+len(sub)+3}
            tot=0; mp=1
            for mn,mv in MEAS3.items():
                t=suff(["FEDGOV","F_p"]+core+list(sub)+[mv]); rej=[x for x in t if x[3]<0.10]
                rec[f"rej_{mn}"]=len(rej); rec[f"minp_{mn}"]=min(x[3] for x in t); tot+=len(rej); mp=min(mp,rec[f"minp_{mn}"])
                rec[f"which_{mn}"]="; ".join(f"{a} PC{b} 1:{c} ({p:.2f})" for a,b,c,p in rej)
            rec["rej_total"]=tot; rec["min_p"]=mp; rows.append(rec)
scan("small",["GDP","C_ndsv"],["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S"])
scan("large",["GDP","C_ndsv","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S"],["UNRATE","SP500","LINV","NX","CPIAUCSL_CH1","BSCICP02USM460S","LWAGE"])
g=pd.DataFrame(rows); g.to_csv('Tables/Table_Sufficiency_Search.csv',index=False)
pd.set_option('display.width',250); pd.set_option('display.max_colwidth',60)
for sc in ("small","large"):
    x=g[g.scale==sc]; ok=x[x.rej_total==0].sort_values(["n","min_p"],ascending=[True,False])
    print(sc,": systems tested",len(x),"| passing for all three measures",len(ok))
    print(ok[["added","n","min_p"]].head(12).to_string(index=False))
    print("  fewest rejections otherwise:"); print(x.sort_values(["rej_total","n"]).head(5)[["added","n","rej_total","min_p"]].to_string(index=False))

# ---- wider small-scale search: up to four additions from the full candidate pool
rows=[]
POOL=["SUR","x10YBOND","FED_FUNDS","RER","CP_REAL","CSCICP03USM665S","UNRATE","SP500","LINV","NX","CPIAUCSL_CH1","BSCICP02USM460S","LWAGE"]
for r in range(0,5):
    for sub in itertools.combinations(POOL,r):
        rec={"scale":"small, wide pool","added":" ".join(sub),"n":len(sub)+5}; tot=0; mp=1
        for mn,mv in MEAS3.items():
            t=suff(["FEDGOV","F_p","GDP","C_ndsv"]+list(sub)+[mv]); rej=[x for x in t if x[3]<0.10]
            rec[f"rej_{mn}"]=len(rej); rec[f"minp_{mn}"]=min(x[3] for x in t); tot+=len(rej); mp=min(mp,rec[f"minp_{mn}"])
        rec["rej_total"]=tot; rec["min_p"]=mp; rows.append(rec)
w=pd.DataFrame(rows); pd.concat([g,w]).to_csv('Tables/Table_Sufficiency_Search.csv',index=False)
ok=w[w.rej_total==0].sort_values(["n","min_p"],ascending=[True,False])
print("small, wide pool: systems tested",len(w),"| passing for all three measures",len(ok))
for n_ in sorted(ok.n.unique())[:3]: print(ok[ok.n==n_][["added","n","min_p"]].head(8).to_string(index=False))
