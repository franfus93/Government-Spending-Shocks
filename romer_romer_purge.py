"""
romer_romer_purge.py
A Romer and Romer (2004)-style cleaning of the fiscal news variable. They regress the policy change on the LEVELS and the
REVISIONS of the forecasts of output growth, inflation and unemployment, and take the residual as the exogenous component.
Here: F(1,4) is regressed on SPF forecasts made in the same quarter:
  levels    : GDP growth nowcast, GDP growth over the next four quarters, CPI inflation, unemployment (four quarters ahead)
  revisions : the revisions of the same forecasts since the previous survey
Versions: (a) levels only, (b) levels and revisions (the Romer-Romer specification), (c) revisions only, (d) GDP growth only
(level and revision), plus the unpurged and internal-correction references.
BVAR of the slides (spending, news, GDP, consumption ND + S, surplus, bond yield, fed funds rate, consumer confidence,
inequality s.d.), Minnesota prior (0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws.
Output: Tables/Table_Romer_Romer_Purge.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
rsrc=open('revision_cleaning.py').read(); exec(rsrc.split("SETS={")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
LEV=["Y_now","FY","FPI4","FUN"]; REV=["nY_now","nY","nPI","nUN"]; assert d[LEV+REV].notna().all().all(), d[LEV+REV].isna().sum()
mv="C_SD_LNCONS_SA"; sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]; p=4; T=len(d)
def purge_on(cols):
    X=np.column_stack([np.ones(T),d[cols]]); b=np.linalg.lstsq(X,d.F,rcond=None)[0]; r=d.F-X@b; return r.to_numpy(),1-r.var()/d.F.var(),dict(zip(cols,np.round(b[1:],2)))
V={"0 unpurged":(d.F.to_numpy(),0.0,{}),"a levels only":purge_on(LEV),"b levels and revisions (Romer-Romer)":purge_on(LEV+REV),"c revisions only":purge_on(REV),
   "d GDP growth only, level and revision":purge_on(["FY","nY"]),"e GDP growth level only (earlier static purge)":purge_on(["FY"])}
rng=np.random.default_rng(626262); rows=[]
def run(nm,ser,r2,coef,before=()):
    d["NV"]=ser; cols=["FEDGOV"]+list(before)+["NV","GDP","C_ndsv"]+sub+[mv]; sh=cols.index("NV"); y=d[cols].to_numpy(float)
    Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])),u.T).T; rej10=rej5=0; minp=1
    for si in (0,sh):
        e=eta[:,si]; tss=((e-e.mean())**2).sum()
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); pv=1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1); rej10+=pv<0.1; rej5+=pv<0.05; minp=min(minp,pv)
    c2=cols+([] if "FYm" in cols else ["FYm"]); y2=d[c2].to_numpy(float); X2=np.hstack([np.ones((T-p,1))]+[y2[p-l:T-l] for l in range(1,p+1)]); u2=y2[p:]-X2@np.linalg.lstsq(X2,y2[p:],rcond=None)[0]; e2=np.linalg.solve(np.linalg.cholesky(u2.T@u2/len(u2)),u2.T).T
    uy=u2[:,c2.index("FYm")]; uy=uy-u2[:,0]*(u2[:,0]@uy)/(u2[:,0]@u2[:,0]); corr=np.corrcoef(e2[:,c2.index("NV")],uy)[0,1]
    irf,_=minnesota_irf(y,4,0.2,5000); r={"version":nm,"R2":r2,"coefficients":str(coef),"corr_with_F":np.corrcoef(ser,d.F)[0,1],"shock_corr_growth_surprise":corr,"suff_rej10":int(rej10),"suff_rej5":int(rej5),"suff_minp":minp}
    for v,l in [("C_ndsv","c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
        z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[5,16,50,84,95],axis=0)
        for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
        r[f"{l}_hi90_h4"]=q[4,4]; r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Romer_Romer_Purge.csv',index=False)
    print(f"{nm[:40]:40s} R2 {r2:.2f} corr(shock, growth surprise) {corr:+.2f} suff {int(rej10)}/{int(rej5)} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] P<0 {r['c_prob_neg_h0']:.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] 90%hi {r['c_hi90_h4']:+.2f} h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
for nm,(ser,r2,coef) in V.items():
    if coef: print("   coefficients",nm[:2],coef)
    run(nm,ser,r2,coef)
run("f internal: unpurged, GDP forecast ordered first",d.F.to_numpy(),0.0,{},before=("FYm",))

# ---- stress test: does the result survive when the GDP growth forecast is itself in the VAR?
print("stress test: GDP growth forecast added to the VAR")
for nm in ("b levels and revisions (Romer-Romer)","d GDP growth only, level and revision"):
    ser,r2,coef=V[nm]
    for where in ("last","first"):
        d["NV"]=ser; cols=(["FEDGOV","NV","GDP","C_ndsv"]+sub+[mv,"FYm"]) if where=="last" else (["FEDGOV","FYm","NV","GDP","C_ndsv"]+sub+[mv]); sh=cols.index("NV")
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); r={"version":nm+f" + GDP forecast ordered {where}"}
        for v,l in [("C_ndsv","c"),(mv,"ineq"),("GDP","y"),("FED_FUNDS","rate"),("FYm","fy")]:
            z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
        rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Romer_Romer_Purge.csv',index=False)
        print(f"{nm[:2]} + FY {where:5s} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | FY h0 {r['fy_h0']:+.2f}[{r['fy_lo_h0']:+.2f},{r['fy_hi_h0']:+.2f}] h2 {r['fy_h2']:+.2f} h4 {r['fy_h4']:+.2f}[{r['fy_lo_h4']:+.2f},{r['fy_hi_h4']:+.2f}] | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f} P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
