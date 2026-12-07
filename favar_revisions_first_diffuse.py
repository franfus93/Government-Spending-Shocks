"""
favar_revisions_first_diffuse.py
FAVAR with diffuse (Jeffreys) priors and the four SPF forecast revisions (GDP growth, inflation, T-bill rate,
unemployment; quarters ahead) ordered FIRST, before government spending.
Order: four revisions, spending, news variable, GDP, consumption (nondurables + services), surplus, bond yield,
inequality, PC1-PC4.  Surprise = spending innovation; news = news-variable innovation; both orthogonal to the
current forecast revisions. Run with F(1,4) and with n(1,4); for comparison, the revisions ordered after spending.
4 lags, 1981Q4-2019Q4. Explosive draws discarded, as in main_var.m.
Output: Tables/Table_FAVAR_Revisions_First_Diffuse.csv and figures.
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
rsrc=open('revision_cleaning.py').read()
exec(rsrc.split("SETS={")[0])
rng=np.random.default_rng(171717)
title,rest,pcs=MODELS["B_FAVAR"]; rows=[]
NAME.update({"N":"$n_t(1,4)$","F":"$F_t(1,4)$"})
for NV in ["F","N"]:
    for oname,head in [("revisions first",AH+["FEDGOV",NV]),("revisions after spending",["FEDGOV"]+AH+[NV])]:
        store={}
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs; ig,inw=cols.index("FEDGOV"),cols.index(NV)
            y=d[cols].to_numpy(float); p=4; T=len(y)
            X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
            eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; suf={}
            for s,nm in [(ig,"surprise"),(inw,"news")]:
                ps=[]
                for pc in range(len(pcs),NPC):
                    for j in range(1,5):
                        Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                        b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                        ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
                suf[nm]=np.array(ps)
            irf,_=minnesota_irf(y,4,None,5000)
            r={"news_variable":NV,"ordering":oname,"inequality":mn,"n":len(cols)}
            for nm in suf: r[f"sufficiency_rejections_{nm}"]=int((suf[nm]<0.10).sum()); r[f"sufficiency_min_p_{nm}"]=suf[nm].min()
            if irf is None: r["note"]="no stable draws"; rows.append(r); print(NV,oname,mn,"no stable draws"); continue
            store[mn]=(cols,irf,mv)
            for s,tag in [(ig,"surprise"),(inw,"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate"),(NV,"newsvar")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
                    if lab=="ineq": r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
            rows.append(r)
            print(f"{NV} {oname:24s} {mn:18s} suff rej s/n {r['sufficiency_rejections_surprise']}/{r['sufficiency_rejections_news']} of {len(suf['news'])} | NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} P>0 {r['news_ineq_prob_pos_h0']:.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f}[{r['news_c_lo_h8']:+.2f},{r['news_c_hi_h8']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y h4 {r['news_y_h4']:+.2f} falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} rises {r['news_g_prob_pos_cum_0_8']:.2f} | bond rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq h0 {r['surprise_ineq_h0']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] h8 {r['surprise_ineq_h8']:+.2f} falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']} | Y h0 {r['surprise_y_h0']:+.2f} | C h4 {r['surprise_c_h4']:+.2f}",flush=True)
        if oname=="revisions first" and len(store)==3:
            for sname in ("news","surprise"):
                fig,ax=plt.subplots(3,5,figsize=(17,9.2))
                for r_,mn in enumerate(MEAS3):
                    cols,irf,mv=store[mn]; s=cols.index(NV) if sname=="news" else cols.index("FEDGOV")
                    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
                    panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
                    ax[r_,0].text(0,1.05,f"FAVAR, diffuse prior, SPF revisions first: {sname} shock ({'F' if NV=='F' else 'n'}(1,4)), inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
                fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_revisions_first_diffuse_{NV}_{sname}.png',dpi=130); plt.close(fig)
        pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Revisions_First_Diffuse.csv',index=False)
