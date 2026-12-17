"""
purge_versus_var_lags.py
Is the predetermined purge redundant given the lags of the VAR? The purge subtracts b x (GDP growth forecast made in t-1) from
F_t(1,4). That forecast is dated t-1, so a VAR whose lags contain it would absorb it and the news shock would not change.
BVAR of the slides (spending, news, GDP, consumption ND + S, surplus, bond yield, fed funds rate, consumer confidence,
inequality s.d.), aligned purge (forecast made in t-1 for quarters t+1..t+3). Compared:
  1 unpurged F(1,4)                                   2 purged F(1,4)                       [slides]
  3 unpurged F(1,4), with the GDP growth forecast (same horizons, made in t) added as a variable ordered last, so that its
    lags, including the forecast made in t-1, are controlled for with estimated coefficients and nothing is imposed within the quarter
  4 purged F(1,4), same additional variable
Also: correlation between the news shocks of 1 and 2, and how much of shock 2 is explained by the lagged GDP forecast.
Minnesota prior (0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. Output: Tables/Table_Purge_Versus_VAR_Lags.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
g=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); g["TIME"]=pd.to_datetime(dict(year=g.YEAR,month=3*g.QUARTER,day=1)); g["FYB"]=g.DRGDP4+g.DRGDP5+g.DRGDP6; g["FYlagB"]=g.FYB.shift(1)
d=d.merge(g[["TIME","FYB","FYlagB"]],on="TIME",how="left"); T=len(d); p=4; X=np.column_stack([np.ones(T),d.FYlagB]); b=np.linalg.lstsq(X,d.F,rcond=None)[0][1]; d["F_pre"]=d.F-b*d.FYlagB
mv="C_SD_LNCONS_SA"; sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]
def shocks(cols):
    y=d[cols].to_numpy(float); Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; return np.linalg.solve(np.linalg.cholesky(u.T@u/len(u)),u.T).T
e3=shocks(["FEDGOV","F","GDP","C_ndsv"]+sub+[mv,"FYB"])[:,1]; e4=shocks(["FEDGOV","F_pre","GDP","C_ndsv"]+sub+[mv,"FYB"])[:,1]; print("with the GDP forecast in the VAR: corr(news shock unpurged, news shock purged) %.3f"%np.corrcoef(e3,e4)[0,1])
e1=shocks(["FEDGOV","F","GDP","C_ndsv"]+sub+[mv])[:,1]; e2=shocks(["FEDGOV","F_pre","GDP","C_ndsv"]+sub+[mv])[:,1]
fy=d.FYlagB.to_numpy()[p:]; Z=np.column_stack([np.ones(T-p),fy]); r2=1-((e2-Z@np.linalg.lstsq(Z,e2,rcond=None)[0])**2).sum()/((e2-e2.mean())**2).sum()
Z1=np.column_stack([np.ones(T-p),e1]); r2b=1-((e2-Z1@np.linalg.lstsq(Z1,e2,rcond=None)[0])**2).sum()/((e2-e2.mean())**2).sum()
print("purge slope %.2f | corr(news shock unpurged, news shock purged) %.2f | share of the purged shock explained by the unpurged shock %.2f | by the lagged GDP forecast alone %.2f (corr %+.2f)"%(b,np.corrcoef(e1,e2)[0,1],r2b,r2,np.corrcoef(e2,fy)[0,1]))
# how well do the VAR's own lags span the lagged GDP forecast?
y=d[["FEDGOV","F","GDP","C_ndsv"]+sub+[mv]].to_numpy(float); Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); res=fy-Xr@np.linalg.lstsq(Xr,fy,rcond=None)[0]
print("R2 of the lagged GDP forecast on the VAR's lags: %.2f (unexplained s.d. %.2f, against s.d. %.2f)"%(1-res.var()/fy.var(),res.std(),fy.std()))
rng=np.random.default_rng(606060); rows=[]
for lab,cols in [("1 unpurged",["FEDGOV","F","GDP","C_ndsv"]+sub+[mv]),("2 purged (slides)",["FEDGOV","F_pre","GDP","C_ndsv"]+sub+[mv]),
                 ("3 unpurged + GDP forecast in the VAR, ordered last",["FEDGOV","F","GDP","C_ndsv"]+sub+[mv,"FYB"]),("4 purged + GDP forecast in the VAR, ordered last",["FEDGOV","F_pre","GDP","C_ndsv"]+sub+[mv,"FYB"])]:
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); r={"specification":lab}
    for v,l in [("C_ndsv","c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
        z=irf[:,:,cols.index(v),1]; q=np.percentile(z,[16,50,84],axis=0)
        for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
        r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Purge_Versus_VAR_Lags.csv',index=False)
    print(f"{lab[:44]:44s} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
