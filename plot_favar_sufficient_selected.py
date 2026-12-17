# IRFs for three informationally sufficient FAVARs from favar_sufficient_search.py (GDP forecast ordered before
# F(1,4)): the one with the highest probability of a consumption fall over two years, the most parsimonious among
# the strongest ten, and the one at the median of that probability. News shock, 5,000 draws, Minnesota prior.
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
t=pd.read_csv('Tables/Table_FAVAR_Sufficient_Search.csv'); t["cf8"]=1-t.news_c_prob_pos_cum_0_8; t["extras"]=t.extras.fillna("")
top=t.sort_values("cf8",ascending=False); best=top.iloc[0]; pars=top.head(10).sort_values(["n","cf8"],ascending=[True,False]).iloc[0]
med=t.iloc[(t.cf8-t.cf8.median()).abs().argsort().iloc[0]]
NAME.update({"FED_FUNDS":"Fed funds rate","x10YBOND":"Bond yield"}); LAB={"SUR":"surplus","x10YBOND":"bond yield","FED_FUNDS":"fed funds rate","RER":"real exchange rate","CP_REAL":"corporate profits","CSCICP03USM665S":"consumer confidence","SP500":"S&P 500","CPIAUCSL_CH1":"inflation","UNRATE":"unemployment"}
rng=np.random.default_rng(333333); mv="C_SD_LNCONS_SA"; fig,ax=plt.subplots(3,5,figsize=(17,9.5))
for r_,(tag,row) in enumerate([("strongest",best),("most parsimonious of the strongest ten",pars),("median",med)]):
    sub=row.extras.split(); k=int(row.factors); cols=["FEDGOV","FY","F","GDP","C_ndsv"]+sub+[mv]+[f"PC{j+1}" for j in range(k)]
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); s=cols.index("F"); rate=row.rate
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
    panel(ax[r_,4],irf[:,:,cols.index(mv),s],"Inequality (standard deviation)")
    ax[r_,0].text(0,1.05,f"Sufficient FAVAR ({tag}): {', '.join(LAB[x] for x in sub)}; {k} factors",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    z=irf[:,:,cols.index("C_ndsv"),s]; q=np.percentile(z,[16,50,84],axis=0); zi=irf[:,:,cols.index(mv),s]; qi=np.percentile(zi,[16,50,84],axis=0)
    print(f"{tag}: {sub} k={k} | C h4 {q[1,4]:+.2f}[{q[0,4]:+.2f},{q[2,4]:+.2f}] h8 {q[1,8]:+.2f}[{q[0,8]:+.2f},{q[2,8]:+.2f}] falls {(z[:,:5].sum(1)<0).mean():.2f}/{(z[:,:9].sum(1)<0).mean():.2f} | ineq h0 {qi[1,0]:+.2f}[{qi[0,0]:+.2f},{qi[2,0]:+.2f}] rises {(zi[:,:5].sum(1)>0).mean():.2f}")
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/FAVAR_sufficient_selected.png',dpi=130)
