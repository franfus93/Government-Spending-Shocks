# Responses to the news shock identified with n_t(1,4) in the 11-variable VAR with consumption.
import sys, numpy as np, pandas as pd
sys.argv=['x','1']
exec(open('var_consumption_news.py').read().split("CONS = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(12345)
cols=["FEDGOV","N","GDP","CONS","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S","C_SD_LNCONS_SA"]
names=["Government Spending",r"$n_t(1,4)$","Real GDP","Aggregate Consumption","Federal Surplus","Bond Yield","Real Exchange Rate","Corporate Profits","Fed Funds Rate","Consumer Confidence","Consumption Inequality"]
irf=bvar_irf(d[cols].to_numpy(float),4,False,5000)
h=np.arange(HOR)
fig,ax=plt.subplots(3,4,figsize=(15,8.6))
ax=ax.ravel()
for i,nm in enumerate(names):
    q=np.percentile(irf[:,:,i,1],[16,50,84],axis=0)
    ax[i].fill_between(h,q[0],q[2],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    ax[i].plot(h,q[1],'k-.',lw=1.5)
    ax[i].axhline(0,color='r',lw=1)
    ax[i].set_xlim(0,HOR-1); ax[i].set_xlabel(nm,fontsize=13)
    ax[i].yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
    print(nm, " ".join(f"h{k}:{q[1,k]:+.2f}[{q[0,k]:+.2f},{q[2,k]:+.2f}]" for k in (0,2,4,8,12,16)))
ax[11].axis('off')
fig.tight_layout()
fig.savefig('Figures/IRF_news_n14_with_consumption.png',dpi=160)
