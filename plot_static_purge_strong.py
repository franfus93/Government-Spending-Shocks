"""
plot_static_purge_strong.py
Informationally sufficient VAR in which consumption falls on impact after a news shock (from impact_consumption_search.py).
News measure: F(1,4) purged statically of the SPF GDP growth forecast (OLS residual, both built from SPF means).
This is the specification with the strongest and most persistent rise in inequality (impact_consumption_inequality_search.py).
Order: government spending, purged F(1,4), real GDP, consumption (nondurables + services), 10-year bond yield, consumer
confidence, S&P 500, unemployment rate, consumption inequality. 9 variables, 4 lags, Minnesota prior (tightness 0.2),
5,000 draws, 1981Q4-2019Q4. Surprise = shock 1, news = shock 2.
Output: Figures/Static_purge_strong_{news,surprise}_all.png, Figures/Static_purge_strong_measures_news.png,
        Tables/Table_Static_Purge_Strong.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
sub=["x10YBOND","CSCICP03USM665S","SP500","UNRATE"]
LABEL={"FEDGOV":"Government spending","F_res":"$F_t(1,4)$, purged","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","x10YBOND":"Bond yield","CP_REAL":"Corporate profits","SP500":"S&P 500","UNRATE":"Unemployment rate","LWAGE":"Real wage","CSCICP03USM665S":"Consumer confidence"}
print("corr of purged F with F %.2f, with the GDP growth forecast %.2f"%(d.F_res.corr(d.F),d.F_res.corr(d.FYm)))
rng=np.random.default_rng(525252); rows=[]; store={}
for mn,mv in MEAS3.items():
    cols=["FEDGOV","F_res","GDP","C_ndsv"]+sub+[mv]; y=d[cols].to_numpy(float); T=len(y); p=4
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T
    rej={}
    for si,nm in [(0,"surprise"),(1,"news")]:
        ps=[]; e=eta[:,si]; tss=((e-e.mean())**2).sum()
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
        rej[nm]=(int((np.array(ps)<0.1).sum()),min(ps))
    print(f"{mn}: sufficiency rejections of 28: surprise {rej['surprise'][0]} (min p {rej['surprise'][1]:.2f}), news {rej['news'][0]} (min p {rej['news'][1]:.2f})")
    irf,_=minnesota_irf(y,4,0.2,5000); store[mn]=(cols,irf,mv)
    for sname,sv in (("news","F_res"),("surprise","FEDGOV")):
        si=cols.index(sv)
        for i,v in enumerate(cols):
            z=irf[:,:,i,si]; q=np.percentile(z,[5,16,50,84,95],axis=0); r={"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
            for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"],r[f"lo90_h{kk}"],r[f"hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[0,kk],q[4,kk]
            r["prob_neg_h0"]=(z[:,0]<0).mean(); r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
            if mn=="standard deviation" or v in (mv,"C_ndsv"): print(f"  {sname:8s} {r['variable'][:32]:32s} h0 {q[2,0]:+.2f}[{q[1,0]:+.2f},{q[3,0]:+.2f}] 90%[{q[0,0]:+.2f},{q[4,0]:+.2f}] h2 {q[2,2]:+.2f}[{q[1,2]:+.2f},{q[3,2]:+.2f}] h4 {q[2,4]:+.2f}[{q[1,4]:+.2f},{q[3,4]:+.2f}] h8 {q[2,8]:+.2f}[{q[1,8]:+.2f},{q[3,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
pd.DataFrame(rows).to_csv('Tables/Table_Static_Purge_Strong.csv',index=False)
cols,irf,mv=store["standard deviation"]
for sname,sv in (("news","F_res"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(2,5,figsize=(18,6.8)); si=cols.index(sv); ax.flat[9].axis("off")
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,si],LABEL.get(v,"Inequality (standard deviation)"))
    fig.suptitle(f"Sufficient VAR with statically purged F(1,4): responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/Static_purge_strong_{sname}_all.png',dpi=130); plt.close(fig)
fig,ax=plt.subplots(3,5,figsize=(17,9.2))
for r_,mn in enumerate(MEAS3):
    c2,i2,m2=store[mn]; s2=c2.index("F_res")
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
    panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
    ax[r_,0].text(0,1.05,f"Statically purged F(1,4): news shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/Static_purge_strong_measures_news.png',dpi=130); plt.close(fig)
