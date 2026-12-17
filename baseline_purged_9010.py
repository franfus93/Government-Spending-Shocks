# Baseline (news purged before the VAR) with the 90-10 percentile gap as the inequality measure.
# 11-variable VAR, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4. Both shocks.
import numpy as np, pandas as pd
bsrc=open('baseline_purged.py').read()
pre=bsrc.split("# ---- baseline (two-step purge) for both inequality measures")[0]
exec(pre)
dyn=bsrc[bsrc.index("def dyn_purge"):bsrc.index("prow=[]")]; exec(dyn)
X_=np.column_stack([np.ones(len(d)),d.FY]); d["F_dyn4"],s4=dyn_purge(4); d["F_lvl_dyn"]=d.F-s4*d.FY
rng=np.random.default_rng(909090)
MV="C_9010_LNCONS_SA"; LAB[MV]="Consumption Inequality (90-10)"; LAB["F_lvl_dyn"]=r"$F_t(1,4)$, purged (dynamic)"
rows=[]; keep={}
for pname,nv in [("static purge","F_p"),("dynamic purge","F_lvl_dyn")]:
    for p,lam in [(4,0.2),(4,None),(4,0.5),(4,0.1),(3,0.2),(2,0.2)]:
        cols=["FEDGOV",nv]+REST+[MV]; irf,_=minnesota_irf(d[cols].to_numpy(float),p,lam,5000 if (p==4 and lam==0.2) else 2500)
        r={"purge":pname,"lags":p,"prior":"flat" if lam is None else f"Minnesota {lam}"}
        for s,sn in [(0,"surprise"),(1,"news")]:
            for v,lab in [(MV,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","ffr")]:
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                for k in (0,1,2,4,8): r[f"{sn}_{lab}_h{k}"],r[f"{sn}_{lab}_lo_h{k}"],r[f"{sn}_{lab}_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
                r[f"{sn}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                if lab=="ineq": r[f"{sn}_ineq_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{sn}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{sn}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
        rows.append(r)
        if p==4 and lam==0.2: keep[pname]=(cols,irf)
        print(f"{pname:14s} p={p} {r['prior']:13s} NEWS ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} P>0 h0 {r['news_ineq_prob_pos_h0']:.2f} cum {r['news_ineq_prob_pos_cum_0_4']:.2f} qtrs>0 {r['news_ineq_qtrs_above']} | C falls {1-r['news_c_prob_pos_cum_0_4']:.2f} Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | SURPRISE ineq h0 {r['surprise_ineq_h0']:+.2f} h1 {r['surprise_ineq_h1']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} qtrs<0 {r['surprise_ineq_qtrs_below']}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Baseline_purged_9010.csv',index=False)
for pname,tag in [("static purge","static"),("dynamic purge","dynamic")]:
    cols,irf=keep[pname]
    fig,ax=plt.subplots(2,5,figsize=(17,6.4))
    for r_,(s,name) in enumerate([(0,"Surprise shock"),(1,"News shock")]):
        for c,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS",MV]): panel(ax[r_,c],irf[:,:,cols.index(v),s],LAB[v])
        ax[r_,0].text(0,1.05,f"{name} ({pname})",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=14,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Baseline_purged_9010_{tag}.png',dpi=140); plt.close(fig)
