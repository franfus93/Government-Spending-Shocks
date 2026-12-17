# Specification A (F(1,4) purged of the 4-quarter SPF GDP forecast) with alternative inequality measures.
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(808)
d["F_purged_FY"],_=purge(d.F.to_numpy(),np.column_stack([d.FY]))
d["C5010x"]=100*d.C_5010_LNCONS_SA
MEAS={"Standard deviation":"C_SD_LNCONS_SA","Gini coefficient":"GINI","90-10 percentile gap":"C_9010_LNCONS_SA","90-50 percentile gap":"C_9050_LNCONS_SA","50-10 percentile gap":"C5010x"}
SYS={"11 variables":MACRO,"8 variables":["GDP","CONS","SUR","x10YBOND","FED_FUNDS"]}
h=np.arange(HOR); rows=[]
fig,ax=plt.subplots(len(MEAS),4,figsize=(15,2.9*len(MEAS)))
for r,(mn,mv) in enumerate(MEAS.items()):
    sd=d[mv].diff().std()
    for c,(sn,rest) in enumerate(SYS.items()):
        cols=["FEDGOV","F_purged_FY"]+rest+[mv]
        for p in (4,3,2):
            irf=bvar_irf(d[cols].to_numpy(float),p,False,5000 if p==4 else 2000)
            x=irf[:,:,-1,1]; s=irf[:,:,-1,0]; cn=irf[:,:,cols.index("CONS"),1]
            q=np.percentile(x,[16,50,84],axis=0)
            row={"measure":mn,"system":sn,"lags":p,"sd_quarterly_change":sd}
            for k in (0,1,2,3,4,8): row[f"news_h{k}"],row[f"news_lo_h{k}"],row[f"news_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
            row["news_h0_in_sd"]=q[1,0]/sd
            row["news_prob_pos_h0"]=(x[:,0]>0).mean(); row["news_prob_pos_cum_0_2"]=(x[:,:3].sum(1)>0).mean(); row["news_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
            row["surprise_prob_neg_cum_0_4"]=(s[:,:5].sum(1)<0).mean(); row["surprise_min_median_0_8"]=np.median(s,axis=0)[:9].min()
            row["c_prob_neg_cum_0_4"]=(cn[:,:5].sum(1)<0).mean()
            rows.append(row)
            print(f"p={p} {sn:12s} {mn:22s} news h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] ({row['news_h0_in_sd']:+.2f} sd) h1 {q[1,1]:+.2f} h2 {q[1,2]:+.2f} h3 {q[1,3]:+.2f} | P>0 h0 {row['news_prob_pos_h0']:.2f} cum0-2 {row['news_prob_pos_cum_0_2']:.2f} cum0-4 {row['news_prob_pos_cum_0_4']:.2f} | surprise falls {row['surprise_prob_neg_cum_0_4']:.2f} | P(C<0) {row['c_prob_neg_cum_0_4']:.2f}",flush=True)
            if p==4:
                for off,(z,lab) in enumerate([(x,"news"),(s,"surprise")]):
                    a=ax[r,c+2*off]; qq=np.percentile(z,[5,16,50,84,95],axis=0)
                    a.fill_between(h,qq[0],qq[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,qq[1],qq[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
                    a.plot(h,qq[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1)
                    a.set_xlabel(f"{mn}: {lab} shock, {sn}",fontsize=11); a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
fig.tight_layout(); fig.savefig('Figures/IRF_news_purged_inequality_measures.png',dpi=140)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_Inequality_Measures.csv',index=False)
