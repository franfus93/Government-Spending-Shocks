"""
glp_prior.py
Hierarchical prior of Giannone, Lenza and Primiceri (2015, REStat).
  - Normal-inverse-Wishart prior: Sigma ~ IW(diag(psi), n+2); beta | Sigma ~ N(b, Sigma (x) Omega)
  - Minnesota tightness lambda, lag decay 2; sum-of-coefficients prior (mu); dummy-initial-observation prior (delta)
  - Gamma hyperpriors: lambda mode 0.2 (s.d. 0.4), mu mode 1 (s.d. 1), delta mode 1 (s.d. 1)
  - psi fixed at AR(1) residual variances; hyperparameters set at the posterior mode (marginal likelihood
    times hyperprior), then beta and Sigma drawn conditional on them
  - prior mean: random walk for persistent series (AR(1) coefficient >= 0.9), white noise otherwise
  - for the series treated as stationary, the sum-of-coefficients dummies have a zero left-hand side
Explosive draws are kept, as in the original method (the sum-of-coefficients prior favours unit roots, so a
stability filter would discard most draws); the share of explosive draws is reported.
"""
import numpy as np
from scipy.special import gammaln
from scipy.optimize import minimize
from scipy.stats import invwishart
HOR_GLP=17
def _gamma_par(mode,sd):
    k=(2+mode**2/sd**2+np.sqrt((4+mode**2/sd**2)*mode**2/sd**2))/2; return k,np.sqrt(sd**2/k)
def _lgam_n(n,a): return n*(n-1)/4*np.log(np.pi)+sum(gammaln(a-(j)/2) for j in range(n))
def _ar1(x):
    x=x-x.mean(); return float(x[1:]@x[:-1]/(x[:-1]@x[:-1]))
def glp_setup(y,p,variant="stationary flagged"):
    """variant: 'stationary flagged' (GLP code with pos), 'all random walk' (GLP baseline for data in levels),
    'stationary demeaned' (as flagged, with the stationary series demeaned so their dummies carry little weight)."""
    y=y.copy(); T,n=y.shape
    flag=np.array([_ar1(y[:,i])<0.9 for i in range(n)])
    if variant=="stationary demeaned": y[:,flag]=y[:,flag]-y[:,flag].mean(axis=0)
    psi=np.empty(n)
    for i in range(n):
        Z=np.column_stack([np.ones(T-1),y[:-1,i]]); e=y[1:,i]-Z@np.linalg.lstsq(Z,y[1:,i],rcond=None)[0]; psi[i]=e@e/(len(e)-2)
    delta=np.ones(n) if variant=="all random walk" else np.where(flag,0.0,1.0)
    Y=y[p:]; X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); k=1+n*p
    b=np.zeros((k,n)); b[1:1+n,:]=np.diag(delta); y0=y[:p].mean(axis=0)
    return dict(Y=Y,X=X,psi=psi,b=b,y0=y0,n=n,p=p,k=k,delta=delta)
def _dummies(S,mu,dl):
    n,p,k,y0=S["n"],S["p"],S["k"],S["y0"]
    Ys=np.diag(y0*S["delta"])/mu; Xs=np.hstack([np.zeros((n,1))]+[np.diag(y0)/mu]*p)        # sum of coefficients; left side zero for stationary series, as in the GLP code
    Yd=(y0/dl)[None,:]; Xd=np.hstack([[[1/dl]]]+[(y0/dl)[None,:]]*p)                         # dummy initial observation
    return np.vstack([Ys,Yd]),np.vstack([Xs,Xd])
def _logml(Y,X,S,lam,alpha=2.0):
    n,p,k,psi,b=S["n"],S["p"],S["k"],S["psi"],S["b"]; T=len(Y); d=n+2
    om=np.empty(k); om[0]=1e6
    for l in range(1,p+1): om[1+(l-1)*n:1+l*n]=lam**2/(l**alpha)/psi
    Oi=np.diag(1/om); A=X.T@X+Oi; Bh=np.linalg.solve(A,X.T@Y+Oi@b); e=Y-X@Bh
    Sm=np.diag(psi)+e.T@e+(Bh-b).T@Oi@(Bh-b)
    ld=lambda M: np.linalg.slogdet(M)[1]
    ml=-n*T/2*np.log(np.pi)+_lgam_n(n,(T+d)/2)-_lgam_n(n,d/2)-n/2*np.sum(np.log(om))+d/2*np.sum(np.log(psi))-n/2*ld(A)-(T+d)/2*ld(Sm)
    return ml,Bh,A,Sm,d
def glp_logpost(theta,S):
    lam,mu,dl=np.exp(theta); Yd,Xd=_dummies(S,mu,dl)
    full=_logml(np.vstack([S["Y"],Yd]),np.vstack([S["X"],Xd]),S,lam)[0]; dum=_logml(Yd,Xd,S,lam)[0]
    lp=0
    for v,(m,s) in zip((lam,mu,dl),((0.2,0.4),(1,1),(1,1))):
        kk,th=_gamma_par(m,s); lp+=(kk-1)*np.log(v)-v/th-kk*np.log(th)-gammaln(kk)
    return full-dum+lp
def glp_irf(y,p,draws,rng,hor=HOR_GLP,discard_explosive=False,variant="stationary flagged"):
    """Returns Cholesky IRFs (draws, hor, n, n), hyperparameters at the mode, and the log posterior there."""
    S=glp_setup(y,p,variant); n,k=S["n"],S["k"]
    best=None
    for x0 in ([np.log(0.2),0.0,0.0],[np.log(0.1),np.log(2),np.log(2)],[np.log(0.5),np.log(0.5),np.log(0.5)]):
        r=minimize(lambda th:-glp_logpost(th,S),x0,method="L-BFGS-B",bounds=[(np.log(1e-3),np.log(5)),(np.log(1e-2),np.log(50)),(np.log(1e-2),np.log(50))])
        if best is None or r.fun<best.fun: best=r
    lam,mu,dl=np.exp(best.x); Yd,Xd=_dummies(S,mu,dl)
    Yf,Xf=np.vstack([S["Y"],Yd]),np.vstack([S["X"],Xd]); _,Bh,A,Sm,d=_logml(Yf,Xf,S,lam)
    Ai=np.linalg.inv(A); Ai=(Ai+Ai.T)/2; La=np.linalg.cholesky(Ai); df=len(Yf)+d
    out=np.empty((draws,hor,n,n)); i=tries=nex=0
    while i<draws:
        tries+=1
        if tries>80*draws: return None,dict(lam=lam,mu=mu,delta=dl,discarded=np.nan),-best.fun
        Sig=invwishart.rvs(df=df,scale=Sm,random_state=rng); Ls=np.linalg.cholesky(Sig); PI=Bh+La@rng.standard_normal((k,n))@Ls.T
        C=np.zeros((n*p,n*p)); C[:n]=PI[1:].T; C[n:,:-n]=np.eye(n*(p-1))
        ex=np.max(np.abs(np.linalg.eigvals(C)))>=1; nex+=ex
        if ex and discard_explosive: continue
        M=np.eye(n*p)
        for h in range(hor): out[i,h]=M[:n,:n]@Ls; M=M@C
        i+=1
    return out,dict(lam=lam,mu=mu,delta=dl,discarded=nex/tries),-best.fun
