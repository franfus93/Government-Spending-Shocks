# IRFs for the three models with the spending-share news measure (F(1,4) minus the SPF GDP forecast).
# Nondurables + services, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Surprise = shock 1, news = shock 2.
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(616161)
d["F_share"]=d.F-d.FY; rows=[]
for key,(title,rest,pcs) in MODELS.items():
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV","F_share"]+rest+[mv]+pcs; ps=suff_k(cols,len(pcs))
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
        rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
        r={"model":title,"inequality":mn,"sufficiency_rejections_10pct":int((ps<0.10).sum()),"sufficiency_tests":len(ps),"sufficiency_min_p":ps.min()}
        for s,tag in [(0,"surprise"),(1,"news")]:
            for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                if lab=="ineq": r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
        rows.append(r)
        print(f"{title:16s} {mn:18s} suff {r['sufficiency_rejections_10pct']}/{len(ps)} (min p {ps.min():.2f}) | NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | G h1 {r['news_g_h1']:+.2f} h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} | Y h0 {r['news_y_h0']:+.2f} h4 {r['news_y_h4']:+.2f}[{r['news_y_lo_h4']:+.2f},{r['news_y_hi_h4']:+.2f}] falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | C h0 {r['news_c_h0']:+.2f} h1 {r['news_c_h1']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f} | rate h4 {r['news_rate_h4']:+.2f} rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq h0 {r['surprise_ineq_h0']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']} | Y h0 {r['surprise_y_h0']:+.2f} | C h4 {r['surprise_c_h4']:+.2f}",flush=True)
    for s,sname in [(1,"news"),(0,"surprise")]:
        fig,ax=plt.subplots(3,5,figsize=(17,9.2))
        for r_,mn in enumerate(MEAS3):
            cols,irf,mv=store[mn]; rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            for c,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,c],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"{title}: {sname} shock (spending-share news), inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Three_models_share_{key}_{sname}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_Three_Models_share.csv',index=False)
