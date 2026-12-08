"""
ascari_replication_news_variants.py
Same Ramey-type VAR as ascari_replication.py (fixed block: news, government spending, GDP, T-bill rate, tax rate; one rotating
variable; 4 lags; quadratic trend; 1981Q4-2008Q4; flat prior), for every candidate news variable in the Ascari et al. file:
F14, F13, F12, n13, n12, the cumulated revisions n13cum and n12cum, the Ramey SPF forecast-error shock spfshock1, and f4dep.
Also without the quadratic trend, and with 2 lags. Rotating variables: consumption (ND + S), inequality (s.d.).
Output: Tables/Table_Ascari_Replication_News_Variants.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('ascari_replication.py').read(); exec(s[s.index("import warnings"):s.index("rows=[]\ndef rec")])
for c in ["F13","F12","n12","n13cum","n12cum","spfshock1","f4dep"]: m[c]=400*m[c]
def bvar2(y,p,trend,draws=2000):
    T,n=y.shape; tr=np.arange(1,T-p+1)/100.0; det=[np.ones((T-p,1))]+([tr[:,None],tr[:,None]**2] if trend else [])
    X=np.hstack([y[p-l:T-l] for l in range(1,p+1)]+det); Y=y[p:]; k=X.shape[1]; XtXi=np.linalg.inv(X.T@X); B=XtXi@X.T@Y; S=(Y-X@B).T@(Y-X@B); Lx=np.linalg.cholesky((XtXi+XtXi.T)/2); out=np.empty((draws,HOR,n,n))
    for i in range(draws):
        Sig=invwishart.rvs(df=T-p-k,scale=S,random_state=rng); Ls=np.linalg.cholesky((Sig+Sig.T)/2); PI=B+Lx@rng.standard_normal((k,n))@Ls.T
        A=np.zeros((n*p,n*p)); A[:n]=PI[:n*p].T; A[n:,:-n]=np.eye(n*(p-1)); M=np.eye(n*p)
        for h in range(HOR): out[i,h]=M[:n,:n]@Ls; M=M@A
    return out
rows=[]
for news in ["F14","F13","F12","n13","n12","n13cum","n12cum","spfshock1","f4dep"]:
    for order in ("FG","R"):
        for p,trend in [(4,True),(4,False),(2,True)]:
            fixed=["lrgov",news,"lrgdp","tb3","amtbr"] if order=="FG" else [news,"lrgov","lrgdp","tb3","amtbr"]; r={"news":news,"ordering":order,"lags":p,"quadratic_trend":trend}
            for x,l in [("lrcndsv","c"),("C_SD_LNCONS_SA","ineq")]:
                cols=fixed+[x]; irf=bvar2(m[cols].to_numpy(float),p,trend); sh=cols.index(news)
                for v,ll in ([(x,l)]+([("lrgdp","y"),("lrgov","g")] if l=="c" else [])):
                    z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[16,50,84],axis=0)
                    for kk in (0,2,4,8): r[f"{ll}_h{kk}"],r[f"{ll}_lo_h{kk}"],r[f"{ll}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{ll}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{ll}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{ll}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
            rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Ascari_Replication_News_Variants.csv',index=False)
            print(f"{news:9s} {order:2s} p={p} trend={int(trend)} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] P<0 {r['c_prob_neg_h0']:.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f} falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} h4 {r['y_h4']:+.2f}[{r['y_lo_h4']:+.2f},{r['y_hi_h4']:+.2f}] | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h2 {r['ineq_h2']:+.2f} P+ {r['ineq_prob_pos_cum_0_4']:.2f}",flush=True)
