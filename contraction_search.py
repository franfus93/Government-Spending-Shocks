"""
contraction_search.py
Further identifications of the spending news shock, all leaving consumption, output and inequality unrestricted.
  S. Sample: recursive in-VAR identification on pre-lower-bound samples.
  M. Maximum-share: the shock with no impact on spending that explains most of spending's forecast error variance.
  N. Narrative sign restrictions: news shock negative in 1986Q1 and 1989Q4, positive in 2001Q4 and 2009Q1,
     and the SPF news variable rises on impact.
  Z. Zero and sign restrictions: no impact on spending, SPF news variable rises on impact, spending higher at
     quarters 4-8, interest rate higher at quarters 1-4.
Each in the three models, with F(1,4) and n(1,4), with the news shock either free to load on macro news
("after G") or also orthogonal to the SPF GDP forecast innovation ("after G and GDP forecast").
Nondurables + services, standard deviation of consumption, 4 lags, Minnesota prior (lambda = 0.2).
Output: Tables/Table_Contraction_Search.csv
"""
import numpy as np, pandas as pd
from scipy.stats import invwishart
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(999111)
MV="C_SD_LNCONS_SA"; P=4; LAM=0.2
def draws(y,ndraw):
    """Posterior draws: Cholesky IRFs (ndraw, HOR, n, n) and Cholesky shocks (ndraw, T-P, n)."""
    T,n=y.shape
    delta=np.array([1.0 if ar1(y[:,i])>=0.9 else 0.0 for i in range(n)]); sig=np.empty(n)
    for i in range(n):
        Xi=np.column_stack([np.ones(T-P)]+[y[P-l:T-l,i] for l in range(1,P+1)]); e=y[P:,i]-Xi@np.linalg.lstsq(Xi,y[P:,i],rcond=None)[0]; sig[i]=e.std(ddof=P+1)
    Y=y[P:]; X=np.hstack([y[P-l:T-l] for l in range(1,P+1)]+[np.ones((T-P,1))]); k=n*P+1
    Yd=np.vstack([np.diag(delta*sig)/LAM,np.zeros((n*(P-1),n)),np.diag(sig),np.zeros((1,n))])
    Xd=np.vstack([np.hstack([np.kron(np.diag(np.arange(1,P+1)),np.diag(sig))/LAM,np.zeros((n*P,1))]),np.zeros((n,k)),np.hstack([np.zeros((1,n*P)),[[1e-4]]])])
    Ys,Xs=np.vstack([Y,Yd]),np.vstack([X,Xd]); df=len(Ys)-k+2
    XtXi=np.linalg.inv(Xs.T@Xs); B=XtXi@Xs.T@Ys; S=(Ys-Xs@B).T@(Ys-Xs@B); Lx=np.linalg.cholesky(XtXi)
    irf=np.empty((ndraw,HOR,n,n)); sh=np.empty((ndraw,T-P,n)); i=tries=0
    while i<ndraw:
        tries+=1
        if tries>60*ndraw: return None,None
        Sig=invwishart.rvs(df=df,scale=S,random_state=rng); Ls=np.linalg.cholesky(Sig); PI=B+Lx@rng.standard_normal((k,n))@Ls.T
        A=np.zeros((n*P,n*P)); A[:n]=PI[:n*P].T; A[n:,:-n]=np.eye(n*(P-1))
        if np.max(np.abs(np.linalg.eigvals(A)))>=1: continue
        M=np.eye(n*P)
        for hh in range(HOR): irf[i,hh]=M[:n,:n]@Ls; M=M@A
        sh[i]=np.linalg.solve(Ls,(Y-X@PI).T).T; i+=1
    return irf,sh
rows=[]
def record(tag,title,news,orth,sample,resp,extra):
    """resp: (ndraws_kept, HOR, n) responses to the news shock; cols global."""
    r={"device":tag,"model":title,"news_variable":news,"orthogonal_to":orth,"sample":sample,"kept":len(resp)}; r.update(extra)
    if len(resp)>=100:
        for v,lab in [("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(MV,"ineq"),(RATE,"rate"),(NV,"newsvar")]:
            x=resp[:,:,cols.index(v)]; q=np.percentile(x,[16,50,84],axis=0)
            for kk in (0,1,2,4,8): r[f"{lab}_h{kk}"],r[f"{lab}_lo_h{kk}"],r[f"{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
        print(f"{tag:2s} {title[:5]:5s} {news:1s} {orth:22s} {sample:13s} kept {len(resp):6d} | C h0 {r['c_h0']:+.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f} falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y falls {1-r['y_prob_pos_cum_0_4']:.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] rises {r['ineq_prob_pos_cum_0_4']:.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} rises {r['g_prob_pos_cum_0_8']:.2f} | rate rises {r['rate_prob_pos_cum_0_4']:.2f} | newsvar h0 {r['newsvar_h0']:+.2f}"+"".join(f" | {a} {b:.2f}" for a,b in extra.items()),flush=True)
    else: print(f"{tag} {title[:5]} {news} {orth} {sample} kept {len(resp)} (too few)",flush=True)
    rows.append(r)
DATES={"1986-03-01":-1,"1989-12-01":-1,"2001-12-01":1,"2009-03-01":1}
SAMPLES={"1981Q4-2019Q4":("1981-12-01","2019-12-01"),"1981Q4-2008Q3":("1981-12-01","2008-09-01"),"1984Q1-2008Q3":("1984-03-01","2008-09-01")}
for key,(title,rest,pcs) in MODELS.items():
    for NV,MACRO in [("F","FY"),("N","nY")]:
        for orth,head in [("after G",["FEDGOV",NV]),("after G and GDP forecast",["FEDGOV",MACRO,NV])]:
            cols=head+rest+[MV]+pcs; RATE="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"; k0=len(head)-1   # index of the news variable
            for sname,(a,b) in SAMPLES.items():
                df=d[(d.TIME>=a)&(d.TIME<=b)]; irf,sh=draws(df[cols].to_numpy(float),1500 if sname=="1981Q4-2019Q4" else 1000)
                if irf is None: rows.append({"device":"S","model":title,"news_variable":NV,"orthogonal_to":orth,"sample":sname,"kept":0}); print("S",title,NV,orth,sname,"no stable draws",flush=True); continue
                record("S",title,NV,orth,sname,irf[:,:,:,k0],{})
                if sname!="1981Q4-2019Q4": continue
                n=len(cols); m=n-k0                                   # shocks available for rotation: k0..n-1
                R=irf[:,:,:,k0:]                                       # (D, HOR, n, m)
                # M: maximum share of spending FEV over horizons 0..16
                g=R[:,:,0,:]; Smat=np.einsum("dhi,dhj->dij",g,g); w,V=np.linalg.eigh(Smat); q=V[:,:,-1]
                resp=np.einsum("dhvm,dm->dhv",R,q); sgn=np.sign(resp[:,8,0])[:,None,None]; resp=resp*sgn; q=q*sgn[:,:,0]
                share=w[:,-1]/np.einsum("dhv,dhv->d",irf[:,:,0,:],irf[:,:,0,:])
                record("M",title,NV,orth,sname,resp,{"share_of_G_FEV":float(np.median(share)),"loading_on_SPF_shock":float(np.median(np.abs(q[:,0])))})
                # random rotations for N and Z
                NR=200; Q=rng.standard_normal((len(irf),NR,m)); Q/=np.linalg.norm(Q,axis=2,keepdims=True)
                cand=np.einsum("dhvm,drm->drhv",R,Q); s0=np.sign(cand[:,:,0,k0])[:,:,None,None]; cand=cand*s0; Q=Q*s0[:,:,0,0][:,:,None]   # news variable rises on impact
                tix=[int(np.where(df.TIME.to_numpy()==np.datetime64(dt))[0][0])-P for dt in DATES]; sg=np.array(list(DATES.values()))
                es=np.einsum("dtm,drm->drt",sh[:,tix,k0:],Q)           # shock values at the four dates
                okN=(es*sg[None,None,:]>0).all(axis=2)
                record("N",title,NV,orth,sname,cand[okN],{"acceptance":float(okN.mean()),"loading_on_SPF_shock":float(np.median(np.abs(Q[okN][:,0]))) if okN.any() else np.nan})
                okZ=(cand[:,:,4:9,0]>0).all(axis=2)&(cand[:,:,1:5,cols.index(RATE)]>0).all(axis=2)
                if k0>=1: pass
                record("Z",title,NV,orth,sname,cand[okZ],{"acceptance":float(okZ.mean()),"loading_on_SPF_shock":float(np.median(np.abs(Q[okZ][:,0]))) if okZ.any() else np.nan})
                record("NZ",title,NV,orth,sname,cand[okN&okZ],{"acceptance":float((okN&okZ).mean()),"loading_on_SPF_shock":float(np.median(np.abs(Q[okN&okZ][:,0]))) if (okN&okZ).any() else np.nan})
            pd.DataFrame(rows).to_csv('Tables/Table_Contraction_Search.csv',index=False)
