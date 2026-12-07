# Three models with the SPF GDP forecast revision ordered before n(1,4) inside the VAR.
# Order: spending, GDP forecast revision, n(1,4), ...  Shocks: surprise (1), macro news (2), spending news (3).
# Nondurables + services, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(818181)
NAME.update({"nY":"GDP forecast revision (SPF)"})
def suff3(cols,skip,p=4):
    y=d[cols].to_numpy(float); T=len(y)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; out={}
    for s,nm in [(0,"surprise"),(1,"macro"),(2,"news")]:
        ps=[]
        for pc in range(skip,NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
        out[nm]=np.array(ps)
    return out
# FAVAR: number of factors needed with this identification
for k in range(3,7):
    t=suff3(["FEDGOV","nY","N"]+MODELS["B_FAVAR"][1]+["C_SD_LNCONS_SA"]+[f"PC{i+1}" for i in range(k)],k)
    print(f"FAVAR with {k} factors: rejections surprise {int((t['surprise']<0.10).sum())}, macro {int((t['macro']<0.10).sum())}, news {int((t['news']<0.10).sum())} of {len(t['news'])} each")
rows=[]; macro_store={}
for key,(title,rest,pcs) in MODELS.items():
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV","nY","N"]+rest+[mv]+pcs; t=suff3(cols,len(pcs))
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
        rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
        r={"model":title,"inequality":mn}
        for nm in t: r[f"sufficiency_rejections_{nm}"]=int((t[nm]<0.10).sum()); r[f"sufficiency_min_p_{nm}"]=t[nm].min()
        r["sufficiency_tests_per_shock"]=len(t["news"])
        for s,tag in [(0,"surprise"),(1,"macro"),(2,"news")]:
            for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("nY","fy"),(rate,"rate")]:
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                if lab=="ineq": r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
        rows.append(r)
        print(f"{title:16s} {mn:18s} suff rej s/m/n {r['sufficiency_rejections_surprise']}/{r['sufficiency_rejections_macro']}/{r['sufficiency_rejections_news']} of {len(t['news'])}")
        print(f"   NEWS  ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} P>0 h0 {r['news_ineq_prob_pos_h0']:.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} | Y h4 {r['news_y_h4']:+.2f}[{r['news_y_lo_h4']:+.2f},{r['news_y_hi_h4']:+.2f}] falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | C h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f} | rate h4 {r['news_rate_h4']:+.2f} rises {r['news_rate_prob_pos_cum_0_4']:.2f}")
        print(f"   SURP  ineq h0 {r['surprise_ineq_h0']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']} | Y h0 {r['surprise_y_h0']:+.2f} | C h4 {r['surprise_c_h4']:+.2f}")
        print(f"   MACRO ineq h0 {r['macro_ineq_h0']:+.2f}[{r['macro_ineq_lo_h0']:+.2f},{r['macro_ineq_hi_h0']:+.2f}] h1 {r['macro_ineq_h1']:+.2f} h2 {r['macro_ineq_h2']:+.2f} P<0 h0 {1-r['macro_ineq_prob_pos_h0']:.2f} falls {1-r['macro_ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['macro_c_h4']:+.2f} rises {r['macro_c_prob_pos_cum_0_4']:.2f} | Y h4 {r['macro_y_h4']:+.2f} | G h4 {r['macro_g_h4']:+.2f} falls {1-r['macro_g_prob_pos_cum_0_4']:.2f} | FY h0 {r['macro_fy_h0']:+.2f}",flush=True)
    for s,sname,lab in [(2,"news","spending news"),(0,"surprise","surprise"),(1,"macro","macro news")]:
        fig,ax=plt.subplots(3,6,figsize=(20,9.2))
        for r_,mn in enumerate(MEAS3):
            cols,irf,mv=store[mn]; rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            for c,v in enumerate(["FEDGOV","nY","GDP","C_ndsv",rate]): panel(ax[r_,c],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,5],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"{title}: {lab} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Three_models_inVAR_n_{key}_{sname}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_Three_Models_inVAR_n.csv',index=False)
