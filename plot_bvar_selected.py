# VARs without factors selected from bvar_sufficient_search.py. GDP growth forecast (SPF mean) ordered before F(1,4).
#   V1 (best compromise): surplus, bond yield, fed funds rate, consumer confidence               (10 variables)
#   V2 (stronger consumption): V1 + investment, net exports                                        (12 variables)
#   V3 (strongest consumption): bond yield, fed funds rate, investment, net exports               (10 variables)
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. Sufficiency: 28 tests per shock (7 factors x 1-4 lags).
# Output: Figures/BVAR_V1_all_{news,surprise}.png, Figures/BVAR_V1_measures_{news,surprise}.png, Figures/BVAR_selected_news.png,
#         Tables/Table_BVAR_Selected.csv
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left")
LABEL={"FEDGOV":"Government spending","FYm":"GDP growth forecast (SPF mean)","F":"Spending forecast F(1,4)","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus","x10YBOND":"Bond yield",
       "FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence","LINV":"Investment","NX":"Net exports"}
SP={"V1":("surplus, bond yield, fed funds rate, consumer confidence",["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]),
    "V2":("V1 plus investment and net exports",["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S","LINV","NX"]),
    "V3":("bond yield, fed funds rate, investment, net exports",["x10YBOND","FED_FUNDS","LINV","NX"])}
rng=np.random.default_rng(393939); rows=[]; store={}
for key,(lab,sub) in SP.items():
    for mn,mv in MEAS3.items():
        if key!="V1" and mn!="standard deviation": continue
        cols=["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]; t=suff3(cols,0); irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[(key,mn)]=(cols,irf,mv)
        print(f"{key} {mn}: sufficiency rejections of {len(t['news'])}: surprise {(t['surprise']<0.1).sum()}, GDP forecast {(t['macro']<0.1).sum()}, news {(t['news']<0.1).sum()} (min p {min(t[k].min() for k in t):.2f})")
        for sname,sv in (("news","F"),("surprise","FEDGOV")):
            s=cols.index(sv)
            for i,v in enumerate(cols):
                z=irf[:,:,i,s]; q=np.percentile(z,[16,50,84],axis=0); r={"specification":key,"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
                for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
                if (key=="V1" and mn=="standard deviation") or v in (mv,"C_ndsv","FED_FUNDS","GDP"): print(f"  {sname:8s} {r['variable'][:30]:30s} h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h4 {q[1,4]:+.2f}[{q[0,4]:+.2f},{q[2,4]:+.2f}] h8 {q[1,8]:+.2f}[{q[0,8]:+.2f},{q[2,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
pd.DataFrame(rows).to_csv('Tables/Table_BVAR_Selected.csv',index=False)
cols,irf,mv=store[("V1","standard deviation")]
for sname,sv in (("news","F"),("surprise","FEDGOV")):
    fig,ax=plt.subplots(2,5,figsize=(18,6.6)); s=cols.index(sv)
    for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,s],LABEL.get(v,"Inequality (standard deviation)"))
    fig.suptitle(f"VAR without factors (V1): responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
    fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/BVAR_V1_all_{sname}.png',dpi=130); plt.close(fig)
    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
    for r_,mn in enumerate(MEAS3):
        c2,i2,m2=store[("V1",mn)]; s2=c2.index(sv)
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
        panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
        ax[r_,0].text(0,1.05,f"VAR without factors (V1): {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/BVAR_V1_measures_{sname}.png',dpi=130); plt.close(fig)
fig,ax=plt.subplots(3,5,figsize=(17,9.2))
for r_,(key,(lab,sub)) in enumerate(SP.items()):
    c2,i2,m2=store[(key,"standard deviation")]; s2=c2.index("F")
    for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
    panel(ax[r_,4],i2[:,:,c2.index(m2),s2],"Inequality (standard deviation)")
    ax[r_,0].text(0,1.05,f"VAR without factors, news shock. {key}: {lab}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig('Figures/BVAR_selected_news.png',dpi=130); plt.close(fig)
