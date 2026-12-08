"""
static_purge_variants.py
More defensible versions of the static purge of F(1,4) on the SPF GDP growth forecast FY, compared in the BVAR V1 variable
set (spending, news, GDP, consumption ND + S, surplus, bond yield, fed funds rate, consumer confidence, inequality s.d.).
  1 contemporaneous, full-sample OLS slope            F_t - b FY_t
  2 spending share                                    F_t - FY_t
  3 predetermined outlook, OLS slope                  F_t - b FY_{t-1}
  4 predetermined outlook, unit slope                 F_t - FY_{t-1}
  5 contemporaneous, real-time slope                  F_t - b_t FY_t, b_t from an expanding window ending at t-1 (first 40 quarters fixed)
  6 slope from quarterly changes                      F_t - b FY_t, b from the regression of dF on dFY
  7 low-frequency outlook                             F_t - b MA20(FY)_t, OLS slope on the 20-quarter backward moving average
  8 internal correction (reference)                   FY ordered before F(1,4) inside the VAR
For each: slope, correlation of the news shock with the same-quarter growth-forecast surprise (from a VAR that includes FY),
informational sufficiency, and responses to news. Minnesota prior (tightness 0.2), 4 lags, 1981Q4-2019Q4, 3,000 draws.
Output: Tables/Table_Static_Purge_Variants.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
mv="C_SD_LNCONS_SA"; p=4; T=len(d); sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]
g=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); g["TIME"]=pd.to_datetime(dict(year=g.YEAR,month=3*g.QUARTER,day=1)); g["FYh"]=g.DRGDP3+g.DRGDP4+g.DRGDP5+g.DRGDP6; g["FY_ma"]=g.FYh.rolling(20,min_periods=12).mean()
d=d.merge(g[["TIME","FY_ma"]],on="TIME",how="left"); assert d[["FYm_lag","FY_ma"]].notna().all().all()
def slope(yv,xv): X=np.column_stack([np.ones(len(xv)),xv]); return np.linalg.lstsq(X,yv,rcond=None)[0][1]
F,FY,FYl=d.F.to_numpy(),d.FYm.to_numpy(),d.FYm_lag.to_numpy(); b1=slope(F,FY); b3=slope(F,FYl); b6=slope(np.diff(F),np.diff(FY)); b7=slope(F,d.FY_ma.to_numpy())
bt=np.array([slope(F[:max(t,40)],FY[:max(t,40)]) for t in range(T)])
V={"1 contemporaneous, OLS slope":(F-b1*FY,b1),"2 spending share (slope 1)":(F-FY,1.0),"3 predetermined outlook, OLS slope":(F-b3*FYl,b3),"4 predetermined outlook, slope 1":(F-FYl,1.0),
   "5 contemporaneous, real-time slope":(F-bt*FY,bt.mean()),"6 slope from quarterly changes":(F-b6*FY,b6),"7 low-frequency outlook (5-year average)":(F-b7*d.FY_ma.to_numpy(),b7),"8 internal correction (FY ordered first)":(F,np.nan)}
print("real-time slope: min %.2f max %.2f last %.2f"%(bt.min(),bt.max(),bt[-1]))
def resid(cols):
    y=d[cols].to_numpy(float); X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]; L=np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])); return u,np.linalg.solve(L,u.T).T
rng=np.random.default_rng(575757); rows=[]
for nm,(ser,b) in V.items():
    d["NV"]=ser; internal=nm.startswith("8"); cols=["FEDGOV"]+(["FYm"] if internal else [])+["NV","GDP","C_ndsv"]+sub+[mv]; sh=cols.index("NV")
    u,eta=resid(cols); rej=0; minp=1.0
    for si in range(sh+1):
        e=eta[:,si]; tss=((e-e.mean())**2).sum()
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); pv=1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1); rej+=pv<0.1; minp=min(minp,pv)
    # correlation of the news shock with the same-quarter growth-forecast surprise: add FY last to the VAR and take its reduced-form innovation
    c2=cols+([] if internal else ["FYm"]); u2,eta2=resid(c2); uy=u2[:,c2.index("FYm")]; uy=uy-u2[:,0]*(u2[:,0]@uy)/(u2[:,0]@u2[:,0]); corr=np.corrcoef(eta2[:,c2.index("NV")],uy)[0,1]
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,3000); r={"version":nm,"slope":b,"corr_with_F":np.corrcoef(ser,F)[0,1],"shock_corr_with_growth_surprise":corr,"sufficiency_rejections":int(rej),"min_p":minp}
    for v,l in [("C_ndsv","c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
        z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[16,50,84],axis=0)
        for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
        r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Static_Purge_Variants.csv',index=False)
    print(f"{nm[:42]:42s} b {b:5.2f} corr(shock, growth surprise) {corr:+.2f} rej {int(rej)} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] P<0 {r['c_prob_neg_h0']:.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
