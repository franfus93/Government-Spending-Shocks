"""
predetermined_purge_horizons.py
Predetermined purge of F_t(1,4) with the GDP growth forecast made in quarter t-1, for two horizon choices:
  A (current slides): forecast made in t-1 for quarters t .. t+3      (DRGDP3..DRGDP6 at t-1)
  B (aligned)       : forecast made in t-1 for quarters t+1 .. t+3    (DRGDP4..DRGDP6 at t-1), the calendar quarters that
                      F_t(1,4) also covers; the SPF horizon ends at four quarters ahead, so t+4 is not available in t-1.
BVAR of the slides: spending, purged F(1,4), GDP, consumption (ND + S), surplus, bond yield, fed funds rate, consumer
confidence, inequality (s.d.). Minnesota prior (0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. Sufficiency at 10% and 5%.
Output: Tables/Table_Predetermined_Purge_Horizons.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
g=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); g["TIME"]=pd.to_datetime(dict(year=g.YEAR,month=3*g.QUARTER,day=1))
g["FYlagA"]=(g.DRGDP3+g.DRGDP4+g.DRGDP5+g.DRGDP6).shift(1); g["FYlagB"]=(g.DRGDP4+g.DRGDP5+g.DRGDP6).shift(1)
d=d.merge(g[["TIME","FYlagA","FYlagB"]],on="TIME",how="left"); assert d[["FYlagA","FYlagB"]].notna().all().all()
print("corr of the two lagged GDP forecasts %.3f | with the current forecast: A %.2f, B %.2f"%(d.FYlagA.corr(d.FYlagB),d.FYlagA.corr(d.FYm),d.FYlagB.corr(d.FYm)))
mv="C_SD_LNCONS_SA"; sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]; p=4; T=len(d); rng=np.random.default_rng(595959); rows=[]
for lab,v in [("A: made in t-1 for t..t+3 (slides)","FYlagA"),("B: made in t-1 for t+1..t+3 (aligned)","FYlagB")]:
    X=np.column_stack([np.ones(T),d[v]]); b=np.linalg.lstsq(X,d.F,rcond=None)[0]; d["NV"]=d.F-b[1]*d[v]; r2=1-(d.F-X@b).var()/d.F.var()
    for mn,mvv in MEAS3.items():
        cols=["FEDGOV","NV","GDP","C_ndsv"]+sub+[mvv]; y=d[cols].to_numpy(float)
        Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])),u.T).T; suff={}
        for si,nm in [(0,"surprise"),(1,"news")]:
            e=eta[:,si]; tss=((e-e.mean())**2).sum(); ps=[]
            for pc in range(NPC):
                for j in range(1,5):
                    Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
            ps=np.array(ps); suff[nm]=((ps<0.10).sum(),(ps<0.05).sum(),ps.min())
        c2=cols+["FYm"]; y2=d[c2].to_numpy(float); X2=np.hstack([np.ones((T-p,1))]+[y2[p-l:T-l] for l in range(1,p+1)]); u2=y2[p:]-X2@np.linalg.lstsq(X2,y2[p:],rcond=None)[0]; e2=np.linalg.solve(np.linalg.cholesky(u2.T@u2/len(u2)),u2.T).T
        uy=u2[:,-1]-u2[:,0]*(u2[:,0]@u2[:,-1])/(u2[:,0]@u2[:,0]); corr=np.corrcoef(e2[:,1],uy)[0,1]
        irf,_=minnesota_irf(y,4,0.2,5000); r={"version":lab,"inequality":mn,"slope":b[1],"R2":r2,"shock_corr_growth_surprise":corr}
        for nm in suff: r[f"suff_{nm}_rej10"],r[f"suff_{nm}_rej5"],r[f"suff_{nm}_minp"]=suff[nm]
        for vv,l in [("C_ndsv","c"),(mvv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
            z=irf[:,:,cols.index(vv),1]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
        zs=irf[:,:,cols.index(mvv),0]; qs=np.percentile(zs,[16,50,84],axis=0); r["surprise_ineq_h4"],r["surprise_ineq_hi_h4"]=qs[1,4],qs[2,4]
        rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Predetermined_Purge_Horizons.csv',index=False)
        print(f"{lab[:2]} {mn[:5]:5s} b {b[1]:.2f} R2 {r2:.2f} corr(shock, growth surprise) {corr:+.2f} | suff s {suff['surprise'][0]}/{suff['surprise'][1]} (min p {suff['surprise'][2]:.2f}) n {suff['news'][0]}/{suff['news'][1]} (min p {suff['news'][2]:.2f}) | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f} | surprise ineq h4 {r['surprise_ineq_h4']:+.2f}",flush=True)
