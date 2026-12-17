"""
plot_predetermined_purge.py
IRFs with the predetermined static purge: news measure = F_t(1,4) - b * FY_{t-1}, where FY_{t-1} is last quarter's SPF mean
forecast of GDP growth over the following four quarters and b is the full-sample OLS slope.
BVAR: government spending, purged F(1,4), real GDP, consumption (ND + S), federal surplus, bond yield, fed funds rate,
consumer confidence, inequality. Surprise = shock 1, news = shock 2. 4 lags, Minnesota prior (tightness 0.2), 5,000 draws,
1981Q4-2019Q4; 68% and 90% bands.
Output: Figures/Predetermined_purge_{news,surprise}_all.png, Figures/Predetermined_purge_measures_news.png,
        Tables/Table_Predetermined_Purge.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
X=np.column_stack([np.ones(len(d)),d.FYm_lag]); b=np.linalg.lstsq(X,d.F,rcond=None)[0][1]; d["F_pre"]=d.F-b*d.FYm_lag
print("slope on last quarter's GDP growth forecast %.2f | corr of the purged series with F %.2f, with FY(t-1) %.2f, with FY(t) %.2f"%(b,d.F_pre.corr(d.F),d.F_pre.corr(d.FYm_lag),d.F_pre.corr(d.FYm)))
sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]; p=4; T=len(d)
LABEL={"FEDGOV":"Government spending","F_pre":"$F_t(1,4)$, purged","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus","x10YBOND":"Bond yield","FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence"}
rng=np.random.default_rng(585858); rows=[]; store={}
for mn,mv in MEAS3.items():
    cols=["FEDGOV","F_pre","GDP","C_ndsv"]+sub+[mv]; y=d[cols].to_numpy(float)
    Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])),u.T).T; out=[]
    for si,nm in [(0,"surprise"),(1,"news")]:
        e=eta[:,si]; tss=((e-e.mean())**2).sum(); ps=[]
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); ps.append((1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1),pc+1,j))
        rj=[x for x in ps if x[0]<0.1]; out.append(f"{nm} {len(rj)} of 28"+(" ("+", ".join(f"factor {a_} with {b_} lag(s), p={c_:.2f}" for c_,a_,b_ in rj)+")" if rj else ""))
    print(f"{mn}: sufficiency rejections: "+"; ".join(out))
    irf,_=minnesota_irf(y,4,0.2,5000); store[mn]=(cols,irf,mv)
    for sname,sv in (("news","F_pre"),("surprise","FEDGOV")):
        si=cols.index(sv)
        for i,v in enumerate(cols):
            z=irf[:,:,i,si]; q=np.percentile(z,[5,16,50,84,95],axis=0); r={"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
            for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"],r[f"lo90_h{kk}"],r[f"hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[0,kk],q[4,kk]
            r["prob_neg_h0"]=(z[:,0]<0).mean(); r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
            if mn=="standard deviation" or v in (mv,"C_ndsv"): print(f"  {sname:8s} {r['variable'][:30]:30s} h0 {q[2,0]:+.2f}[{q[1,0]:+.2f},{q[3,0]:+.2f}] h2 {q[2,2]:+.2f}[{q[1,2]:+.2f},{q[3,2]:+.2f}] h4 {q[2,4]:+.2f}[{q[1,4]:+.2f},{q[3,4]:+.2f}] 90%[{q[0,4]:+.2f},{q[4,4]:+.2f}] h8 {q[2,8]:+.2f}[{q[1,8]:+.2f},{q[3,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
pd.DataFrame(rows).to_csv('Tables/Table_Predetermined_Purge.csv',index=False)
cols,irf,mv=store["standard deviation"]
for sname,sv in (("news","F_pre"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(2,5,figsize=(18,6.8)); si=cols.index(sv); ax.flat[9].axis("off")
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,si],LABEL.get(v,"Inequality (standard deviation)"))
    fig.suptitle(f"F(1,4) purged of last quarter's GDP growth forecast: responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/Predetermined_purge_{sname}_all.png',dpi=130); plt.close(fig)
fig,ax=plt.subplots(3,5,figsize=(17,9.2))
for r_,mn in enumerate(MEAS3):
    c2,i2,m2=store[mn]; s2=c2.index("F_pre")
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
    panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
    ax[r_,0].text(0,1.05,f"Predetermined purge: news shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/Predetermined_purge_measures_news.png',dpi=130); plt.close(fig)
