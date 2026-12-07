"""
spf_mean_vs_median.py
The news variables in data.xlsx are built from the SPF MEAN growth forecasts of real federal spending:
  F(1,4) = sum of the mean growth forecasts for quarters t+1..t+4
  n      = F_t(1,3) - F_{t-1}(2,4)   (revision for quarters t+1..t+3)
This script rebuilds both from the mean file (exact match) and from the MEDIAN file, and compares the
responses, including a split of the revision by horizon. FAVAR and large VAR, nondurables + services,
4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Output: Tables/Table_SPF_Mean_vs_Median.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(212121)
for lab,fn in [("mean","Data/SPF_Mean_RFEDGOV_Growth.xlsx"),("med","Data/SPF_Median_RFEDGOV_Growth.xlsx")]:
    x=pd.read_excel(fn); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); g=lambda k: x[f"DRFEDGOV{k}"]
    o=pd.DataFrame({"TIME":x.TIME}); o[f"F_{lab}"]=g(3)+g(4)+g(5)+g(6); o[f"n_{lab}"]=(g(3)+g(4)+g(5))-(g(4)+g(5)+g(6)).shift(1)
    o[f"now_{lab}"]=g(2)-g(3).shift(1); o[f"near_{lab}"]=(g(3)-g(4).shift(1))+(g(4)-g(5).shift(1)); o[f"far_{lab}"]=g(5)-g(6).shift(1)
    d=d.merge(o,on="TIME",how="left")
print("max abs difference, data.xlsx vs mean file: F %.4f, n %.4f"%(np.abs(d.F-d.F_mean).max(),np.abs(d.N-d.n_mean).max()))
print("mean vs median: corr F %.2f, corr n %.2f, corr far %.2f, corr near %.2f"%(d.F_mean.corr(d.F_med),d.n_mean.corr(d.n_med),d.far_mean.corr(d.far_med),d.near_mean.corr(d.near_med)))
dev=(d.n_mean-d.n_med); big=d.loc[dev.abs().nlargest(6).index,["TIME","n_mean","n_med"]]; print("largest mean-median gaps in n:"); print(big.round(2).to_string(index=False))
SPEC={}
for lab in ("mean","med"):
    SPEC[f"F, {lab}"]=(["FEDGOV",f"F_{lab}"],f"F_{lab}")
    SPEC[f"n (t+1..t+3), {lab}"]=(["FEDGOV",f"n_{lab}"],f"n_{lab}")
    SPEC[f"far (t+3) after nowcast and near, {lab}"]=(["FEDGOV",f"now_{lab}",f"near_{lab}",f"far_{lab}"],f"far_{lab}")
    SPEC[f"near (t+1,t+2) after nowcast, {lab}"]=(["FEDGOV",f"now_{lab}",f"near_{lab}"],f"near_{lab}")
    SPEC[f"nowcast revision, {lab}"]=(["FEDGOV",f"now_{lab}"],f"now_{lab}")
rows=[]
for key in ("B_FAVAR","C_large"):
    title,rest,pcs=MODELS[key]
    for sp,(head,NV) in SPEC.items():
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,3000)
            rate_="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"; r={"model":title,"news":sp,"inequality":mn}
            for s,tag in [(0,"surprise"),(cols.index(NV),"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate_,"rate")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
            rows.append(r)
            print(f"{title[:5]:5s} {sp:40s} {mn[:4]:4s} | ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} P>0 {r['news_ineq_prob_pos_h0']:.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['news_c_h4']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} rises {r['news_g_prob_pos_cum_0_8']:.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f}",flush=True)
    pd.DataFrame(rows).to_csv('Tables/Table_SPF_Mean_vs_Median.csv',index=False)
