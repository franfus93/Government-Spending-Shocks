# Specification A with the GDP growth forecast built exactly like F(1,4): sum of the SPF MEAN annualised growth
# forecasts for quarters t+1..t+4 (Data/SPF_Mean_RGDP_Growth.xlsx, DRGDP3..DRGDP6).
# FAVAR, order: government spending, GDP growth forecast, F(1,4), real GDP, consumption (ND + S), federal surplus,
# fed funds rate, consumer confidence, inequality, PC1-PC3. Surprise = shock 1, spending news = shock 3.
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. All variables (inequality = s.d.) for both
# shocks, plus the three inequality measures. Output: Figures/FAVAR_spec_A_mean_*.png, Tables/Table_FAVAR_Spec_A_Mean.csv
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left"); assert d.FYm.notna().all()
print("mean-based vs median-based GDP growth forecast: corr %.3f, sd %.2f vs %.2f, mean %.2f vs %.2f | corr with F(1,4): %.2f vs %.2f"%(d.FYm.corr(d.FY),d.FYm.std(),d.FY.std(),d.FYm.mean(),d.FY.mean(),d.F.corr(d.FYm),d.F.corr(d.FY)))
base=["FEDGOV","FYm","F","GDP","C_ndsv","SUR","FED_FUNDS","CSCICP03USM665S"]; pcs=["PC1","PC2","PC3"]
LABEL={"FEDGOV":"Government spending","FYm":"GDP growth forecast (SPF mean)","F":"Spending forecast F(1,4)","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus",
       "FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence","PC1":"Factor 1","PC2":"Factor 2","PC3":"Factor 3"}
rng=np.random.default_rng(363636); rows=[]; store={}
for mn,mv in MEAS3.items():
    cols=base+[mv]+pcs; t=suff3(cols,3); irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
    print(f"{mn}: sufficiency rejections of {len(t['news'])}: surprise {(t['surprise']<0.1).sum()}, GDP forecast {(t['macro']<0.1).sum()}, news {(t['news']<0.1).sum()} (min p {min(t[k].min() for k in t):.2f})")
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        s=cols.index(sv)
        for i,v in enumerate(cols):
            z=irf[:,:,i,s]; q=np.percentile(z,[16,50,84],axis=0); r={"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
            for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
            if mn=="standard deviation" or v==mv or v=="C_ndsv": print(f"  {sname:8s} {r['variable'][:30]:30s} h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h4 {q[1,4]:+.2f}[{q[0,4]:+.2f},{q[2,4]:+.2f}] h8 {q[1,8]:+.2f}[{q[0,8]:+.2f},{q[2,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Spec_A_Mean.csv',index=False)
cols,irf,mv=store["standard deviation"]
for sname,sv in (("news","F"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(3,4,figsize=(15,9.6)); s=cols.index(sv)
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,s],LABEL.get(v,"Inequality (standard deviation)"))
    fig.suptitle(f"Specification A (GDP growth forecast from SPF means): responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.96)); fig.savefig(f'Figures/FAVAR_spec_A_mean_all_{sname}.png',dpi=130); plt.close(fig)
    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
    for r_,mn in enumerate(MEAS3):
        c2,i2,m2=store[mn]; s2=c2.index(sv)
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
        panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
        ax[r_,0].text(0,1.05,f"Specification A (SPF means): {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_spec_A_mean_measures_{sname}.png',dpi=130); plt.close(fig)
