# IRFs to the news shock for four cleaned-news specifications (11-variable VAR, 4 lags, 1981Q4-2019Q4).
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(2027)
d["F_purged_FY"],_=purge(d.F.to_numpy(),np.column_stack([d.FY]))
LAB={"FEDGOV":"Government Spending","GDP":"Real GDP","CONS":"Aggregate Consumption","SUR":"Federal Surplus","x10YBOND":"Bond Yield","RER":"Real Exchange Rate","CP_REAL":"Corporate Profits","FED_FUNDS":"Fed Funds Rate","CSCICP03USM665S":"Consumer Confidence",INEQ:"Consumption Inequality","Y_now":"GDP nowcast (SPF)","FY":"GDP forecast (SPF)","nY_now":"GDP nowcast revision","nY":"GDP forecast revision","F":r"$F_t(1,4)$","N":r"$n_t(1,4)$","F_purged_FY":r"$F_t(1,4)$, purged","F_rel":r"$F_t(1,4)$ minus GDP forecast"}
S={
 "A_F_purged_4q_GDP_forecast": ("A. $F_t(1,4)$ purged of the 4-quarter GDP forecast",(["FEDGOV","F_purged_FY"]+MACRO+[INEQ],"F_purged_FY")),
 "B_F_minus_GDP_forecast": ("B. $F_t(1,4)$ minus GDP forecast",(["FEDGOV","F_rel"]+MACRO+[INEQ],"F_rel")),
 "C_F_after_forecasts_GDP_C": ("C. $F_t(1,4)$ after GDP forecasts, GDP and consumption",(["FEDGOV","Y_now","FY","GDP","CONS","F"]+MACRO[2:]+[INEQ],"F")),
 "D_n_after_revisions_GDP_C": ("D. $n_t(1,4)$ after GDP forecast revisions, GDP and consumption",(["FEDGOV","nY_now","nY","GDP","CONS","N"]+MACRO[2:]+[INEQ],"N")),
}
h=np.arange(HOR)
def panel(ax,x,name):
    q=np.percentile(x,[5,16,50,84,95],axis=0)
    ax.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0)
    ax.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    ax.plot(h,q[2],'k-.',lw=1.5); ax.axhline(0,color='r',lw=1); ax.set_xlim(0,HOR-1); ax.set_xlabel(name,fontsize=12)
    ax.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
MAIN=["FEDGOV","GDP","CONS","FED_FUNDS",INEQ]
figc,axc=plt.subplots(4,5,figsize=(17,12))
for r,(key,(title,(cols,nw))) in enumerate(S.items()):
    irf=bvar_irf(d[cols].to_numpy(float),4,False,5000); s=cols.index(nw)
    for c,v in enumerate(MAIN): panel(axc[r,c],irf[:,:,cols.index(v),s],LAB[v])
    axc[r,0].set_title(title,loc='left',fontsize=13,fontweight='bold')
    n=len(cols); nr=int(np.ceil(n/4)); fig,ax=plt.subplots(nr,4,figsize=(15,2.9*nr)); ax=ax.ravel()
    for i,v in enumerate(cols): panel(ax[i],irf[:,:,i,s],LAB[v])
    for j in range(n,len(ax)): ax[j].axis('off')
    fig.suptitle(title,x=0.01,ha='left',fontsize=14,fontweight='bold'); fig.tight_layout(); fig.savefig(f'Figures/IRF_news_cleaned_{key}.png',dpi=140); plt.close(fig)
figc.tight_layout(); figc.savefig('Figures/IRF_news_cleaned_comparison.png',dpi=140)
