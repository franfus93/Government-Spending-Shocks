# 11-variable VAR, purged F(1,4), nondurables + services: alternative inequality measures.
# Output: Tables/Table_News_Purged_NDS_Inequality_Measures.csv, Figures/IRF_news_purged_NDS_VAR_inequality_measures.png
import numpy as np, pandas as pd
src=open('news_purged_consumption_measures.py').read()
exec(src.split("rows=[]\nfor sn in")[0])
rng=np.random.default_rng(2468)
MEAS5={"Standard deviation":"C_SD_LNCONS_SA","Gini coefficient":"GINI","90-10 gap":"C_9010_LNCONS_SA","90-50 gap":"C_9050_LNCONS_SA","50-10 gap":"C5010x"}
h=np.arange(HOR); rows=[]
fig,ax=plt.subplots(len(MEAS5),4,figsize=(15,2.8*len(MEAS5)))
def panel(a,x,name):
    q=np.percentile(x,[5,16,50,84,95],axis=0)
    a.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(h,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(name,fontsize=11)
    a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
for r,(mn,mv) in enumerate(MEAS5.items()):
    sd=d[mv].diff().std()
    for p,lam in [(4,0.2),(4,None),(4,0.5),(4,0.1),(3,0.2),(2,0.2)]:
        cols=cols_for("medium VAR (11)","C_ndsv",mv)
        irf,_=minnesota_irf(d[cols].to_numpy(float),p,lam,5000 if (p==4 and lam==0.2) else 2500)
        x=irf[:,:,-1,1]; s=irf[:,:,-1,0]; c=irf[:,:,cols.index("C_ndsv"),1]; y=irf[:,:,cols.index("GDP"),1]
        q=np.percentile(x,[16,50,84],axis=0); qs=np.percentile(s,[16,50,84],axis=0)
        row={"inequality":mn,"lags":p,"prior":"flat" if lam is None else f"Minnesota {lam}"}
        for k in (0,1,2,4,8): row[f"news_h{k}"],row[f"news_lo_h{k}"],row[f"news_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
        row["news_h0_in_sd"]=q[1,0]/sd; row["news_prob_pos_h0"]=(x[:,0]>0).mean(); row["news_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
        row["news_quarters_band_above_0"]=int((q[0,:9]>0).sum())
        row["surprise_min_median_0_8"]=qs[1,:9].min(); row["surprise_prob_neg_cum_0_4"]=(s[:,:5].sum(1)<0).mean(); row["surprise_quarters_band_below_0"]=int((qs[2,:9]<0).sum())
        row["c_prob_neg_cum_0_4"]=(c[:,:5].sum(1)<0).mean(); row["y_prob_neg_cum_0_4"]=(y[:,:5].sum(1)<0).mean()
        rows.append(row)
        print(f"{mn:20s} p={p} {row['prior']:13s} news h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] ({row['news_h0_in_sd']:+.2f} sd) h1 {q[1,1]:+.2f} h2 {q[1,2]:+.2f} h4 {q[1,4]:+.2f} | P>0 h0 {row['news_prob_pos_h0']:.2f} cum {row['news_prob_pos_cum_0_4']:.2f} qtrs>0 {row['news_quarters_band_above_0']} | surprise falls {row['surprise_prob_neg_cum_0_4']:.2f} qtrs<0 {row['surprise_quarters_band_below_0']} | P(C<0) {row['c_prob_neg_cum_0_4']:.2f} P(Y<0) {row['y_prob_neg_cum_0_4']:.2f}",flush=True)
        if p==4 and lam==0.2:
            panel(ax[r,0],x,f"{mn}: news shock"); panel(ax[r,1],s,f"{mn}: surprise shock")
            panel(ax[r,2],c,"Consumption (ND+S): news shock"); panel(ax[r,3],y,"Real GDP: news shock")
fig.tight_layout(); fig.savefig('Figures/IRF_news_purged_NDS_VAR_inequality_measures.png',dpi=140)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_NDS_Inequality_Measures.csv',index=False)
