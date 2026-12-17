# Diagnostic: the two-step purge of F(1,4) on the level of the SPF GDP forecast over-corrects relative to the
# innovation-based coefficient, so the resulting news shock lowers the GDP forecast on impact.
import numpy as np, pandas as pd
src=open('news_purged_consumption_measures.py').read()
exec(src.split("rows=[]\nfor sn in")[0])
rng=np.random.default_rng(5)
REST=["GDP","C_ndsv","SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S"]; mv="C_SD_LNCONS_SA"
X=np.column_stack([np.ones(len(d)),d.FY]); b=np.linalg.lstsq(X,d.F.to_numpy(),rcond=None)[0]; print("level regression F on FY: slope %.3f"%b[1])
cols=["FEDGOV","FY","F"]+REST+[mv]; y=d[cols].to_numpy(float); p=4; T=len(y)
Xv=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xv@np.linalg.lstsq(Xv,y[p:],rcond=None)[0]
uF=u[:,2]; Z=np.column_stack([u[:,0],u[:,1]]); c=np.linalg.lstsq(Z,uF,rcond=None)[0]
print("innovation regression u_F on u_G, u_FY (OLS VAR(4)): coef on u_FY %.3f, corr(u_F,u_FY)=%.2f"%(c[1],np.corrcoef(uF,u[:,1])[0,1]))
# variants: purge with innovation-consistent slope; and purged F with FY kept in the VAR (ordered after or before)
def run(tag,cols,s):
    irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,3000)
    out=[]
    for v in ["GDP","C_ndsv",mv]+(["FY"] if "FY" in cols else []):
        x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
        out.append(f"{v[:6]} h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h2 {q[1,2]:+.2f} h4 {q[1,4]:+.2f} P(cum<0) {(x[:,:5].sum(1)<0).mean():.2f}")
    print(f"{tag:46s}"," | ".join(out),flush=True)
run("two-step purge (baseline candidate)",["FEDGOV","F_p"]+REST+[mv],1)
run("two-step purge, GDP forecast also in VAR after F",["FEDGOV","F_p","FY"]+REST+[mv],1)
run("two-step purge, GDP forecast in VAR before F",["FEDGOV","FY","F_p"]+REST+[mv],2)
run("one-step: FY then F",["FEDGOV","FY","F"]+REST+[mv],2)
for bb in (0.25,0.5,0.75,1.0):
    d["F_b"]=d.F-bb*b[1]*d.FY; run(f"F minus {bb:.2f} x slope x FY",["FEDGOV","F_b"]+REST+[mv],1)
