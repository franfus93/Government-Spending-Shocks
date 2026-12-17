"""
news_purged_minnesota.py
Purged-news specifications estimated with a Minnesota prior (Normal-inverse-Wishart,
implemented with dummy observations as in Banbura, Giannone and Reichlin, 2010).
Prior mean: random walk for persistent series (AR(1) coefficient >= 0.9), white noise
otherwise. Overall tightness lambda in {0.1, 0.2, 0.5}; lag decay 1/l; diffuse intercept.
4 lags, 1981Q4-2019Q4. Output: Tables/Table_News_Purged_Minnesota.csv
"""
import io, contextlib
import numpy as np, pandas as pd
from scipy.stats import invwishart
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(5656)
src=open("test_macro_orthogonality.py").read(); a,b=src.index("def prepare_missing"),src.index("# ── 3.")
with contextlib.redirect_stdout(io.StringIO()):
    ns={"np":np,"pd":pd,"DATA_DIR":"Data"}; exec(src[a:b],ns)
fac=ns["factor"]; PCS=[f"PC{k}" for k in range(1,6)]
for k in range(5): d[PCS[k]]=fac[:,k]
d["F_p"],_=purge(d.F.to_numpy(),np.column_stack([d.FY]))
d["C5010x"]=100*d.C_5010_LNCONS_SA

def ar1(x):
    x=x-x.mean(); return float(x[1:]@x[:-1]/(x[:-1]@x[:-1]))

def _root(XtXi,Xs):
    """Square root of inv(X'X); falls back to a QR-based root when X'X is too ill-conditioned for Cholesky."""
    try: return np.linalg.cholesky((XtXi+XtXi.T)/2)
    except np.linalg.LinAlgError: return np.linalg.inv(np.linalg.qr(Xs,mode='r'))

def minnesota_irf(y,p,lam,draws,eps=1e-4):
    T,n=y.shape
    delta=np.array([1.0 if ar1(y[:,i])>=0.9 else 0.0 for i in range(n)])
    sig=np.empty(n)
    for i in range(n):                                   # AR(p) residual s.d.
        Xi=np.column_stack([np.ones(T-p)]+[y[p-l:T-l,i] for l in range(1,p+1)])
        e=y[p:,i]-Xi@np.linalg.lstsq(Xi,y[p:,i],rcond=None)[0]; sig[i]=e.std(ddof=p+1)
    Y=y[p:]; X=np.hstack([y[p-l:T-l] for l in range(1,p+1)]+[np.ones((T-p,1))]); k=n*p+1
    if lam is not None:
        Yd=np.vstack([np.diag(delta*sig)/lam,np.zeros((n*(p-1),n)),np.diag(sig),np.zeros((1,n))])
        Xd=np.vstack([np.hstack([np.kron(np.diag(np.arange(1,p+1)),np.diag(sig))/lam,np.zeros((n*p,1))]),
                      np.zeros((n,k)),np.hstack([np.zeros((1,n*p)),[[eps]]])])
        Ys,Xs=np.vstack([Y,Yd]),np.vstack([X,Xd]); df=len(Ys)-k+2
    else:
        Ys,Xs=Y,X; df=T-p-n*p-1
    XtXi=np.linalg.inv(Xs.T@Xs); B=XtXi@Xs.T@Ys; S=(Ys-Xs@B).T@(Ys-Xs@B); Lx=_root(XtXi,Xs)
    out=np.empty((draws,HOR,n,n)); i=tries=0
    while i<draws:
        tries+=1
        if tries>50*draws: return None,delta
        Sig=invwishart.rvs(df=df,scale=S,random_state=rng)
        try: Ls=np.linalg.cholesky((Sig+Sig.T)/2)
        except np.linalg.LinAlgError: continue
        PI=B+Lx@rng.standard_normal((k,n))@Ls.T
        A=np.zeros((n*p,n*p)); A[:n]=PI[:n*p].T; A[n:,:-n]=np.eye(n*(p-1))
        if np.max(np.abs(np.linalg.eigvals(A)))>=1: continue
        M=np.eye(n*p)
        for hh in range(HOR): out[i,hh]=M[:n,:n]@Ls; M=M@A
        i+=1
    return out,delta

MEAS={"standard deviation":"C_SD_LNCONS_SA","Gini":"GINI","50-10 gap":"C5010x"}
def system(name,news,mv):
    if name=="medium VAR (11)": return ["FEDGOV",news]+MACRO+[mv]
    if name=="FAVAR with consumption": return ["FEDGOV",news,"GDP","CONS","SUR","x10YBOND",mv]+PCS
    if name=="FAVAR, paper": return ["FEDGOV",news,"GDP","SUR","x10YBOND",mv]+PCS
rows=[]; keep={}
for sn in ["medium VAR (11)","FAVAR with consumption","FAVAR, paper"]:
    for nl,nv in [("F(1,4) purged","F_p"),("n(1,4)","N")]:
        for mn,mv in MEAS.items():
            for lam in (None,0.5,0.2,0.1):
                cols=system(sn,nv,mv); irf,delta=minnesota_irf(d[cols].to_numpy(float),4,lam,3000)
                row={"system":sn,"news":nl,"inequality":mn,"lambda":"flat" if lam is None else lam}
                x=irf[:,:,cols.index(mv),1]; q=np.percentile(x,[16,50,84],axis=0)
                for kk in (0,1,2,3,4): row[f"ineq_h{kk}"],row[f"ineq_lo_h{kk}"],row[f"ineq_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                row["ineq_prob_pos_h0"]=(x[:,0]>0).mean(); row["ineq_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                row["ineq_quarters_band_above_0"]=int((q[0,:9]>0).sum())
                row["surprise_ineq_prob_neg_cum_0_4"]=(irf[:,:5,cols.index(mv),0].sum(1)<0).mean()
                for v,lab in [("GDP","y"),("FEDGOV","g")]+([("CONS","c")] if "CONS" in cols else []):
                    z=irf[:,:,cols.index(v),1]; zq=np.percentile(z,[16,50,84],axis=0)
                    for kk in (0,2,4,8): row[f"{lab}_h{kk}"],row[f"{lab}_lo_h{kk}"],row[f"{lab}_hi_h{kk}"]=zq[1,kk],zq[0,kk],zq[2,kk]
                    row[f"{lab}_prob_neg_cum_0_4"]=(z[:,:5].sum(1)<0).mean(); row[f"{lab}_prob_neg_cum_0_8"]=(z[:,:9].sum(1)<0).mean()
                rows.append(row)
                if lam==0.2 and nv=="F_p" and sn!="FAVAR, paper" and mn in ("standard deviation","50-10 gap"): keep[(sn,mn)]=(cols,irf,mv)
                print(f"{sn:23s} {nl:14s} {mn:18s} lam={row['lambda']!s:4s} ineq h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h1 {q[1,1]:+.2f} h2 {q[1,2]:+.2f} P>0 h0 {row['ineq_prob_pos_h0']:.2f} cum {row['ineq_prob_pos_cum_0_4']:.2f} qtrs {row['ineq_quarters_band_above_0']} | surprise falls {row['surprise_ineq_prob_neg_cum_0_4']:.2f} | "
                      +(f"C h2 {row['c_h2']:+.2f} h4 {row['c_h4']:+.2f} P(C<0) {row['c_prob_neg_cum_0_4']:.2f}/{row['c_prob_neg_cum_0_8']:.2f} | " if "CONS" in cols else "")+f"P(Y<0) {row['y_prob_neg_cum_0_4']:.2f} | G h4 {row['g_h4']:+.2f} P(G>0) {1-row['g_prob_neg_cum_0_8']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_Minnesota.csv',index=False)
h=np.arange(HOR); LAB={"FEDGOV":"Government Spending","GDP":"Real GDP","CONS":"Aggregate Consumption","x10YBOND":"Bond Yield"}
fig,ax=plt.subplots(len(keep),5,figsize=(17,3.1*len(keep)))
for r,((sn,mn),(cols,irf,mv)) in enumerate(keep.items()):
    for c,v in enumerate(["FEDGOV","GDP","CONS","x10YBOND",mv]):
        qq=np.percentile(irf[:,:,cols.index(v),1],[5,16,50,84,95],axis=0); a_=ax[r,c]
        a_.fill_between(h,qq[0],qq[4],color=(0,0,1),alpha=0.10,linewidth=0); a_.fill_between(h,qq[1],qq[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
        a_.plot(h,qq[2],'k-.',lw=1.5); a_.axhline(0,color='r',lw=1); a_.set_xlim(0,HOR-1)
        a_.set_xlabel(LAB.get(v,"Inequality: "+mn),fontsize=12); a_.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
    ax[r,0].set_title(f"{sn}, Minnesota prior ($\\lambda=0.2$), purged $F_t(1,4)$",loc='left',fontsize=13,fontweight='bold')
fig.tight_layout(); fig.savefig('Figures/IRF_news_purged_Minnesota.png',dpi=140)
