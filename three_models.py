"""
three_models.py
Three models x three inequality measures, static purge of F(1,4), nondurables + services,
4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Surprise = shock 1, news = shock 2.
  A. Small-scale VAR (8):  spending, news, GDP, consumption, bond yield, fed funds, S&P 500, inequality
  B. FAVAR (7 + 4):        spending, news, GDP, consumption, surplus, bond yield, inequality, PC1-PC4
  C. Large-scale VAR (13): spending, news, GDP, consumption, surplus, bond yield, real exchange rate,
                           corporate profits, fed funds, consumer confidence, S&P 500, CPI inflation, inequality
Inequality measures: standard deviation, 90-10 gap, Gini coefficient.
Figures: one per model and shock (rows = inequality measures). Table: Tables/Table_Three_Models.csv
"""
import numpy as np, pandas as pd
ssrc=open('sufficiency_search.py').read()
exec(ssrc.split("rows=[]\ndef scan")[0])
rng=np.random.default_rng(20261207)
for k in range(NPC): d[f"PC{k+1}"]=fac[:,k]
MODELS={"A_small":("Small-scale VAR",["GDP","C_ndsv","x10YBOND","FED_FUNDS","SP500"],[]),
        "B_FAVAR":("FAVAR",["GDP","C_ndsv","SUR","x10YBOND"],["PC1","PC2","PC3","PC4"]),
        "C_large":("Large-scale VAR",["GDP","C_ndsv","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S","SP500","CPIAUCSL_CH1"],[])}
NAME={"FEDGOV":"Government spending","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","x10YBOND":"Bond yield","FED_FUNDS":"Fed funds rate"}
def suff_k(cols,skip,p=4):
    y=d[cols].to_numpy(float); T=len(y)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; ps=[]
    for s in (0,1):
        for pc in range(skip,NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
    return np.array(ps)
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV","F_p"]+rest+[mv]+pcs; ps=suff_k(cols,len(pcs))
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
        r={"model":title,"n":len(cols),"inequality":mn,"sufficiency_tests":len(ps),"sufficiency_rejections_10pct":int((ps<0.10).sum()),"sufficiency_min_p":ps.min()}
        for s,tag in [(0,"surprise"),(1,"news")]:
            for v in [c for c in cols if not c.startswith("PC") and c!="F_p"]:
                lab="ineq" if v==mv else v
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                if lab=="ineq": r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
        rows.append(r)
        rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
        print(f"{title:16s} {mn:18s} suff: {r['sufficiency_rejections_10pct']}/{len(ps)} rejections, min p {ps.min():.2f}")
        print(f"    NEWS     ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} P>0 h0 {r['news_ineq_prob_pos_h0']:.2f} cum {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | G h4 {r['news_FEDGOV_h4']:+.2f} | Y h0 {r['news_GDP_h0']:+.2f} h4 {r['news_GDP_h4']:+.2f} falls {1-r['news_GDP_prob_pos_cum_0_4']:.2f} | C h0 {r['news_C_ndsv_h0']:+.2f} h4 {r['news_C_ndsv_h4']:+.2f}[{r['news_C_ndsv_lo_h4']:+.2f},{r['news_C_ndsv_hi_h4']:+.2f}] falls {1-r['news_C_ndsv_prob_pos_cum_0_4']:.2f} | {rate} h4 {r[f'news_{rate}_h4']:+.2f} rises {r[f'news_{rate}_prob_pos_cum_0_4']:.2f}")
        print(f"    SURPRISE ineq h0 {r['surprise_ineq_h0']:+.2f}[{r['surprise_ineq_lo_h0']:+.2f},{r['surprise_ineq_hi_h0']:+.2f}] h1 {r['surprise_ineq_h1']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] h8 {r['surprise_ineq_h8']:+.2f} falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']} | G h0 {r['surprise_FEDGOV_h0']:+.2f} | Y h0 {r['surprise_GDP_h0']:+.2f} h4 {r['surprise_GDP_h4']:+.2f} rises {r['surprise_GDP_prob_pos_cum_0_4']:.2f} | C h4 {r['surprise_C_ndsv_h4']:+.2f} rises {r['surprise_C_ndsv_prob_pos_cum_0_4']:.2f} | {rate} h4 {r[f'surprise_{rate}_h4']:+.2f}",flush=True)
    for s,sname in [(1,"news"),(0,"surprise")]:
        fig,ax=plt.subplots(3,5,figsize=(17,9.2))
        for r_,mn in enumerate(MEAS3):
            cols,irf,mv=store[mn]; rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            for c,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,c],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"{title}: {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Three_models_{key}_{sname}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_Three_Models.csv',index=False)
