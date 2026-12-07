"""
favar_lagged_forecast_test.py
Does the consumption fall under "F minus last quarter's GDP growth forecast" survive when the GDP growth
forecast is itself a variable in the VAR, ordered AFTER the news variable (so only its lags are controlled for,
with freely estimated coefficients)?  Also: does lagged FY predict the unpurged F(1,4) news shock?
FAVAR, Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws, inequality = standard deviation.
Output: Tables/Table_FAVAR_Lagged_Forecast_Test.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
from scipy.stats import f as fd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])
d["FY_lag"]=d.FY.shift(1); d.loc[d.index[0],"FY_lag"]=d.FY.iloc[0]; d["S_lag"]=d.F-d.FY_lag
rng=np.random.default_rng(313131); title,rest,pcs=MODELS["B_FAVAR"]; mv=MEAS3["standard deviation"]; p=4; rows=[]
# predictability of the unpurged news shock by lagged FY
cols=["FEDGOV","F"]+rest+[mv]+pcs; y=d[cols].to_numpy(float); T=len(y)
X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
e=np.linalg.solve(np.linalg.cholesky(u.T@u/len(u)),u.T).T[:,1]; fy=d.FY.to_numpy()
for j in (1,2,4):
    Z=np.column_stack([np.ones(T-p)]+[fy[p-l:T-l] for l in range(1,j+1)]); b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
    print(f"unpurged F news shock on {j} lag(s) of the GDP growth forecast: R2 {1-rss/tss:.3f}, p-value {1-fd.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1):.3f}, first coefficient {b[1]:+.3f}")
SPEC={"F(1,4), unpurged":["FEDGOV","F"],
      "F(1,4), GDP growth forecast ordered after news":["FEDGOV","F","FY"],
      "F(1,4), GDP growth forecast ordered first":["FY","FEDGOV","F"],
      "F minus last quarter's forecast":["FEDGOV","S_lag"],
      "F minus last quarter's forecast, GDP growth forecast ordered after news":["FEDGOV","S_lag","FY"]}
for nm,head in SPEC.items():
    nv="S_lag" if "S_lag" in head else "F"; cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); s=cols.index(nv); r={"specification":nm}
    for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate")]:
        z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[16,50,84],axis=0)
        for kk in (0,1,2,4,8,12,16): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
        r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Lagged_Forecast_Test.csv',index=False)
    print(f"{nm[:60]:60s} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] rises {r['ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} h4 {r['y_h4']:+.2f}",flush=True)
