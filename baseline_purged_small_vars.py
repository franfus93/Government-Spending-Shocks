# Baseline (news purged before the VAR, nondurables + services) in smaller VARs. Both shocks.
# 4 lags, 1981Q4-2019Q4; Minnesota prior (lambda = 0.2) and flat prior.
import numpy as np, pandas as pd
bsrc=open('baseline_purged.py').read()
exec(bsrc.split("# ---- baseline (two-step purge) for both inequality measures")[0])
exec(bsrc[bsrc.index("def dyn_purge"):bsrc.index("prow=[]")])
d["F_dyn4"],s4=dyn_purge(4); d["F_lvl_dyn"]=d.F-s4*d.FY
rng=np.random.default_rng(31337)
SYS={"11: medium":REST,"8: GDP, C, surplus, bond yield, fed funds":["GDP","C_ndsv","SUR","x10YBOND","FED_FUNDS"],
     "7: GDP, C, surplus, bond yield":["GDP","C_ndsv","SUR","x10YBOND"],"6: GDP, C, fed funds":["GDP","C_ndsv","FED_FUNDS"],
     "5: GDP, C":["GDP","C_ndsv"],"4: C only":["C_ndsv"]}
MEAS3={"standard deviation":"C_SD_LNCONS_SA","90-10 gap":"C_9010_LNCONS_SA","50-10 gap":"C5010x"}
rows=[]; keep={}
for pname,nv in [("static","F_p"),("dynamic","F_lvl_dyn")]:
    for sn,rest in SYS.items():
        for mn,mv in MEAS3.items():
            for lam in (0.2,None):
                cols=["FEDGOV",nv]+rest+[mv]; irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,4000 if lam==0.2 else 2500)
                r={"purge":pname,"system":sn,"inequality":mn,"prior":"flat" if lam is None else "Minnesota 0.2"}
                for s,tag in [(0,"surprise"),(1,"news")]:
                    for v,lab in [(mv,"ineq"),("C_ndsv","c"),("FEDGOV","g")]+([("GDP","y")] if "GDP" in cols else []):
                        x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                        for k in (0,1,2,4,8): r[f"{tag}_{lab}_h{k}"],r[f"{tag}_{lab}_lo_h{k}"],r[f"{tag}_{lab}_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
                        r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                        if lab=="ineq": r[f"{tag}_ineq_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
                rows.append(r)
                if lam==0.2 and mn=="standard deviation": keep[(pname,sn)]=(cols,irf,mv)
                print(f"{pname:8s} {sn[:11]:11s} {mn:18s} {r['prior']:13s} NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] P>0 {r['news_ineq_prob_pos_h0']:.2f} cum {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | C h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f}"
                      +(f" Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f}" if "GDP" in cols else "")+f" | SURPRISE ineq h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Baseline_purged_small_VARs.csv',index=False)
for pname in ("static","dynamic"):
    fig,ax=plt.subplots(len(SYS),4,figsize=(15,2.8*len(SYS)))
    for r_,sn in enumerate(SYS):
        cols,irf,mv=keep[(pname,sn)]
        panel(ax[r_,0],irf[:,:,cols.index("C_ndsv"),1],"News: consumption (ND + services)"); panel(ax[r_,1],irf[:,:,-1,1],"News: inequality (s.d.)")
        panel(ax[r_,2],irf[:,:,cols.index("C_ndsv"),0],"Surprise: consumption (ND + services)"); panel(ax[r_,3],irf[:,:,-1,0],"Surprise: inequality (s.d.)")
        ax[r_,0].text(0,1.05,f"{sn} variables" if sn[0].isdigit() and ":" not in sn else sn.replace(":"," variables:",1),transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Baseline_purged_small_VARs_{pname}.png',dpi=130); plt.close(fig)
