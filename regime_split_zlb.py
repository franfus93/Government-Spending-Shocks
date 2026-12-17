"""
regime_split_zlb.py
Does the response to spending news depend on the monetary regime? Local projections of each outcome
on an identified shock and its interaction with a zero-lower-bound indicator (2009Q1-2015Q4).
Shocks are the OLS residual-based structural shocks of the large-scale VAR (4 lags):
  F3: three-shock VAR, ordering spending / GDP forecast / F(1,4)
  n3: three-shock VAR, ordering spending / GDP forecast revision / n(1,4)
  Fp: two-shock VAR with the statically purged F(1,4)
LP: y(t+h) - y(t-1) = a + b*shock(t) + c*shock(t)*ZLB(t) + d*ZLB(t) + 4 lags of dy, dG, dGDP + e.
Newey-West standard errors. Output: Tables/Table_Regime_Split_ZLB.csv and figures.
"""
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
REST_L=MODELS["C_large"][1]; p=4
d["ZLB"]=((d.TIME>="2009-03-01")&(d.TIME<="2015-12-01")).astype(float)
print("ZLB quarters:",int(d.ZLB.sum()),"of",len(d),"| mean fed funds in ZLB %.2f"%d.loc[d.ZLB==1,"FED_FUNDS"].mean())
def shocks(cols):
    y=d[cols].to_numpy(float); T=len(y)
    X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
    return np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T
SPEC={"F3":(["FEDGOV","FY","F"]+REST_L+["C_SD_LNCONS_SA"],{"surprise":0,"news":2}),
      "n3":(["FEDGOV","nY","N"]+REST_L+["C_SD_LNCONS_SA"],{"surprise":0,"news":2}),
      "Fp":(["FEDGOV","F_p"]+REST_L+["C_SD_LNCONS_SA"],{"surprise":0,"news":1})}
OUT={"Inequality (s.d.)":"C_SD_LNCONS_SA","Inequality (90-10)":"C_9010_LNCONS_SA","Inequality (Gini)":"GINI","Consumption (ND + S)":"C_ndsv","Real GDP":"GDP",
     "Government spending":"FEDGOV","Bond yield":"x10YBOND","Shadow rate":"SHADOW_RATE"}
def nw(X,u,L):
    Xu=X*u[:,None]; S=Xu.T@Xu
    for l in range(1,L+1):
        G=Xu[l:].T@Xu[:-l]; S+=(1-l/(L+1))*(G+G.T)
    Xi=np.linalg.inv(X.T@X); return Xi@S@Xi
H=13; rows=[]; store={}
for sk,(cols,sh) in SPEC.items():
    eta=shocks(cols); Z=d.ZLB.to_numpy()[p:]; T=len(eta)
    for shock,si in sh.items():
        e=eta[:,si]
        for on,ov in OUT.items():
            yv=d[ov].to_numpy(float)[p:]; yfull=d[ov].to_numpy(float)
            dy=np.diff(yfull); dG=np.diff(d.FEDGOV.to_numpy(float)); dY=np.diff(d.GDP.to_numpy(float))
            # index t in eta corresponds to full index t+p; controls: lags 1..4 of differences
            series=[dy]+[x for x,nm in ((dG,"FEDGOV"),(dY,"GDP")) if nm!=ov]
            ctrl=np.column_stack([np.array([x[t+p-1-l] for t in range(T)]) for x in series for l in range(1,5)])
            base=np.array([yfull[t+p-1] for t in range(T)])
            def reg(dep,L):
                n_=len(dep); X=np.column_stack([np.ones(n_),e[:n_],e[:n_]*Z[:n_],Z[:n_],ctrl[:n_]]); b=np.linalg.lstsq(X,dep,rcond=None)[0]; V=nw(X,dep-X@b,L)
                bn,sn=b[1],np.sqrt(V[1,1]); bz=b[1]+b[2]; sz=np.sqrt(V[1,1]+V[2,2]+2*V[1,2]); return bn,sn,bz,sz,b[2],np.sqrt(V[2,2])
            path=[]
            for h in range(H):
                dep=np.array([yfull[t+p+h] for t in range(T-h)])-base[:T-h]; path.append(reg(dep,h+1))
            path=np.array(path); store[(sk,shock,on)]=path
            dep=np.array([yfull[t+p:t+p+5].mean() for t in range(T-4)])-base[:T-4]; bn,sn,bz,sz,c,sc=reg(dep,5)
            r={"shock_source":sk,"shock":shock,"outcome":on,"avg0_4_normal":bn,"se_normal":sn,"avg0_4_zlb":bz,"se_zlb":sz,"difference":c,"se_difference":sc,"t_difference":c/sc}
            for h in (0,1,2,4,8,12): r[f"normal_h{h}"],r[f"zlb_h{h}"],r[f"t_diff_h{h}"]=path[h,0],path[h,2],path[h,4]/path[h,5]
            rows.append(r)
            if shock=="news" or on.startswith("Inequality"):
                print(f"{sk} {shock:8s} {on:22s} avg 0-4: normal {bn:+.3f} (t {bn/sn:+.1f}) | ZLB {bz:+.3f} (t {bz/sz:+.1f}) | difference {c:+.3f} (t {c/sc:+.1f}) | h0 normal {path[0,0]:+.2f} ZLB {path[0,2]:+.2f} (t diff {path[0,4]/path[0,5]:+.1f})",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_Regime_Split_ZLB.csv',index=False)
hh=np.arange(H)
for sk in SPEC:
    for shock in ("news","surprise"):
        show=["Government spending","Shadow rate","Real GDP","Consumption (ND + S)","Inequality (s.d.)","Inequality (90-10)","Inequality (Gini)","Bond yield"]
        fig,ax=plt.subplots(2,4,figsize=(17,6.6)); ax=ax.ravel()
        for i,on in enumerate(show):
            pa=store[(sk,shock,on)]; a=ax[i]
            a.fill_between(hh,pa[:,0]-pa[:,1],pa[:,0]+pa[:,1],color=(0,0,1),alpha=0.18,linewidth=0); a.plot(hh,pa[:,0],'-',color=(0,0,0.7),lw=1.8,label="Outside the lower bound")
            a.fill_between(hh,pa[:,2]-pa[:,3],pa[:,2]+pa[:,3],color=(0.85,0.33,0.1),alpha=0.18,linewidth=0); a.plot(hh,pa[:,2],'--',color=(0.85,0.33,0.1),lw=1.8,label="At the lower bound (2009Q1-2015Q4)")
            a.axhline(0,color='k',lw=0.8); a.set_xlim(0,H-1); a.set_xlabel(on,fontsize=12); a.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
        ax[0].legend(fontsize=9,frameon=False,loc='best'); fig.suptitle(f"{shock.capitalize()} shock by monetary regime (shock source {sk}); bands are one standard error",x=0.01,ha='left',fontsize=13,fontweight='bold')
        fig.tight_layout(); fig.savefig(f'Figures/Regime_split_ZLB_{sk}_{shock}.png',dpi=130); plt.close(fig)
