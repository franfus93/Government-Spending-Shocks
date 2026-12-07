"""
baseline_candidate.py
Candidate baseline: 11-variable VAR, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
Order: government spending, F(1,4) purged of the 4-quarter SPF GDP forecast, GDP,
consumption (nondurables + services), surplus, bond yield, real exchange rate, corporate
profits, fed funds rate, consumer confidence, consumption inequality.
Surprise = shock 1, news = shock 2. Also: one-step variant (GDP forecast inside the VAR),
and informational sufficiency tests on FRED-QD factors.
"""
import numpy as np, pandas as pd
from scipy.stats import f as fdist
src=open('news_purged_consumption_measures.py').read()
exec(src.split("rows=[]\nfor sn in")[0])
rng=np.random.default_rng(112233)
REST=["GDP","C_ndsv","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S"]
LAB={"FEDGOV":"Government Spending","F_p":r"$F_t(1,4)$, purged","F":r"$F_t(1,4)$","FY":"GDP forecast (SPF)","GDP":"Real GDP","C_ndsv":"Consumption (ND + services)","SUR":"Federal Surplus","x10YBOND":"Bond Yield","RER":"Real Exchange Rate","CP_REAL":"Corporate Profits","FED_FUNDS":"Fed Funds Rate","CSCICP03USM665S":"Consumer Confidence","C_SD_LNCONS_SA":"Consumption Inequality (s.d.)","C5010x":"Consumption Inequality (50-10)"}
h=np.arange(HOR)
def panel(a,x,name):
    q=np.percentile(x,[5,16,50,84,95],axis=0)
    a.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(h,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(name,fontsize=12)
    a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
def summ(tag,irf,cols,s,vs):
    for v in vs:
        x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
        print(f"{tag:26s} {LAB[v][:30]:30s}"," ".join(f"h{k}:{q[1,k]:+.2f}[{q[0,k]:+.2f},{q[2,k]:+.2f}]" for k in (0,1,2,4,8))," | P(cum0-4>0)=%.2f"%(x[:,:5].sum(1)>0).mean(),flush=True)

# ---- baseline (two-step purge) for both inequality measures
res={}
for mv in ["C_SD_LNCONS_SA","C5010x"]:
    cols=["FEDGOV","F_p"]+REST+[mv]; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); res[mv]=(cols,irf)
cols,irf=res["C_SD_LNCONS_SA"]; cols2,irf2=res["C5010x"]
for s,name in [(0,"surprise"),(1,"news")]:
    summ("baseline "+name,irf,cols,s,["FEDGOV","GDP","C_ndsv","FED_FUNDS","x10YBOND","C_SD_LNCONS_SA"]); summ("baseline "+name,irf2,cols2,s,["C5010x"])
# ---- one-step variant: GDP forecast inside the VAR, ordered before F
for mv in ["C_SD_LNCONS_SA","C5010x"]:
    c1=["FEDGOV","FY","F"]+REST+[mv]; i1,_=minnesota_irf(d[c1].to_numpy(float),4,0.2,3000)
    for s,name in [(0,"surprise"),(2,"news")]: summ("one-step "+name,i1,c1,s,["FEDGOV","GDP","C_ndsv",mv] if mv=="C_SD_LNCONS_SA" else [mv])

# ---- figures
MAIN=["FEDGOV","GDP","C_ndsv","FED_FUNDS","C_SD_LNCONS_SA"]
fig,ax=plt.subplots(2,6,figsize=(20,6.4))
for r,(s,name) in enumerate([(0,"Surprise shock"),(1,"News shock")]):
    for c,v in enumerate(MAIN): panel(ax[r,c],irf[:,:,cols.index(v),s],LAB[v])
    panel(ax[r,5],irf2[:,:,cols2.index("C5010x"),s],LAB["C5010x"])
    ax[r,0].set_title(name,loc='left',fontsize=14,fontweight='bold')
fig.tight_layout(); fig.savefig('Figures/Baseline_candidate_main.png',dpi=140); plt.close(fig)
for s,name,tag in [(0,"Surprise shock","surprise"),(1,"News shock","news")]:
    fig,ax=plt.subplots(3,4,figsize=(15,8.7)); ax=ax.ravel()
    for i,v in enumerate(cols): panel(ax[i],irf[:,:,i,s],LAB[v])
    panel(ax[11],irf2[:,:,cols2.index("C5010x"),s],LAB["C5010x"])
    fig.suptitle(name,x=0.01,ha='left',fontsize=14,fontweight='bold'); fig.tight_layout(); fig.savefig(f'Figures/Baseline_candidate_full_{tag}.png',dpi=140); plt.close(fig)

# ---- informational sufficiency (Forni-Gambetti 2014): OLS VAR shocks on lags of FRED-QD factors
y=d[cols].to_numpy(float); p=4; T,n=y.shape
X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); B=np.linalg.lstsq(X,y[p:],rcond=None)[0]; u=y[p:]-X@B
eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T
rows=[]
for s,name in [(0,"surprise"),(1,"news")]:
    for k in range(fac.shape[1]):
        r={"shock":name,"PC":k+1}
        for j in range(1,5):
            Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,k] for l in range(1,j+1)]); e=eta[:,s]
            b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
            F=((tss-rss)/j)/(rss/(len(e)-j-1)); r[f"lag_1_{j}"]=1-fdist.cdf(F,j,len(e)-j-1)
        rows.append(r)
suf=pd.DataFrame(rows); suf.to_csv('Tables/Table_Baseline_candidate_sufficiency.csv',index=False)
print(suf.round(2).to_string(index=False)); print("min p-value:",suf.iloc[:,2:].min().min().round(3), "| share below 0.10:",(suf.iloc[:,2:]<0.10).mean().mean().round(3))
