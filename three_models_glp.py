"""
three_models_glp.py
The in-VAR cleaning of F(1,4) under the Giannone-Lenza-Primiceri prior (glp_prior.py), in the three models
with three inequality measures. Two versions: GDP forecast only, and four SPF forecasts, ordered before F(1,4).
Nondurables + services, 4 lags, 1981Q4-2019Q4. Output: Tables/Table_Three_Models_GLP.csv and figures.
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
fsrc=open('full_forecast_cleaning.py').read()
exec(fsrc.split("NAME.update(")[0])
exec(open('glp_prior.py').read())
rng=np.random.default_rng(161616)
rows=[]
import sys
VARIANTS=["stationary flagged","all random walk","stationary demeaned"]
OUT="Tables/Table_Three_Models_GLP.csv"
import os
if os.environ.get("GLP_VARIANT"): VARIANTS=[os.environ["GLP_VARIANT"]]; OUT="/tmp/claude-0/s/659026057820/scratchpad/glp_partial.csv"
for variant,vname,pre in [(v,a_,b_) for v in VARIANTS for a_,b_ in [("GDP forecast",["FY"]),("four forecasts",LV)]]:
    for key,(title,rest,pcs) in MODELS.items():
        store={}
        for mn,mv in MEAS3.items():
            cols=["FEDGOV"]+pre+["F"]+rest+[mv]+pcs; si=len(pre)+1
            irf,hp,lp=glp_irf(d[cols].to_numpy(float),4,2500,rng,variant=variant)
            r={"prior_variant":variant,"log_posterior_at_mode":lp,"cleaning":vname,"model":title,"inequality":mn,"n":len(cols),"lambda":hp["lam"],"mu":hp["mu"],"delta":hp["delta"],"share_draws_explosive":hp["discarded"]}
            if irf is None: r["note"]="no stable draws"; rows.append(r); print(vname,title,mn,"no stable draws",hp); continue
            rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"; store[mn]=(cols,irf,mv,rate)
            for s,tag in [(0,"surprise"),(si,"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
            rows.append(r)
            print(f"{variant[:14]:14s} | {vname:14s} {title[:5]:5s} {mn:18s} lam {hp['lam']:.2f} mu {hp['mu']:.2f} delta {hp['delta']:.2f} explosive {hp['discarded']:.2f} | NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} P>0 {r['news_ineq_prob_pos_h0']:.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} | Y h0 {r['surprise_y_h0']:+.2f}",flush=True)
        if len(store)==3:
            tagv=("GDP" if len(pre)==1 else "four")+"_"+variant.replace(" ","_")
            for s,sname in [(len(pre)+1,"news"),(0,"surprise")]:
                fig,ax=plt.subplots(3,5,figsize=(17,9.2))
                for r_,mn in enumerate(MEAS3):
                    cols,irf,mv,rate=store[mn]
                    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
                    panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
                    ax[r_,0].text(0,1.05,f"{title}: {sname} shock, GLP prior ({variant}), F(1,4) after {vname}, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
                fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/GLP_{tagv}_{key}_{sname}.png',dpi=130); plt.close(fig)
        pd.DataFrame(rows).to_csv(OUT,index=False)
