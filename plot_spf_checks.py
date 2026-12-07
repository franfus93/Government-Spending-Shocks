# IRFs for the SPF checks: mean versus median news measures, the split by forecast horizon, and the
# state-and-local placebo. News shock, standard deviation of consumption as the inequality measure.
# FAVAR and large VAR, nondurables + services, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])                                   # d with SPF revisions, incl. nSL13
for lab,fn in [("mean","Data/SPF_Mean_RFEDGOV_Growth.xlsx"),("med","Data/SPF_Median_RFEDGOV_Growth.xlsx")]:
    x=pd.read_excel(fn); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); g=lambda k: x[f"DRFEDGOV{k}"]
    o=pd.DataFrame({"TIME":x.TIME}); o[f"F_{lab}"]=g(3)+g(4)+g(5)+g(6); o[f"n_{lab}"]=(g(3)+g(4)+g(5))-(g(4)+g(5)+g(6)).shift(1)
    o[f"now_{lab}"]=g(2)-g(3).shift(1); o[f"near_{lab}"]=(g(3)-g(4).shift(1))+(g(4)-g(5).shift(1)); o[f"far_{lab}"]=g(5)-g(6).shift(1)
    d=d.merge(o,on="TIME",how="left")
rng=np.random.default_rng(232323); MV="C_SD_LNCONS_SA"
FIGS={
 "mean_vs_median":[("Revision (t+1 to t+3), SPF mean [as in the dataset]",["FEDGOV","n_mean"],"n_mean"),("Revision (t+1 to t+3), SPF median",["FEDGOV","n_med"],"n_med"),
                   ("F(1,4), SPF mean [as in the dataset]",["FEDGOV","F_mean"],"F_mean"),("F(1,4), SPF median",["FEDGOV","F_med"],"F_med")],
 "horizon_split_mean":[("Far news: revision for quarter t+3, after nearer revisions (mean)",["FEDGOV","now_mean","near_mean","far_mean"],"far_mean"),
                       ("Near news: revision for quarters t+1, t+2, after the nowcast revision (mean)",["FEDGOV","now_mean","near_mean"],"near_mean"),
                       ("Current quarter: nowcast revision (mean)",["FEDGOV","now_mean"],"now_mean")],
 "horizon_split_median":[("Far news: revision for quarter t+3, after nearer revisions (median)",["FEDGOV","now_med","near_med","far_med"],"far_med"),
                         ("Near news: revision for quarters t+1, t+2, after the nowcast revision (median)",["FEDGOV","now_med","near_med"],"near_med"),
                         ("Current quarter: nowcast revision (median)",["FEDGOV","now_med"],"now_med")],
 "placebo_state_local":[("Federal spending news (dataset revision), after state and local news",["FEDGOV","nSL13","n_mean"],"n_mean"),
                        ("Placebo: state and local spending news, after federal news",["FEDGOV","n_mean","nSL13"],"nSL13")],
}
for key in ("B_FAVAR","C_large"):
    title,rest,pcs=MODELS[key]
    for fname,specs in FIGS.items():
        fig,ax=plt.subplots(len(specs),5,figsize=(17,3.1*len(specs)+0.2),squeeze=False)
        for r_,(lab,head,NV) in enumerate(specs):
            cols=head+rest+[MV]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); s=cols.index(NV)
            rate_="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            for cc,v in enumerate(["FEDGOV","GDP","C_ndsv",rate_]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,4],irf[:,:,cols.index(MV),s],"Inequality (standard deviation)")
            ax[r_,0].text(0,1.05,f"{title}: {lab}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/SPF_{fname}_{key}.png',dpi=130); plt.close(fig); print("saved",fname,key,flush=True)
