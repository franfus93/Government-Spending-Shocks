"""
favar_share_variants.py
Variants of the spending-share news measure designed to keep its interpretation (expected spending growth in
excess of expected output growth) while removing the mechanical loading on same-quarter outlook news.
  0. F(1,4), unpurged (reference)
  1. spending share: F_t - FY_t (reference)
  2. share with the GDP growth revisions (current quarter and t+1..t+3) ordered first in the VAR
  3. share with predetermined outlook: F_t - FY_{t-1}
  4. share relative to trend expected growth: F_t - mean of FY over the previous 20 quarters
  5. share with predetermined outlook, GDP growth revisions ordered first
FAVAR, nondurables + services, Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws.
For each: correlation of the reduced-form news shock with same-quarter SPF revisions, and IRFs.
Output: Tables/Table_FAVAR_Share_Variants.csv, Figures/FAVAR_share_variants.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])
x=pd.read_excel("Data/SPF_Median_RGDP_Level.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1))
x["FYh"]=400*np.log(x.RGDP6/x.RGDP2); x["FY_lag"]=x.FYh.shift(1); x["FY_trend"]=x.FYh.shift(1).rolling(20,min_periods=12).mean()
d=d.merge(x[["TIME","FYh","FY_lag","FY_trend"]],on="TIME",how="left"); assert d[["FY_lag","FY_trend"]].notna().all().all()
print("check FY definition: max |FYh-FY| = %.4f"%np.abs(d.FYh-d.FY).max())
d["S"]=d.F-d.FY; d["S_lag"]=d.F-d.FY_lag; d["S_trend"]=d.F-d.FY_trend
REV=["nY_now","nYq13"]
SPEC={"0 F(1,4), unpurged":([], "F"),
      "1 spending share: F minus GDP growth forecast":([], "S"),
      "2 spending share, GDP growth revisions ordered first":(REV,"S"),
      "3 F minus last quarter's GDP growth forecast":([], "S_lag"),
      "4 F minus trend expected GDP growth (previous five years)":([], "S_trend"),
      "5 F minus last quarter's GDP growth forecast, GDP growth revisions ordered first":(REV,"S_lag")}
rng=np.random.default_rng(303030); title,rest,pcs=MODELS["B_FAVAR"]; mv=MEAS3["standard deviation"]; p=4; rows=[]; keep={}
for nm,(first,nv) in SPEC.items():
    cols=first+["FEDGOV",nv]+rest+[mv]+pcs; y=d[cols].to_numpy(float); T=len(y); s=cols.index(nv)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    e=pd.Series(np.linalg.solve(np.linalg.cholesky(u.T@u/len(u)),u.T).T[:,s],index=d.index[p:])
    r={"measure":nm,"corr_with_F":d[nv].corr(d.F),"corr_with_FY":d[nv].corr(d.FY)}
    for k,lab in [("nYq13","gdp_rev"),("nY_now","gdp_nowcast_rev"),("nUNr13","unemp_rev")]: r["shock_corr_"+lab]=e.corr(d[k].iloc[p:]); r["shock_corr_next_"+lab]=e.corr(d[k].shift(-1).iloc[p:])
    irf,_=minnesota_irf(y,4,0.2,5000); keep[nm]=(cols,irf,nv)
    for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate")]:
        z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[16,50,84],axis=0)
        for kk in (0,1,2,4,8,12,16): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
        r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Share_Variants.csv',index=False)
    print(f"{nm[:52]:52s} corrF {r['corr_with_F']:.2f} corrFY {r['corr_with_FY']:+.2f} | shock corr gdp rev {r['shock_corr_gdp_rev']:+.2f} nowcast {r['shock_corr_gdp_nowcast_rev']:+.2f} unemp {r['shock_corr_unemp_rev']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] rises {r['ineq_prob_pos_cum_0_4']:.2f} | C h0 {r['c_h0']:+.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} h4 {r['y_h4']:+.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} | rate {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
fig,ax=plt.subplots(len(SPEC),5,figsize=(17,3.1*len(SPEC)+0.2),squeeze=False)
for r_,nm in enumerate(SPEC):
    cols,irf,nv=keep[nm]; s=cols.index(nv)
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
    panel(ax[r_,4],irf[:,:,cols.index(mv),s],"Inequality (standard deviation)")
    ax[r_,0].text(0,1.05,f"FAVAR, news shock: {nm[2:]}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/FAVAR_share_variants.png',dpi=130); plt.close(fig); print("done")
