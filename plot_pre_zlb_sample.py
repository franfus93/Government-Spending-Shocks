"""
plot_pre_zlb_sample.py
IRFs on the pre-ZLB sample 1981Q4-2008Q4 for the two candidate specifications.
BVAR V1 (tightness 0.4): spending, GDP growth forecast, F(1,4), GDP, consumption (ND + S), surplus, bond yield, fed funds rate,
consumer confidence, inequality.  FAVAR A (tightness 0.2): the same without the bond yield, plus PC1-PC3.
News and surprise shocks, 4 lags, 5,000 draws; 68% and 90% bands.
Output: Figures/PreZLB_{BVAR_V1,FAVAR_A}_{news,surprise}_all.png, Figures/PreZLB_{BVAR_V1,FAVAR_A}_measures_news.png,
        Tables/Table_Pre_ZLB_IRFs.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left"); keep=(d.TIME<="2008-12-01").to_numpy(); d=d[keep].reset_index(drop=True); fac=fac[keep]
print("sample",d.TIME.min().date(),"to",d.TIME.max().date(),len(d),"quarters")
LABEL={"FEDGOV":"Government spending","FYm":"GDP growth forecast (SPF)","F":"Spending forecast F(1,4)","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus","x10YBOND":"Bond yield",
       "FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence"}
SP={"BVAR_V1":("BVAR V1",["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"],[],0.4),"FAVAR_A":("FAVAR A",["SUR","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],0.2)}
rng=np.random.default_rng(555555); rows=[]
for key,(lab,sub,pcs,lam) in SP.items():
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]+pcs; t=suff3(cols,len(pcs)); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000); store[mn]=(cols,irf,mv)
        print(f"{lab} {mn}: sufficiency rejections {sum(int((t[k]<0.1).sum()) for k in t)} of {3*len(t['news'])} (min p {min(t[k].min() for k in t):.2f})")
        for sname,sv in (("news","F"),("surprise","FEDGOV")):
            s=cols.index(sv)
            for i,v in enumerate(cols):
                if v.startswith("PC"): continue
                z=irf[:,:,i,s]; q=np.percentile(z,[5,16,50,84,95],axis=0); r={"model":lab,"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
                for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
                r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
                if mn=="standard deviation" or v==mv: print(f"  {sname:8s} {r['variable'][:30]:30s} h0 {q[2,0]:+.2f}[{q[1,0]:+.2f},{q[3,0]:+.2f}] h2 {q[2,2]:+.2f}[{q[1,2]:+.2f},{q[3,2]:+.2f}] h4 {q[2,4]:+.2f}[{q[1,4]:+.2f},{q[3,4]:+.2f}] h8 {q[2,8]:+.2f}[{q[1,8]:+.2f},{q[3,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
    cols,irf,mv=store["standard deviation"]; shown=[v for v in cols if not v.startswith("PC")]
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        fig,ax=plt.subplots(2,5,figsize=(18,6.8)); s=cols.index(sv)
        for a_ in ax.flat[len(shown):]: a_.axis("off")
        for a_,v in zip(ax.flat,shown): panel(a_,irf[:,:,cols.index(v),s],LABEL.get(v,"Inequality (standard deviation)"))
        fig.suptitle(f"{lab}, 1981Q4-2008Q4: responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
        fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/PreZLB_{key}_{sname}_all.png',dpi=130); plt.close(fig)
    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
    for r_,mn in enumerate(MEAS3):
        c2,i2,m2=store[mn]; s2=c2.index("F")
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
        panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
        ax[r_,0].text(0,1.05,f"{lab}, 1981Q4-2008Q4: news shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/PreZLB_{key}_measures_news.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_Pre_ZLB_IRFs.csv',index=False)
