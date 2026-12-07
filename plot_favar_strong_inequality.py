# Two informationally sufficient FAVARs (from favar_sufficient_search.py) with the strongest inequality response
# to spending news. GDP forecast ordered before unpurged F(1,4). News and surprise shocks, three inequality
# measures, with the sufficiency test repeated for each measure. Minnesota prior (lambda = 0.2), 4 lags, 5,000 draws.
# Output: Figures/FAVAR_strong_inequality_{A,B}_{news,surprise}.png, Tables/Table_FAVAR_Strong_Inequality.csv
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
NAME.update({"FED_FUNDS":"Fed funds rate"}); rng=np.random.default_rng(343434); rows=[]
SP={"A":("surplus, fed funds rate, consumer confidence; 3 factors",["SUR","FED_FUNDS","CSCICP03USM665S"],3),
    "B":("fed funds rate, consumer confidence, S&P 500, unemployment; 2 factors",["FED_FUNDS","CSCICP03USM665S","SP500","UNRATE"],2)}
for key,(lab,sub,k) in SP.items():
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV","FY","F","GDP","C_ndsv"]+sub+[mv]+[f"PC{j+1}" for j in range(k)]; t=suff3(cols,k)
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
        for sname,sv in (("news","F"),("surprise","FEDGOV")):
            r={"specification":lab,"inequality":mn,"shock":sname,"n":len(cols),"sufficiency_tests":len(t["news"])}
            for x in t: r[f"sufficiency_rejections_{x}"]=int((t[x]<0.10).sum()); r[f"sufficiency_min_p_{x}"]=t[x].min()
            for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
                z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0); q90=np.percentile(z,[5,95],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{l}_lo90_h0"],r[f"{l}_hi90_h0"]=q90[0,0],q90[1,0]
                r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
            rows.append(r)
            print(f"{key} {sname:8s} {mn[:5]:5s} suff s/m/n {r['sufficiency_rejections_surprise']}/{r['sufficiency_rejections_macro']}/{r['sufficiency_rejections_news']} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] 90%[{r['ineq_lo90_h0']:+.2f},{r['ineq_hi90_h0']:+.2f}] h2 {r['ineq_h2']:+.2f}[{r['ineq_lo_h2']:+.2f},{r['ineq_hi_h2']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] h8 {r['ineq_h8']:+.2f} P+ {r['ineq_prob_pos_cum_0_4']:.2f}/{r['ineq_prob_pos_cum_0_8']:.2f} | C h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} | rate h4 {r['rate_h4']:+.2f} P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        fig,ax=plt.subplots(3,5,figsize=(17,9.2))
        for r_,mn in enumerate(MEAS3):
            cols,irf,mv=store[mn]; s=cols.index(sv)
            for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"FAVAR ({lab}): {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_strong_inequality_{key}_{sname}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Strong_Inequality.csv',index=False)
