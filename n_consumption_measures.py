"""
n_consumption_measures.py
n(1,4), not cleaned, ordered second after government spending. Responses of different consumption
measures to the news and surprise shocks, in the three models. Each consumption measure replaces
nondurables + services in the VAR. 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
Output: Tables/Table_n_Consumption_Measures.csv and two figures.
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(151515)
CM={"Total consumption":"CONS","Nondurables + services":"C_ndsv","Nondurables":"C_nd","Services":"C_sv","Durables":"C_dur"}
MV="C_SD_LNCONS_SA"; rows=[]; store={}
for key,(title,rest,pcs) in MODELS.items():
    for cn,cv in CM.items():
        cols=["FEDGOV","N"]+[cv if v=="C_ndsv" else v for v in rest]+[MV]+pcs
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[(key,cn)]=(cols,irf,cv)
        rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
        r={"model":title,"consumption":cn}
        for s,tag in [(0,"surprise"),(1,"news")]:
            for v,lab in [(cv,"c"),("GDP","y"),("FEDGOV","g"),(MV,"ineq"),(rate,"rate")]:
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[5,16,50,84,95],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
                r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
                if lab=="c": r[f"{tag}_c_qtrs_band_below0"]=int((q[3,:13]<0).sum()); r[f"{tag}_c_qtrs_band_above0"]=int((q[1,:13]>0).sum()); r[f"{tag}_c_min_median"]=q[2].min(); r[f"{tag}_c_h_of_min"]=int(q[2].argmin())
        rows.append(r)
        print(f"{title[:5]:5s} {cn:23s} NEWS C h0 {r['news_c_h0']:+.2f}[{r['news_c_lo_h0']:+.2f},{r['news_c_hi_h0']:+.2f}] h1 {r['news_c_h1']:+.2f} h2 {r['news_c_h2']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f}[{r['news_c_lo_h8']:+.2f},{r['news_c_hi_h8']:+.2f}] h12 {r['news_c_h12']:+.2f} h16 {r['news_c_h16']:+.2f} | falls 0-4 {1-r['news_c_prob_pos_cum_0_4']:.2f} 0-8 {1-r['news_c_prob_pos_cum_0_8']:.2f} | q<0 {r['news_c_qtrs_band_below0']} q>0 {r['news_c_qtrs_band_above0']} | ineq h0 {r['news_ineq_h0']:+.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | G h8 {r['news_g_h8']:+.2f} || SURPRISE C h0 {r['surprise_c_h0']:+.2f}[{r['surprise_c_lo_h0']:+.2f},{r['surprise_c_hi_h0']:+.2f}] h4 {r['surprise_c_h4']:+.2f}[{r['surprise_c_lo_h4']:+.2f},{r['surprise_c_hi_h4']:+.2f}] h8 {r['surprise_c_h8']:+.2f} rises 0-4 {r['surprise_c_prob_pos_cum_0_4']:.2f} | ineq falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_n_Consumption_Measures.csv',index=False)
for s,sname in [(1,"news"),(0,"surprise")]:
    fig,ax=plt.subplots(len(CM),3,figsize=(13,2.7*len(CM)))
    for r_,cn in enumerate(CM):
        for c_,(key,(title,_,_)) in enumerate(MODELS.items()):
            cols,irf,cv=store[(key,cn)]; panel(ax[r_,c_],irf[:,:,cols.index(cv),s],f"{cn}: {title}")
    fig.suptitle(f"Consumption responses to the {sname} shock, n(1,4) not cleaned",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(); fig.savefig(f'Figures/n_consumption_measures_{sname}.png',dpi=130); plt.close(fig)
