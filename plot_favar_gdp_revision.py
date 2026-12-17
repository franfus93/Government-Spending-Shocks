# IRFs: FAVAR with F(1,4) (SPF mean) ordered after the SPF GDP growth revision (quarters t+1..t+3) only.
# Order: GDP growth revision, spending, F(1,4), GDP, consumption ND+S, surplus, bond yield, inequality, PC1-PC4.
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. News and surprise shocks, three inequality measures.
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])
rng=np.random.default_rng(272727); title,rest,pcs=MODELS["B_FAVAR"]; store={}
for mn,mv in MEAS3.items():
    cols=["nYq13","FEDGOV","F"]+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
for sname,sv in (("news","F"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
    for r_,mn in enumerate(MEAS3):
        cols,irf,mv=store[mn]; s=cols.index(sv)
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
        panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
        ax[r_,0].text(0,1.05,f"FAVAR, GDP growth revision ordered first: {sname} shock (F(1,4)), inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_GDP_revision_first_{sname}.png',dpi=130); plt.close(fig); print("saved",sname)
