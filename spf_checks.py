"""
spf_checks.py
Checks built from the SPF median forecast files (Data/SPF_Median_*_Level.xlsx). All leave consumption,
output and inequality unrestricted. FAVAR and large-scale VAR, nondurables + services, 4 lags,
Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Surprise and news shocks are recursive.

 1. Reference: n(1,4) from data.xlsx, and the revision rebuilt from the federal spending file (quarters t+1..t+3).
 2. Conditioning sets ordered first, revisions over t+1..t+3 built the same way for every series:
      minimal: CPI inflation, T-bill rate, unemployment, state and local spending
      fuller : minimal + nonresidential and residential investment
      + GDP  : fuller + real GDP
 3. Horizon split of spending news: revision for quarter t+3 ("far"), ordered after the revisions for the
    current quarter and for quarters t+1, t+2.
 4. Forecast-error surprise: actual federal spending growth minus the SPF nowcast, ordered first.
 5. Placebo: state and local spending news in place of, and alongside, federal spending news.
Output: Tables/Table_SPF_Checks.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(202020)
def spf(n):
    x=pd.read_excel(f"Data/SPF_Median_{n}_Level.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); return x.set_index("TIME")
def qty(n,pre):       # revision in growth over t+1..t+3, and by quarter
    x=spf(n); c=lambda k: x[f"{n}{k}"]; g=lambda a,b: 400*np.log(c(a)/c(b)); o=pd.DataFrame(index=x.index)
    o[pre+"13"]=g(5,2)-g(6,3).shift(1)
    for h in range(0,4): o[f"{pre}_h{h}"]=g(h+2,h+1)-g(h+3,h+2).shift(1)
    o[pre+"_now"]=g(2,1); return o
def rate(n,pre,first=3):
    x=spf(n); o=pd.DataFrame(index=x.index)
    o[pre+"13"]=x[[f"{n}{k}" for k in (3,4,5)]].mean(axis=1)-x[[f"{n}{k}" for k in (4,5,6)]].mean(axis=1).shift(1); return o
G=qty("RFEDGOV","nG"); SL=qty("RSLGOV","nSL"); NR=qty("RNRESIN","nNR"); RR=qty("RRESINV","nRR"); Yq=qty("RGDP","nYq")
PI=rate("CPI","nPIr"); TB=rate("TBILL","nTBr"); UN=rate("UNEMP","nUNr")
A=pd.concat([G,SL[["nSL13"]],NR[["nNR13"]],RR[["nRR13"]],Yq[["nYq13"]],PI,TB,UN],axis=1).reset_index()
d=d.merge(A,on="TIME",how="left")
d["nG_near"]=d.nG_h1+d.nG_h2; d["nG_far"]=d.nG_h3
d["FE"]=4*d.FEDGOV.diff()-d.nG_now                      # actual growth (annualised) minus SPF nowcast
d["FE"]=d.FE.fillna(d.FE.mean())
need=["nG13","nG_h0","nG_near","nG_far","nSL13","nNR13","nRR13","nYq13","nPIr13","nTBr13","nUNr13","FE"]
assert d[need].notna().all().all(), d[need].isna().sum()
print("correlations with n(1,4) from data.xlsx:",{k:round(float(d.N.corr(d[k])),2) for k in ["nG13","nG_h0","nG_near","nG_far","nSL13"]})
print("corr(FE, nG13) %.2f | corr(nG13, nSL13) %.2f | corr(nG_far, nG_near) %.2f"%(d.FE.corr(d.nG13),d.nG13.corr(d.nSL13),d.nG_far.corr(d.nG_near)))
MIN=["nPIr13","nTBr13","nUNr13","nSL13"]; FULL=MIN+["nNR13","nRR13"]; WGDP=FULL+["nYq13"]
def r2(yv,Xc): X=np.column_stack([np.ones(len(d)),d[Xc]]); e=d[yv]-X@np.linalg.lstsq(X,d[yv],rcond=None)[0]; return 1-e.var()/d[yv].var()
for nm,S in [("minimal",MIN),("fuller",FULL),("with GDP",WGDP)]: print(f"R2 of n(1,4) on the {nm} set: {r2('N',S):.2f} | of the rebuilt revision: {r2('nG13',S):.2f}")
# name: (variables ordered before the rest, news variable, surprise variable)
SPEC={
 "1a reference, n(1,4)":                       (["FEDGOV","N"],"N","FEDGOV"),
 "1b reference, rebuilt revision":             (["FEDGOV","nG13"],"nG13","FEDGOV"),
 "2a minimal set first, n(1,4)":               (MIN+["FEDGOV","N"],"N","FEDGOV"),
 "2b fuller set first, n(1,4)":                (FULL+["FEDGOV","N"],"N","FEDGOV"),
 "2c fuller + GDP first, n(1,4)":              (WGDP+["FEDGOV","N"],"N","FEDGOV"),
 "2d minimal set first, rebuilt revision":     (MIN+["FEDGOV","nG13"],"nG13","FEDGOV"),
 "2e fuller set first, rebuilt revision":      (FULL+["FEDGOV","nG13"],"nG13","FEDGOV"),
 "3a far news (t+3) after nearer revisions":   (["FEDGOV","nG_h0","nG_near","nG_far"],"nG_far","FEDGOV"),
 "3b far news, minimal set first":             (MIN+["FEDGOV","nG_h0","nG_near","nG_far"],"nG_far","FEDGOV"),
 "3c near news (t+1, t+2) after nowcast":      (["FEDGOV","nG_h0","nG_near"],"nG_near","FEDGOV"),
 "4a forecast-error surprise, n(1,4)":         (["FE","FEDGOV","N"],"N","FE"),
 "4b forecast-error surprise, minimal first":  (MIN+["FE","FEDGOV","N"],"N","FE"),
 "5a placebo: state-local news only":          (["FEDGOV","nSL13"],"nSL13","FEDGOV"),
 "5b federal news after state-local news":     (["FEDGOV","nSL13","N"],"N","FEDGOV"),
 "5c state-local news after federal news":     (["FEDGOV","N","nSL13"],"nSL13","FEDGOV"),
}
rows=[]
for key in ("B_FAVAR","C_large"):
    title,rest,pcs=MODELS[key]
    for sp,(head,NV,SV) in SPEC.items():
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,3000)
            rate_="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            r={"model":title,"check":sp,"inequality":mn,"n":len(cols)}
            for s,tag in [(cols.index(SV),"surprise"),(cols.index(NV),"news")]:
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate_,"rate")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
            rows.append(r)
            if mn in ("standard deviation","Gini"):
                print(f"{title[:5]:5s} {sp:42s} {mn[:4]:4s} | NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h2 {r['news_ineq_h2']:+.2f} P>0 {r['news_ineq_prob_pos_h0']:.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} rises {r['news_g_prob_pos_cum_0_8']:.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} | G h0 {r['surprise_g_h0']:+.2f} h4 {r['surprise_g_h4']:+.2f} | Y h0 {r['surprise_y_h0']:+.2f} | C h4 {r['surprise_c_h4']:+.2f}",flush=True)
    pd.DataFrame(rows).to_csv('Tables/Table_SPF_Checks.csv',index=False)
