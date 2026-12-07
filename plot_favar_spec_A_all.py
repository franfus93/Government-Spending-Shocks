# Specification A, all variables, both shocks.
# FAVAR, 12 variables in this order: government spending, SPF GDP growth forecast, F(1,4) (SPF mean), real GDP,
# consumption (nondurables + services), federal surplus, fed funds rate, consumer confidence,
# consumption inequality (standard deviation), and the first three FRED-QD principal components.
# Recursive identification: surprise = shock 1, spending news = shock 3 (after the GDP growth forecast).
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. 68% and 90% bands.
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
cols=["FEDGOV","FY","F","GDP","C_ndsv","SUR","FED_FUNDS","CSCICP03USM665S","C_SD_LNCONS_SA","PC1","PC2","PC3"]
LABEL={"FEDGOV":"Government spending","FY":"GDP growth forecast (SPF)","F":"Spending forecast F(1,4)","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus",
       "FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence","C_SD_LNCONS_SA":"Inequality (standard deviation)","PC1":"Factor 1","PC2":"Factor 2","PC3":"Factor 3"}
t=suff3(cols,3); print("sufficiency rejections (of %d): surprise %d, macro news %d, spending news %d"%(len(t["news"]),(t["surprise"]<0.1).sum(),(t["macro"]<0.1).sum(),(t["news"]<0.1).sum()))
print(d[cols].describe().loc[["mean","std"]].round(2).to_string())
rng=np.random.default_rng(353535); irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); print("draws kept",irf.shape[0])
for sname,sv in (("news","F"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(3,4,figsize=(15,9.6)); s=cols.index(sv)
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,s],LABEL[v])
    fig.suptitle(f"Specification A: responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.96)); fig.savefig(f'Figures/FAVAR_spec_A_all_{sname}.png',dpi=130); plt.close(fig)
    for i,v in enumerate(cols):
        q=np.percentile(irf[:,:,i,s],[16,50,84],axis=0); print(f"{sname:8s} {LABEL[v][:28]:28s} h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h4 {q[1,4]:+.2f}[{q[0,4]:+.2f},{q[2,4]:+.2f}] h8 {q[1,8]:+.2f}[{q[0,8]:+.2f},{q[2,8]:+.2f}]")
