# IRFs: FAVAR with F(1,4) (SPF mean) purged statically (OLS residual, before entering the VAR) of
#   (a) the SPF GDP growth revision for quarters t+1..t+3, and
#   (b) the level of the SPF four-quarter GDP growth forecast (the earlier "static purge", F_p).
# Order: spending, purged F(1,4), GDP, consumption ND+S, surplus, bond yield, inequality, PC1-PC4.
# Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws. Output also Tables/Table_FAVAR_Static_Purge.csv
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])
X=np.column_stack([np.ones(len(d)),d.nYq13]); b=np.linalg.lstsq(X,d.F,rcond=None)[0]; d["F_rev"]=d.F-X@b
print("slope of F on GDP growth revision %.2f, R2 %.3f | corr(F_rev,F) %.2f corr(F_p,F) %.2f"%(b[1],1-d.F_rev.var()/d.F.var(),d.F_rev.corr(d.F),d.F_p.corr(d.F)))
rng=np.random.default_rng(282828); title,rest,pcs=MODELS["B_FAVAR"]; rows=[]
for tag,nv,lab in (("revision","F_rev","F(1,4) purged of the GDP growth revision"),("level","F_p","F(1,4) purged of the GDP growth forecast (level)")):
    store={}
    for mn,mv in MEAS3.items():
        cols=["FEDGOV",nv]+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,5000); store[mn]=(cols,irf,mv)
        for sname,sv in (("news",nv),("surprise","FEDGOV")):
            r={"purge":tag,"shock":sname,"inequality":mn}
            for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate")]:
                z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
            rows.append(r)
            print(f"{tag:8s} {sname:8s} {mn[:5]:5s} ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h2 {r['ineq_h2']:+.2f} h4 {r['ineq_h4']:+.2f}[{r['ineq_lo_h4']:+.2f},{r['ineq_hi_h4']:+.2f}] P(cum04>0) {r['ineq_prob_pos_cum_0_4']:.2f} | C h0 {r['c_h0']:+.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h4 {r['y_h4']:+.2f} h8 {r['y_h8']:+.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} | rate P>0 {r['rate_prob_pos_cum_0_4']:.2f}",flush=True)
    for sname,sv in (("news",nv),("surprise","FEDGOV")):
        fig,ax=plt.subplots(3,5,figsize=(17,9.2))
        for r_,mn in enumerate(MEAS3):
            cols,irf,mv=store[mn]; s=cols.index(sv)
            for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
            panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
            ax[r_,0].text(0,1.05,f"FAVAR, {lab}: {sname} shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
        fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_static_purge_{tag}_{sname}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Static_Purge.csv',index=False)
