"""
baseline_sufficient_favar.py
Informationally sufficient version of the small VAR, one inequality measure per model (three models).
Small VAR: government spending, purged F(1,4), GDP, consumption (nondurables + services), surplus,
bond yield, inequality. FRED-QD factors are added one at a time until neither shock is predicted by
lags of the remaining factors (Forni-Gambetti test, 10% level). 4 lags, Minnesota prior (lambda = 0.2).
"""
import numpy as np, pandas as pd
from scipy.stats import f as fdist
bsrc=open('baseline_purged.py').read()
exec(bsrc.split("# ---- baseline (two-step purge) for both inequality measures")[0])
exec(bsrc[bsrc.index("def dyn_purge"):bsrc.index("prow=[]")])
d["F_dyn4"],s4=dyn_purge(4); d["F_lvl_dyn"]=d.F-s4*d.FY
rng=np.random.default_rng(777000)
SMALL=["GDP","C_ndsv","SUR","x10YBOND"]; NPC=fac.shape[1]
for k in range(NPC): d[f"PC{k+1}"]=fac[:,k]
MEAS3={"standard deviation":"C_SD_LNCONS_SA","90-10 gap":"C_9010_LNCONS_SA","50-10 gap":"C5010x"}
def suff(cols,k,p=4):
    """p-values: surprise and news shocks on lags 1..j of each factor not in the VAR."""
    y=d[cols].to_numpy(float); T=len(y)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; out=[]
    for s,name in [(0,"surprise"),(1,"news")]:
        for pc in range(k,NPC):
            for j in range(1,5):
                Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                out.append({"shock":name,"PC":pc+1,"lags":f"1:{j}","p":1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1)})
    return pd.DataFrame(out)
rows=[]; srows=[]; keep={}
for pname,nv in [("static","F_p"),("dynamic","F_lvl_dyn")]:
    for mn,mv in MEAS3.items():
        chosen=None
        for k in range(0,6):
            cols=["FEDGOV",nv]+SMALL+[mv]+[f"PC{i+1}" for i in range(k)]
            t=suff(cols,k); rej=t[t.p<0.10]
            srows.append({"purge":pname,"inequality":mn,"factors":k,"tests":len(t),"rejections_10pct":len(rej),"min_p":t.p.min(),
                          "rejected":"; ".join(f"{r.shock} PC{r.PC} lags {r.lags} (p={r.p:.2f})" for r in rej.itertuples())})
            if chosen is None and len(rej)==0: chosen=k
        if chosen is None: chosen=5
        print(f"{pname:8s} {mn:18s} rejections by number of factors:"," ".join(f"k={x['factors']}:{x['rejections_10pct']}" for x in srows[-6:]),f"-> {chosen} factor(s)",flush=True)
        cols=["FEDGOV",nv]+SMALL+[mv]+[f"PC{i+1}" for i in range(chosen)]
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000)
        r={"purge":pname,"inequality":mn,"factors":chosen,"n":len(cols)}
        for s,tag in [(0,"surprise"),(1,"news")]:
            for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","bond")]:
                x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                for kk in (0,1,2,4,8): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                if lab=="ineq": r[f"{tag}_ineq_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_ineq_qtrs_above"]=int((q[0,:9]>0).sum()); r[f"{tag}_ineq_qtrs_below"]=int((q[2,:9]<0).sum())
        rows.append(r); keep[(pname,mn)]=(cols,irf,mv)
        print(f"   NEWS: ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h1 {r['news_ineq_h1']:+.2f} h2 {r['news_ineq_h2']:+.2f} h4 {r['news_ineq_h4']:+.2f} P>0 h0 {r['news_ineq_prob_pos_h0']:.2f} cum {r['news_ineq_prob_pos_cum_0_4']:.2f} q>0 {r['news_ineq_qtrs_above']} | C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} rises {r['news_g_prob_pos_cum_0_4']:.2f} | bond h2 {r['news_bond_h2']:+.2f}",flush=True)
        print(f"   SURPRISE: ineq h0 {r['surprise_ineq_h0']:+.2f} h1 {r['surprise_ineq_h1']:+.2f} h4 {r['surprise_ineq_h4']:+.2f}[{r['surprise_ineq_lo_h4']:+.2f},{r['surprise_ineq_hi_h4']:+.2f}] falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f} q<0 {r['surprise_ineq_qtrs_below']} | C h4 {r['surprise_c_h4']:+.2f} falls {1-r['surprise_c_prob_pos_cum_0_4']:.2f} | Y h0 {r['surprise_y_h0']:+.2f} h4 {r['surprise_y_h4']:+.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Baseline_sufficient_FAVAR.csv',index=False)
pd.DataFrame(srows).to_csv('Tables/Table_Baseline_sufficient_FAVAR_tests.csv',index=False)
for pname in ("static","dynamic"):
    fig,ax=plt.subplots(3,6,figsize=(20,9.2))
    for r_,mn in enumerate(MEAS3):
        cols,irf,mv=keep[(pname,mn)]
        panel(ax[r_,0],irf[:,:,0,1],"News: government spending"); panel(ax[r_,1],irf[:,:,cols.index("GDP"),1],"News: real GDP")
        panel(ax[r_,2],irf[:,:,cols.index("C_ndsv"),1],"News: consumption (ND + S)"); panel(ax[r_,3],irf[:,:,cols.index(mv),1],f"News: inequality ({mn})")
        panel(ax[r_,4],irf[:,:,cols.index("C_ndsv"),0],"Surprise: consumption (ND + S)"); panel(ax[r_,5],irf[:,:,cols.index(mv),0],f"Surprise: inequality ({mn})")
        ax[r_,0].text(0,1.05,f"Inequality = {mn} ({len(cols)-7} factor(s))",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Baseline_sufficient_FAVAR_{pname}.png',dpi=130); plt.close(fig)
