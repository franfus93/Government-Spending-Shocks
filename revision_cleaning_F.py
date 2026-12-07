"""
revision_cleaning_F.py
F(1,4) (the level of the SPF spending forecast) projected on the REVISIONS in the other SPF forecasts
(GDP growth, inflation, Treasury bill rate, unemployment; quarters ahead, and current quarter).
Compared with the projection on the forecast LEVELS (the earlier static purge on four forecasts).
Three models, nondurables + services, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
Output: Tables/Table_Revision_Cleaning_F.csv and figures.
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
rsrc=open('revision_cleaning.py').read()
exec(rsrc.split("SETS={")[0])
rng=np.random.default_rng(141414)
print("correlation of F(1,4) with each revision:",{k:round(float(d.F.corr(d[k])),2) for k in ALL})
print("correlation of F(1,4) with each forecast level:",{k:round(float(d.F.corr(d[k])),2) for k in LV})
SETS={"revisions ahead":AH,"revisions ahead+now":ALL,"levels":LV}
for sn,S in SETS.items():
    r,r2,b=stat_purge(d.F.to_numpy(),d[S].to_numpy()); d[f"F_s_{sn}"]=r
    dd,bd=dyn_purge4(d.F.to_numpy(),d[S].to_numpy()); d[f"F_d_{sn}"]=dd
    print(f"{sn}: R2 of F(1,4) on them {r2:.2f} | corr(residual, F) {np.corrcoef(r,d.F)[0,1]:.2f} | static slopes {np.round(b,2)}")
NAME.update({"nY":"GDP forecast revision (SPF)"})
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    VARS={"none":(["FEDGOV","F"],1)}
    for sn,S in SETS.items():
        VARS[f"static, {sn}"]=(["FEDGOV",f"F_s_{sn}"],1); VARS[f"dynamic, {sn}"]=(["FEDGOV",f"F_d_{sn}"],1)
        if sn!="levels": VARS[f"in-VAR, {sn}"]=(["FEDGOV"]+S+["F"],len(S)+1)
    for vn,(head,si) in VARS.items():
        store={}
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,2500)
            rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"; store[mn]=(cols,irf,mv,rate)
            r={"model":title,"cleaning":vn,"inequality":mn,"n":len(cols)}
            for s,tag in [(0,"surprise"),(si,"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
            rows.append(r)
            if mn=="standard deviation":
                print(f"{title[:5]:5s} {vn:28s} n={len(cols):2d} NEWS C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} rises {r['news_g_prob_pos_cum_0_8']:.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
        if vn=="static, revisions ahead+now":
            for s,sname in [(si,"news"),(0,"surprise")]:
                fig,ax=plt.subplots(3,5,figsize=(17,9.2))
                for r_,mn in enumerate(MEAS3):
                    cols,irf,mv,rate=store[mn]
                    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
                    panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
                    ax[r_,0].text(0,1.05,f"{title}: {sname} shock, F(1,4) projected on eight SPF forecast revisions, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
                fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Revision_cleaning_F_{key}_{sname}.png',dpi=130); plt.close(fig)
    pd.DataFrame(rows).to_csv('Tables/Table_Revision_Cleaning_F.csv',index=False)
