# Specification A (F(1,4) purged of the 4-quarter SPF GDP forecast) in smaller VARs, 1981Q4-2019Q4.
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(606)
d["F_purged_FY"],_=purge(d.F.to_numpy(),np.column_stack([d.FY]))
SYS={
 "11 variables (medium)": MACRO,
 "8 variables: + surplus, bond yield, fed funds": ["GDP","CONS","SUR","x10YBOND","FED_FUNDS"],
 "7 variables: + surplus, bond yield": ["GDP","CONS","SUR","x10YBOND"],
 "6 variables: + fed funds": ["GDP","CONS","FED_FUNDS"],
 "5 variables: spending, news, GDP, consumption, inequality": ["GDP","CONS"],
}
LAB={"FEDGOV":"Government Spending","GDP":"Real GDP","CONS":"Aggregate Consumption",INEQ:"Consumption Inequality"}
MAIN=["FEDGOV","GDP","CONS",INEQ]; h=np.arange(HOR); rows=[]
fig,ax=plt.subplots(len(SYS),4,figsize=(14,3.0*len(SYS)))
for r,(name,rest) in enumerate(SYS.items()):
    cols=["FEDGOV","F_purged_FY"]+rest+[INEQ]
    for p in (4,3,2):
        irf=bvar_irf(d[cols].to_numpy(float),p,False,5000 if p==4 else 2000)
        row={"system":name,"lags":p}
        for v,lab in [("CONS","c"),("GDP","y"),("FEDGOV","g"),(INEQ,"ineq")]:
            x=irf[:,:,cols.index(v),1]; q=np.percentile(x,[16,50,84],axis=0)
            for k in (0,1,2,4,8):
                row[f"{lab}_h{k}"],row[f"{lab}_lo_h{k}"],row[f"{lab}_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
            row[f"{lab}_prob_neg_cum_0_4"]=(x[:,:5].sum(1)<0).mean(); row[f"{lab}_prob_neg_cum_0_8"]=(x[:,:9].sum(1)<0).mean()
            if p==4:
                qq=np.percentile(x,[5,16,50,84,95],axis=0); a=ax[r,MAIN.index(v)]
                a.fill_between(h,qq[0],qq[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,qq[1],qq[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
                a.plot(h,qq[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(LAB[v],fontsize=12)
                a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
        row["ineq_prob_pos_h0"]=(irf[:,0,-1,1]>0).mean(); row["ineq_surprise_prob_neg_cum_0_4"]=(irf[:,:5,-1,0].sum(1)<0).mean()
        rows.append(row)
        print(f"p={p} {name[:28]:28s} ineq "+" ".join(f"h{k} {row[f'ineq_h{k}']:+.2f}[{row[f'ineq_lo_h{k}']:+.2f},{row[f'ineq_hi_h{k}']:+.2f}]" for k in (0,1,2,4))
              +f" P>0 h0 {row['ineq_prob_pos_h0']:.2f} cum {1-row['ineq_prob_neg_cum_0_4']:.2f} | C h0 {row['c_h0']:+.2f}[{row['c_lo_h0']:+.2f},{row['c_hi_h0']:+.2f}] h2 {row['c_h2']:+.2f} h4 {row['c_h4']:+.2f} h8 {row['c_h8']:+.2f} P(C<0) 0-4 {row['c_prob_neg_cum_0_4']:.2f} 0-8 {row['c_prob_neg_cum_0_8']:.2f} | P(Y<0) {row['y_prob_neg_cum_0_4']:.2f} | G h4 {row['g_h4']:+.2f} P(G>0) {1-row['g_prob_neg_cum_0_8']:.2f} | surprise ineq falls {row['ineq_surprise_prob_neg_cum_0_4']:.2f}",flush=True)
    ax[r,0].set_title(name,loc='left',fontsize=13,fontweight='bold')
fig.tight_layout(); fig.savefig('Figures/IRF_news_purged_small_VARs.png',dpi=140)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_Small_VAR.csv',index=False)
