# IRFs to the news shock (purged F(1,4)) with nondurables + services as aggregate consumption.
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4.
import numpy as np, pandas as pd
src=open('news_purged_consumption_measures.py').read()
exec(src.split("rows=[]\nfor sn in")[0])
rng=np.random.default_rng(1357)
LAB={"FEDGOV":"Government Spending","F_p":r"$F_t(1,4)$, purged","GDP":"Real GDP","C_ndsv":"Consumption (nondurables + services)","SUR":"Federal Surplus","x10YBOND":"Bond Yield","RER":"Real Exchange Rate","CP_REAL":"Corporate Profits","FED_FUNDS":"Fed Funds Rate","CSCICP03USM665S":"Consumer Confidence","C_SD_LNCONS_SA":"Consumption Inequality (s.d.)","C5010x":"Consumption Inequality (50-10 gap)"}
h=np.arange(HOR)
def panel(a,x,name):
    q=np.percentile(x,[5,16,50,84,95],axis=0)
    a.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(h,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(name,fontsize=12)
    a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
for sn,tag in [("medium VAR (11)","VAR"),("FAVAR with consumption","FAVAR")]:
    cols=cols_for(sn,"C_ndsv","C_SD_LNCONS_SA"); irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000)
    cols2=cols_for(sn,"C_ndsv","C5010x"); irf2,_=minnesota_irf(d[cols2].to_numpy(float),4,0.2,5000)
    show=[c for c in cols if not c.startswith("PC")]
    n=len(show)+1; nr=int(np.ceil(n/4)); fig,ax=plt.subplots(nr,4,figsize=(15,2.9*nr)); ax=ax.ravel()
    for i,v in enumerate(show): panel(ax[i],irf[:,:,cols.index(v),1],LAB[v])
    panel(ax[len(show)],irf2[:,:,cols2.index("C5010x"),1],LAB["C5010x"])
    for j in range(n,len(ax)): ax[j].axis('off')
    fig.tight_layout(); fig.savefig(f'Figures/IRF_news_purged_NDS_{tag}.png',dpi=140); plt.close(fig)
    for v in ["FEDGOV","GDP","C_ndsv","C_SD_LNCONS_SA"]:
        q=np.percentile(irf[:,:,cols.index(v),1],[16,50,84],axis=0)
        print(f"{tag:6s} {LAB[v][:36]:36s}"," ".join(f"h{k}:{q[1,k]:+.2f}[{q[0,k]:+.2f},{q[2,k]:+.2f}]" for k in (0,1,2,4,8,12,16)))
    q=np.percentile(irf2[:,:,cols2.index("C5010x"),1],[16,50,84],axis=0)
    print(f"{tag:6s} {'50-10 gap':36s}"," ".join(f"h{k}:{q[1,k]:+.2f}[{q[0,k]:+.2f},{q[2,k]:+.2f}]" for k in (0,1,2,4,8,12,16)))
