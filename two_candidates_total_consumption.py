"""
two_candidates_total_consumption.py
The two candidate specifications with the earlier consumption measure (total real consumption, CONS in data.xlsx)
in place of nondurables + services.
  FAVAR A: spending, GDP growth forecast (SPF mean), F(1,4), GDP, consumption, surplus, fed funds rate,
           consumer confidence, inequality, PC1-PC3. Minnesota tightness 0.2.
  BVAR V1: same without factors, plus the bond yield. Minnesota tightness 0.4 (and 0.2).
4 lags, 1981Q4-2019Q4, 5,000 draws; both consumption measures; three inequality measures; sufficiency re-tested.
Output: Tables/Table_Two_Candidates_Total_Consumption.csv, Figures/{FAVAR_A,BVAR_V1}_total_consumption_{news,surprise}.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
print("corr of quarterly changes, total consumption vs nondurables + services: %.2f"%d.CONS.diff().corr(d.C_ndsv.diff()))
LABEL={"FEDGOV":"Government spending","GDP":"Real GDP","CONS":"Consumption (total)","C_ndsv":"Consumption (ND + S)","FED_FUNDS":"Fed funds rate"}
SP={"FAVAR_A":("FAVAR A",["SUR","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],(0.2,)),
    "BVAR_V1":("BVAR V1",["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"],[],(0.4,0.2))}
rng=np.random.default_rng(444444); rows=[]
for key,(lab,sub,pcs,lams) in SP.items():
    store={}
    for cv in ("CONS","C_ndsv"):
        for mn,mv in MEAS3.items():
            cols=["FEDGOV","FYm","F","GDP",cv]+sub+[mv]+pcs; t=suff3(cols,len(pcs)); rj={k:int((t[k]<0.1).sum()) for k in t}
            for lam in lams:
                irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000)
                if cv=="CONS" and lam==lams[0]: store[mn]=(cols,irf,mv)
                for sname,sv in (("news","F"),("surprise","FEDGOV")):
                    r={"model":lab,"consumption":LABEL[cv],"inequality":mn,"lambda":lam,"shock":sname,"sufficiency_tests":len(t["news"]),"rej_surprise":rj["surprise"],"rej_gdp_forecast":rj["macro"],"rej_news":rj["news"],"min_p":min(t[k].min() for k in t)}
                    for v,l in [(mv,"ineq"),(cv,"c"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
                        z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
                        for kk in (0,1,2,4,8,12,16): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                        r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
                    rows.append(r)
                    print(f"{lab} {cv:6s} {mn[:5]:5s} lam {lam} {sname:8s} suff {rj['surprise']}/{rj['macro']}/{rj['news']} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f} | Y h0 {r['y_h0']:+.2f}",flush=True)
    pd.DataFrame(rows).to_csv('Tables/Table_Two_Candidates_Total_Consumption.csv',index=False)
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        fig,ax=plt.subplots(3,5,figsize=(17,9.2))
        for r_,mn in enumerate(MEAS3):
            c2,i2,m2=store[mn]; s2=c2.index(sv)
            for cc,v in enumerate(["FEDGOV","GDP","CONS","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
            panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"{lab} with total consumption: {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/{key}_total_consumption_{sname}.png',dpi=130); plt.close(fig)
