"""
two_candidates_cleveland_real_rate.py
Real rate as in Figure B.16 of the paper: the 10-year real interest rate estimated by the Federal Reserve Bank of
Cleveland (FRED mnemonic REAINTRATREARAT10Y, monthly, from 1982M1), included in the VAR in place of the nominal
interest rate. Quarterly averages; the sample starts in 1982Q1 because the series does.
  BVAR V1 : the real rate replaces the 10-year bond yield (the fed funds rate stays).
  FAVAR A : the real rate replaces the fed funds rate (the model has no bond yield); a second version adds it.
Needs the series as a CSV with a date column and a value column (the FRED download format), by default
Data/REAINTRATREARAT10Y.csv; another path can be given in the environment variable REAL_RATE_FILE.
4 lags, 5,000 draws, Minnesota prior (0.2 for the FAVAR, 0.4 for the BVAR), inequality = standard deviation.
Output: Tables/Table_Two_Candidates_Cleveland_Real_Rate.csv, Figures/{FAVAR_A,BVAR_V1}_cleveland_real_rate.png
"""
import warnings, os, sys; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
path=os.environ.get("REAL_RATE_FILE","Data/REAINTRATREARAT10Y.csv"); tag=os.environ.get("REAL_RATE_TAG","")
if not os.path.exists(path): sys.exit(f"missing {path}: download REAINTRATREARAT10Y from FRED and save it there")
rr=pd.read_csv(path); rr.columns=["DATE","RR10"]; rr["DATE"]=pd.to_datetime(rr.DATE); rr["RR10"]=pd.to_numeric(rr.RR10,errors="coerce")
q=rr.set_index("DATE").RR10.resample("QS").mean().dropna().reset_index(); q["TIME"]=q.DATE+pd.offsets.MonthBegin(2)   # quarter labelled by its last month, as in data.xlsx
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left").merge(q[["TIME","RR10"]],on="TIME",how="left")
keep=d.RR10.notna().to_numpy(); first=int(np.argmax(keep)); assert keep[first:].all(), "gaps in the real rate series"
d=d.iloc[first:].reset_index(drop=True); fac=fac[first:]
print(f"sample {d.TIME.min().date()} to {d.TIME.max().date()}, {len(d)} quarters | corr of real rate with bond yield {d.RR10.corr(d.x10YBOND):.2f}, with fed funds {d.RR10.corr(d.FED_FUNDS):.2f}")
LABEL={"FEDGOV":"Government spending","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","RR10":"10-year real rate (Cleveland Fed)","FED_FUNDS":"Fed funds rate"}
SP={"BVAR_V1":("BVAR V1, real rate in place of the bond yield",["SUR","RR10","FED_FUNDS","CSCICP03USM665S"],[],0.4),
    "FAVAR_A":("FAVAR A, real rate in place of the fed funds rate",["SUR","RR10","CSCICP03USM665S"],["PC1","PC2","PC3"],0.2),
    "FAVAR_A_add":("FAVAR A, real rate added",["SUR","RR10","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],0.2)}
rng=np.random.default_rng(474747); rows=[]; mv="C_SD_LNCONS_SA"
for key,(lab,sub,pcs,lam) in SP.items():
    cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]+pcs; t=suff3(cols,len(pcs)); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000)
    print(f"{lab}: sufficiency rejections {sum(int((t[k]<0.1).sum()) for k in t)} of {3*len(t['news'])} (min p {min(t[k].min() for k in t):.2f})")
    show=["FEDGOV","GDP","C_ndsv","RR10",mv]; fig,ax=plt.subplots(2,5,figsize=(18,6.8))
    for r_,(sname,sv) in enumerate((("news","F"),("surprise","FEDGOV"))):
        s=cols.index(sv)
        for cc,v in enumerate(show):
            z=irf[:,:,cols.index(v),s]; panel(ax[r_,cc],z,LABEL.get(v,"Inequality (standard deviation)")); qq=np.percentile(z,[16,50,84],axis=0)
            r={"model":lab,"shock":sname,"variable":LABEL.get(v,"Inequality (standard deviation)")}
            for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"]=qq[1,kk],qq[0,kk],qq[2,kk]
            r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
            if v in ("RR10","C_ndsv",mv): print(f"  {sname:8s} {r['variable'][:34]:34s} h0 {qq[1,0]:+.2f}[{qq[0,0]:+.2f},{qq[2,0]:+.2f}] h2 {qq[1,2]:+.2f}[{qq[0,2]:+.2f},{qq[2,2]:+.2f}] h4 {qq[1,4]:+.2f}[{qq[0,4]:+.2f},{qq[2,4]:+.2f}] h8 {qq[1,8]:+.2f}[{qq[0,8]:+.2f},{qq[2,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
        ax[r_,0].text(0,1.05,f"{lab}: {'spending news' if sname=='news' else 'spending surprise'} shock",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.96)); fig.savefig(f'Figures/{key}_cleveland_real_rate{tag}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv(f'Tables/Table_Two_Candidates_Cleveland_Real_Rate{tag}.csv',index=False)
