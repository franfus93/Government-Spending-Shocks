"""
baseline_purged.py
Baseline with the news measure purged before it enters the VAR: 11-variable VAR, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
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
fig.tight_layout(); fig.savefig('Figures/Baseline_purged_main.png',dpi=140); plt.close(fig)
for s,name,tag in [(0,"Surprise shock","surprise"),(1,"News shock","news")]:
    fig,ax=plt.subplots(3,4,figsize=(15,8.7)); ax=ax.ravel()
    for i,v in enumerate(cols): panel(ax[i],irf[:,:,i,s],LAB[v])
    panel(ax[11],irf2[:,:,cols2.index("C5010x"),s],LAB["C5010x"])
    fig.suptitle(name,x=0.01,ha='left',fontsize=14,fontweight='bold'); fig.tight_layout(); fig.savefig(f'Figures/Baseline_purged_full_{tag}.png',dpi=140); plt.close(fig)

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
suf=pd.DataFrame(rows); suf.to_csv('Tables/Table_Baseline_purged_sufficiency.csv',index=False)
print(suf.round(2).to_string(index=False)); print("min p-value:",suf.iloc[:,2:].min().min().round(3), "| share below 0.10:",(suf.iloc[:,2:]<0.10).mean().mean().round(3))

# ---- variants of the pre-VAR purge, same 11-variable system (standard deviation)
def dyn_purge(extra_lags):
    """Residual of F on the current GDP forecast and `extra_lags` lags of F and the GDP forecast."""
    F,FYv=d.F.to_numpy(),d.FY.to_numpy(); L=extra_lags; T_=len(F)
    Z=np.column_stack([np.ones(T_-L),FYv[L:]]+[F[L-l:T_-l] for l in range(1,L+1)]+[FYv[L-l:T_-l] for l in range(1,L+1)])
    b=np.linalg.lstsq(Z,F[L:],rcond=None)[0]; res=np.full(T_,np.nan); res[L:]=F[L:]-Z@b
    return res,b[1]
prow=[]
X_=np.column_stack([np.ones(len(d)),d.FY]); slope_static=np.linalg.lstsq(X_,d.F.to_numpy(),rcond=None)[0][1]
d["F_dyn1"],s1=dyn_purge(1); d["F_dyn4"],s4=dyn_purge(4)
d["F_lvl_dyn"]=d.F-s4*d.FY                                 # level series, slope from the dynamic regression
print("slope on the GDP forecast: static %.2f | with 1 lag of F and forecast %.2f | with 4 lags %.2f"%(slope_static,s1,s4))
for name,nv in [("static purge (levels)","F_p"),("F minus dynamic slope x forecast","F_lvl_dyn"),("residual, 1 lag of F and forecast","F_dyn1"),("residual, 4 lags of F and forecast","F_dyn4")]:
    cc=["FEDGOV",nv]+REST+["C_SD_LNCONS_SA"]; df=d.dropna(subset=[nv]); ir,_=minnesota_irf(df[cc].to_numpy(float),4,0.2,3000)
    r={"purge":name}
    for v,lab in [("GDP","y"),("C_ndsv","c"),("C_SD_LNCONS_SA","ineq"),("FEDGOV","g")]:
        x=ir[:,:,cc.index(v),1]; q=np.percentile(x,[16,50,84],axis=0)
        for k in (0,2,4): r[f"{lab}_h{k}"],r[f"{lab}_lo_h{k}"],r[f"{lab}_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
        r[f"{lab}_prob_neg_cum_0_4"]=(x[:,:5].sum(1)<0).mean()
    r["surprise_ineq_prob_neg_cum_0_4"]=(ir[:,:5,-1,0].sum(1)<0).mean(); prow.append(r)
    print(f"{name:36s} C h0 {r['c_h0']:+.2f} h2 {r['c_h2']:+.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] P(C<0) {r['c_prob_neg_cum_0_4']:.2f} | P(Y<0) {r['y_prob_neg_cum_0_4']:.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] P(rises) {1-r['ineq_prob_neg_cum_0_4']:.2f} | surprise falls {r['surprise_ineq_prob_neg_cum_0_4']:.2f} | P(G>0) {1-r['g_prob_neg_cum_0_4']:.2f}",flush=True)
pd.DataFrame(prow).to_csv('Tables/Table_Baseline_purged_variants.csv',index=False)
