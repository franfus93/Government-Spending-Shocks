# Responses to the news shock identified with F(1,4) purged of SPF GDP forecasts (11-variable VAR, 4 lags).
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(12345)
cols=["FEDGOV","F_purged"]+MACRO+[INEQ]
names=["Government Spending",r"$F_t(1,4)$, purged","Real GDP","Aggregate Consumption","Federal Surplus","Bond Yield","Real Exchange Rate","Corporate Profits","Fed Funds Rate","Consumer Confidence","Consumption Inequality"]
irf=bvar_irf(d[cols].to_numpy(float),4,False,5000)
h=np.arange(HOR)
fig,ax=plt.subplots(3,4,figsize=(15,8.6)); ax=ax.ravel()
for i,nm in enumerate(names):
    q=np.percentile(irf[:,:,i,1],[5,16,50,84,95],axis=0)
    ax[i].fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0)
    ax[i].fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    ax[i].plot(h,q[2],'k-.',lw=1.5); ax[i].axhline(0,color='r',lw=1)
    ax[i].set_xlim(0,HOR-1); ax[i].set_xlabel(nm,fontsize=13)
    ax[i].yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
    print(f"{nm:28s}"," ".join(f"h{k}:{q[2,k]:+.2f}[{q[1,k]:+.2f},{q[3,k]:+.2f}]" for k in (0,2,4,8,12,16)))
ax[11].axis('off'); fig.tight_layout()
fig.savefig('Figures/IRF_news_F_purged_GDP_forecasts.png',dpi=160)
