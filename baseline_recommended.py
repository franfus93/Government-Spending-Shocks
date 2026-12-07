"""
baseline_recommended.py
Recommended baseline: 12-variable VAR, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
Order: government spending, SPF 4-quarter GDP growth forecast, F(1,4), GDP, consumption
(nondurables + services), surplus, bond yield, real exchange rate, corporate profits,
fed funds rate, consumer confidence, consumption inequality.
Surprise = shock 1 (spending innovation). News = shock 3: the innovation to F(1,4) orthogonal
to current spending and to the current GDP forecast. No separate purging step.
"""
import numpy as np, pandas as pd
from scipy.stats import f as fdist
src=open('news_purged_consumption_measures.py').read()
exec(src.split("rows=[]\nfor sn in")[0])
rng=np.random.default_rng(445566)
REST=["GDP","C_ndsv","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S"]
LAB={"FEDGOV":"Government Spending","F":r"$F_t(1,4)$","FY":"GDP forecast (SPF)","GDP":"Real GDP","C_ndsv":"Consumption (ND + services)","SUR":"Federal Surplus","x10YBOND":"Bond Yield","RER":"Real Exchange Rate","CP_REAL":"Corporate Profits","FED_FUNDS":"Fed Funds Rate","CSCICP03USM665S":"Consumer Confidence","C_SD_LNCONS_SA":"Consumption Inequality (s.d.)","C5010x":"Consumption Inequality (50-10)","GINI":"Consumption Inequality (Gini)"}
h=np.arange(HOR)
def panel(a,x,name):
    q=np.percentile(x,[5,16,50,84,95],axis=0)
    a.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(h,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(name,fontsize=12)
    a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
res={}; rows=[]
for mv in ["C_SD_LNCONS_SA","C5010x","GINI"]:
    cols=["FEDGOV","FY","F"]+REST+[mv]; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); res[mv]=(cols,irf)
    for s,name in [(0,"surprise"),(2,"news")]:
        for v in (cols if mv=="C_SD_LNCONS_SA" else [mv]):
            x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
            r={"shock":name,"variable":LAB[v]}
            for k in (0,1,2,4,8,12,16): r[f"h{k}"],r[f"lo_h{k}"],r[f"hi_h{k}"]=q[1,k],q[0,k],q[2,k]
            r["prob_pos_h0"]=(x[:,0]>0).mean(); r["prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
            rows.append(r)
            if v in ("FEDGOV","GDP","C_ndsv","FED_FUNDS","x10YBOND",mv):
                print(f"{name:9s} {LAB[v][:30]:30s}"," ".join(f"h{k}:{q[1,k]:+.2f}[{q[0,k]:+.2f},{q[2,k]:+.2f}]" for k in (0,1,2,4,8)),"| P(cum0-4>0)=%.2f"%r["prob_pos_cum_0_4"],flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Baseline_recommended.csv',index=False)
cols,irf=res["C_SD_LNCONS_SA"]; cols2,irf2=res["C5010x"]
fig,ax=plt.subplots(2,6,figsize=(20,6.4))
for r_,(s,name) in enumerate([(0,"Surprise shock"),(2,"News shock")]):
    for c,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS","C_SD_LNCONS_SA"]): panel(ax[r_,c],irf[:,:,cols.index(v),s],LAB[v])
    panel(ax[r_,5],irf2[:,:,cols2.index("C5010x"),s],LAB["C5010x"]); ax[r_,0].text(0,1.05,name,transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=14,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/Baseline_recommended_main.png',dpi=140); plt.close(fig)
for s,name,tag in [(0,"Surprise shock","surprise"),(2,"News shock","news")]:
    fig,ax=plt.subplots(4,4,figsize=(15,11.4)); ax=ax.ravel()
    for i,v in enumerate(cols): panel(ax[i],irf[:,:,i,s],LAB[v])
    panel(ax[12],irf2[:,:,cols2.index("C5010x"),s],LAB["C5010x"]); panel(ax[13],res["GINI"][1][:,:,-1,s],LAB["GINI"])
    for j in (14,15): ax[j].axis('off')
    fig.suptitle(name,x=0.01,ha='left',fontsize=14,fontweight='bold'); fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Baseline_recommended_full_{tag}.png',dpi=140); plt.close(fig)
# informational sufficiency: OLS VAR shocks on lags of FRED-QD factors
y=d[cols].to_numpy(float); p=4; T,n=y.shape
X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); B=np.linalg.lstsq(X,y[p:],rcond=None)[0]; u=y[p:]-X@B
eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T
srows=[]
for s,name in [(0,"surprise"),(2,"news")]:
    for k in range(fac.shape[1]):
        r={"shock":name,"PC":k+1}
        for j in range(1,5):
            Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,k] for l in range(1,j+1)]); e=eta[:,s]
            b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
            Fs=((tss-rss)/j)/(rss/(len(e)-j-1)); r[f"lag_1_{j}"]=1-fdist.cdf(Fs,j,len(e)-j-1)
        srows.append(r)
suf=pd.DataFrame(srows); suf.to_csv('Tables/Table_Baseline_recommended_sufficiency.csv',index=False)
print(suf.round(2).to_string(index=False)); print("p-values below 0.10:",int((suf.iloc[:,2:]<0.10).sum().sum()),"of",suf.iloc[:,2:].size,"| smallest:",round(float(suf.iloc[:,2:].min().min()),3))
