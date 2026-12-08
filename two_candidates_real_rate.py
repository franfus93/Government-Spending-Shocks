"""
two_candidates_real_rate.py
Real interest rate responses in the two candidate specifications (FAVAR A, tightness 0.2; BVAR V1, tightness 0.4).
Two measures:
 (1) Model-consistent ex-ante real rate. Quarterly annualised CPI inflation is added to each VAR, and the real rate
     response is  r(h) = i(h) - pi(h+1), the fed funds rate response minus next quarter's inflation response.
     Also its cumulated value (sum over 0..h, divided by 4), the model's sufficient statistic.
 (2) Survey-based ex-ante real rate. The fed funds rate is replaced in the VAR by the fed funds rate minus the SPF
     median CPI inflation forecast for the next four quarters.
News and surprise shocks, nondurables + services, inequality = standard deviation, 4 lags, 1981Q4-2019Q4, 5,000 draws.
Output: Tables/Table_Two_Candidates_Real_Rate.csv, Figures/{FAVAR_A,BVAR_V1}_real_rate.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
c=pd.read_excel("Data/SPF_Median_CPI_Level.xlsx"); c["TIME"]=pd.to_datetime(dict(year=c.YEAR,month=3*c.QUARTER,day=1)); c["EPI"]=c[["CPI3","CPI4","CPI5","CPI6"]].mean(axis=1)
d=d.merge(c[["TIME","EPI"]],on="TIME",how="left")
f=pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy(); f["TIME"]=pd.to_datetime(f.sasdate,format="%m/%d/%Y"); f["PIq"]=400*np.log(f.CPIAUCSL.astype(float)).diff()
d=d.merge(f[["TIME","PIq"]],on="TIME",how="left"); d["RR_spf"]=d.FED_FUNDS-d.EPI
assert d[["PIq","EPI","RR_spf"]].notna().all().all(), d[["PIq","EPI"]].isna().sum()
print("means: fed funds %.2f, CPI inflation (q, annualised) %.2f, SPF expected inflation %.2f, survey-based real rate %.2f"%(d.FED_FUNDS.mean(),d.PIq.mean(),d.EPI.mean(),d.RR_spf.mean()))
SP={"FAVAR_A":("FAVAR A",["SUR","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],0.2),"BVAR_V1":("BVAR V1",["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"],[],0.4)}
rng=np.random.default_rng(464646); rows=[]; mv="C_SD_LNCONS_SA"; H=np.arange(16)
def add(rows,lab,sname,var,z):
    q=np.percentile(z,[5,16,50,84,95],axis=0); r={"model":lab,"shock":sname,"variable":var}
    for kk in (0,1,2,4,8,12,15): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"],r[f"lo90_h{kk}"],r[f"hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[0,kk],q[4,kk]
    r["prob_pos_avg_0_4"]=(z[:,:5].mean(1)>0).mean(); r["prob_pos_avg_0_8"]=(z[:,:9].mean(1)>0).mean(); rows.append(r)
    print(f"{lab} {sname:8s} {var:34s} h0 {q[2,0]:+.2f}[{q[1,0]:+.2f},{q[3,0]:+.2f}] h2 {q[2,2]:+.2f}[{q[1,2]:+.2f},{q[3,2]:+.2f}] h4 {q[2,4]:+.2f}[{q[1,4]:+.2f},{q[3,4]:+.2f}] h8 {q[2,8]:+.2f}[{q[1,8]:+.2f},{q[3,8]:+.2f}] h12 {q[2,12]:+.2f}[{q[1,12]:+.2f},{q[3,12]:+.2f}] P+ {r['prob_pos_avg_0_4']:.2f}/{r['prob_pos_avg_0_8']:.2f}",flush=True)
def pan(a,z,name):
    q=np.percentile(z,[5,16,50,84,95],axis=0); hh=np.arange(z.shape[1])
    a.fill_between(hh,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(hh,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(hh,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,z.shape[1]-1); a.set_xlabel(name,fontsize=12); a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
for key,(lab,sub,pcs,lam) in SP.items():
    cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+["PIq",mv]+pcs; t=suff3(cols,len(pcs)); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000)
    print(f"{lab} with inflation added: sufficiency rejections {sum(int((t[k]<0.1).sum()) for k in t)} of {3*len(t['news'])} (min p {min(t[k].min() for k in t):.2f})")
    cols2=[("RR_spf" if v=="FED_FUNDS" else v) for v in ["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]+pcs]; t2=suff3(cols2,len(pcs)); irf2,_=minnesota_irf(d[cols2].to_numpy(float),4,lam,5000)
    print(f"{lab} with survey-based real rate: sufficiency rejections {sum(int((t2[k]<0.1).sum()) for k in t2)} of {3*len(t2['news'])} (min p {min(t2[k].min() for k in t2):.2f})")
    fig,ax=plt.subplots(2,5,figsize=(18,6.8))
    for r_,(sname,sv) in enumerate((("news","F"),("surprise","FEDGOV"))):
        s=cols.index(sv); i_=irf[:,:,cols.index("FED_FUNDS"),s]; p_=irf[:,:,cols.index("PIq"),s]; rr=i_[:,:16]-p_[:,1:17]; cum=np.cumsum(rr,axis=1)/4; rs=irf2[:,:16,cols2.index("RR_spf"),cols2.index(sv)]
        for var,z in [("Fed funds rate",i_[:,:16]),("CPI inflation",p_[:,:16]),("Ex-ante real rate (VAR)",rr),("Cumulated ex-ante real rate",cum),("Survey-based real rate",rs),("Consumption (inflation added)",irf[:,:16,cols.index("C_ndsv"),s]),("Inequality (inflation added)",irf[:,:16,cols.index(mv),s])]: add(rows,lab,sname,var,z)
        for cc,(nm,z) in enumerate([("Fed funds rate",i_[:,:16]),("CPI inflation",p_[:,:16]),("Ex-ante real rate (VAR-consistent)",rr),("Cumulated ex-ante real rate",cum),("Survey-based real rate (SPF)",rs)]): pan(ax[r_,cc],z,nm)
        ax[r_,0].text(0,1.05,f"{lab}: {'spending news' if sname=='news' else 'spending surprise'} shock",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.96)); fig.savefig(f'Figures/{key}_real_rate.png',dpi=130); plt.close(fig)
    pd.DataFrame(rows).to_csv('Tables/Table_Two_Candidates_Real_Rate.csv',index=False)
# side check: is nondurables + services the Ascari et al. consumption concept?
a=pd.read_excel("Data/data_ascari.xlsx"); a=a.loc[:,~a.columns.duplicated()]; a["TIME"]=pd.to_datetime(a.TIME); m=d.merge(a[["TIME","lrcndsv"]],on="TIME")
print("Ascari file: %d quarters %s to %s | corr of quarterly changes of lrcndsv with ND+S %.2f, with total consumption %.2f"%(len(m),m.TIME.min().date(),m.TIME.max().date(),m.lrcndsv.diff().corr(m.C_ndsv.diff()),m.lrcndsv.diff().corr(m.CONS.diff())))
