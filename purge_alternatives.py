"""
purge_alternatives.py
Alternatives to the static purge of F(1,4), in the three models (small VAR, FAVAR, large VAR).
  static        : residual of F on the 4-quarter SPF GDP forecast (slope estimated in levels)
  share         : F minus the GDP forecast (slope fixed at 1): expected change in the spending share
  share + nowcast: F minus the GDP forecast, with the GDP nowcast also subtracted from... (not used)
  dynamic       : F minus the dynamic slope times the GDP forecast
  in-VAR        : GDP forecast ordered before unpurged F (three-shock ordering 1)
  share, in-VAR : share measure with the GDP forecast also in the VAR, ordered after it
4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Output: Tables/Table_Purge_Alternatives.csv
"""
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
bsrc=open('baseline_purged.py').read(); exec(bsrc[bsrc.index("def dyn_purge"):bsrc.index("prow=[]")])
rng=np.random.default_rng(515151)
_,s4=dyn_purge(4); d["F_dyn"]=d.F-s4*d.FY; d["F_share"]=d.F-d.FY
X_=np.column_stack([np.ones(len(d)),d.FY]); slope=np.linalg.lstsq(X_,d.F.to_numpy(),rcond=None)[0][1]
print("slopes on the GDP forecast: static %.2f | share 1.00 | dynamic %.2f"%(slope,s4))
VAR={"static":(["FEDGOV","F_p"],1),"share":(["FEDGOV","F_share"],1),"dynamic":(["FEDGOV","F_dyn"],1),
     "in-VAR":(["FEDGOV","FY","F"],2),"share, forecast after":(["FEDGOV","F_share","FY"],1)}
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    for vn,(head,sn) in VAR.items():
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,4000)
            rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            r={"model":title,"news_measure":vn,"inequality":mn}
            for s,tag in [(0,"surprise"),(sn,"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]+([("FY","fy")] if "FY" in cols else []):
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
            rows.append(r)
            if mn=="standard deviation":
                print(f"{title:16s} {vn:22s} NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f}"
                      +(f" | FY h0 {r['news_fy_h0']:+.2f}" if "FY" in cols else "")+f" || SURPRISE ineq falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Purge_Alternatives.csv',index=False)
