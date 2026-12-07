# Local-projection responses to the news shock identified with n_t(1,4), 11 variables.
import numpy as np, pandas as pd
exec(open('lp_consumption_news.py').read().split("rows = []")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
cols=["FEDGOV","N","GDP","CONS","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S","C_SD_LNCONS_SA"]
names=["Government Spending",r"$n_t(1,4)$","Real GDP","Aggregate Consumption","Federal Surplus","Bond Yield","Real Exchange Rate","Corporate Profits","Fed Funds Rate","Consumer Confidence","Consumption Inequality"]
r=lp(cols,4,"N")
h=np.arange(HOR)
fig,ax=plt.subplots(3,4,figsize=(15,8.6)); ax=ax.ravel()
for i,(c,nm) in enumerate(zip(cols,names)):
    b,s=r[c]
    ax[i].fill_between(h,b-1.645*s,b+1.645*s,color=(0,0,1),alpha=0.10,linewidth=0)
    ax[i].fill_between(h,b-s,b+s,color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    ax[i].plot(h,b,'k-.',lw=1.5); ax[i].axhline(0,color='r',lw=1)
    ax[i].set_xlim(0,HOR-1); ax[i].set_xlabel(nm,fontsize=13)
    ax[i].yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
    print(f"{c:16s}"," ".join(f"h{k}:{b[k]:+.2f}({b[k]/s[k]:+.1f})" if s[k]>1e-9 else f"h{k}:{b[k]:+.2f}" for k in (0,1,2,4,8,12,16)))
ax[11].axis('off'); fig.tight_layout()
fig.savefig('Figures/LP_news_n14_with_consumption.png',dpi=160)
