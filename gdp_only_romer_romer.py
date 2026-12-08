"""
gdp_only_romer_romer.py
Romer-Romer-style cleaning of F(1,4) using GDP growth forecasts only (SPF means, built like F(1,4)):
  G1: level of the forecast for quarters t+1..t+4, and its revision (forecast for t+1..t+3 made in t minus the one made in t-1)
  G2: G1 plus the nowcast for quarter t and its revision
BVAR: spending, cleaned F(1,4), real GDP, consumption (ND + S), surplus, bond yield, fed funds rate, consumer confidence,
inequality. Minnesota prior (0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. Stress test: the GDP growth forecast added to the VAR.
IRF figures for G1. Output: Tables/Table_GDP_Only_Romer_Romer.csv, Figures/GDP_only_RR_{news,surprise}_all.png,
Figures/GDP_only_RR_measures_news.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
g=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); g["TIME"]=pd.to_datetime(dict(year=g.YEAR,month=3*g.QUARTER,day=1))
g["nYm"]=(g.DRGDP3+g.DRGDP4+g.DRGDP5)-(g.DRGDP4+g.DRGDP5+g.DRGDP6).shift(1); g["Ynow"]=g.DRGDP2; g["nYnow"]=g.DRGDP2-g.DRGDP3.shift(1)
d=d.merge(g[["TIME","nYm","Ynow","nYnow"]],on="TIME",how="left"); assert d[["nYm","Ynow","nYnow"]].notna().all().all()
sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]; p=4; T=len(d)
def purge_on(cols):
    X=np.column_stack([np.ones(T),d[cols]]); b=np.linalg.lstsq(X,d.F,rcond=None)[0]; r=d.F-X@b; return r.to_numpy(),1-r.var()/d.F.var(),dict(zip(cols,np.round(b[1:],2)))
V={"G1 level and revision":purge_on(["FYm","nYm"]),"G2 level, revision, nowcast and its revision":purge_on(["FYm","nYm","Ynow","nYnow"])}
LABEL={"FEDGOV":"Government spending","NV":"$F_t(1,4)$, cleaned","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus","x10YBOND":"Bond yield","FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence","FYm":"GDP growth forecast (SPF)"}
rng=np.random.default_rng(646464); rows=[]; store={}
def suff(cols,sh):
    y=d[cols].to_numpy(float); Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])),u.T).T; out={}
    for si,nm in [(0,"surprise"),(sh,"news")]:
        e=eta[:,si]; tss=((e-e.mean())**2).sum(); ps=[]
        for pc in range(NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
        ps=np.array(ps); out[nm]=(int((ps<0.10).sum()),int((ps<0.05).sum()),ps.min())
    return out
def growth_corr(cols):
    c2=cols+([] if "FYm" in cols else ["FYm"]); y2=d[c2].to_numpy(float); X2=np.hstack([np.ones((T-p,1))]+[y2[p-l:T-l] for l in range(1,p+1)]); u2=y2[p:]-X2@np.linalg.lstsq(X2,y2[p:],rcond=None)[0]; e2=np.linalg.solve(np.linalg.cholesky(u2.T@u2/len(u2)),u2.T).T
    uy=u2[:,c2.index("FYm")]; uy=uy-u2[:,0]*(u2[:,0]@uy)/(u2[:,0]@u2[:,0]); return np.corrcoef(e2[:,c2.index("NV")],uy)[0,1]
for nm,(ser,r2,coef) in V.items():
    d["NV"]=ser; print(f"{nm}: R2 {r2:.2f}, coefficients {coef}, corr with F {np.corrcoef(ser,d.F)[0,1]:.2f}")
    for spec,mk in [("baseline",lambda m_:["FEDGOV","NV","GDP","C_ndsv"]+sub+[m_]),("GDP forecast in the VAR, ordered last",lambda m_:["FEDGOV","NV","GDP","C_ndsv"]+sub+[m_,"FYm"]),("GDP forecast in the VAR, ordered first",lambda m_:["FEDGOV","FYm","NV","GDP","C_ndsv"]+sub+[m_])]:
        for mn,mvv in MEAS3.items():
            if spec!="baseline" and mn!="standard deviation": continue
            cols=mk(mvv); sh=cols.index("NV"); sf=suff(cols,sh); irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000)
            if spec=="baseline" and nm.startswith("G1"): store[mn]=(cols,irf,mvv)
            r={"version":nm,"specification":spec,"inequality":mn,"R2":r2,"shock_corr_growth_surprise":growth_corr(cols),"suff_surprise_10":sf["surprise"][0],"suff_surprise_5":sf["surprise"][1],"suff_news_10":sf["news"][0],"suff_news_5":sf["news"][1],"suff_minp":min(sf["surprise"][2],sf["news"][2])}
            for v,l in [("C_ndsv","c"),(mvv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
                z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[5,16,50,84,95],axis=0)
                for kk in (0,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"],r[f"{l}_hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[4,kk]
                r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
            zs=irf[:,:,cols.index(mvv),0]; qs=np.percentile(zs,[16,50,84],axis=0); r["surprise_ineq_h4"],r["surprise_ineq_hi_h4"],r["surprise_ineq_h8"]=qs[1,4],qs[2,4],qs[1,8]
            rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_GDP_Only_Romer_Romer.csv',index=False)
            print(f"  {spec[:24]:24s} {mn[:5]:5s} corr {r['shock_corr_growth_surprise']:+.2f} suff s {sf['surprise'][0]}/{sf['surprise'][1]} n {sf['news'][0]}/{sf['news'][1]} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h2 {r['c_h2']:+.2f}[{r['c_lo_h2']:+.2f},{r['c_hi_h2']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] 90%hi {r['c_hi90_h8']:+.2f} falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f}[{r['y_lo_h0']:+.2f},{r['y_hi_h0']:+.2f}] | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f} | surp ineq h4 {r['surprise_ineq_h4']:+.2f} h8 {r['surprise_ineq_h8']:+.2f}",flush=True)
cols,irf,mvv=store["standard deviation"]
for sname,sv in (("news","NV"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(2,5,figsize=(18,6.8)); si=cols.index(sv); ax.flat[9].axis("off")
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,si],LABEL.get(v,"Inequality (standard deviation)"))
    fig.suptitle(f"F(1,4) cleaned of the level and revision of the SPF GDP growth forecast: responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/GDP_only_RR_{sname}_all.png',dpi=130); plt.close(fig)
fig,ax=plt.subplots(3,5,figsize=(17,9.2))
for r_,mn in enumerate(MEAS3):
    c2,i2,m2=store[mn]; s2=c2.index("NV")
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
    panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
    ax[r_,0].text(0,1.05,f"GDP growth forecast level and revision removed: news shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/GDP_only_RR_measures_news.png',dpi=130); plt.close(fig)
