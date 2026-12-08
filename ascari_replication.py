"""
ascari_replication.py
Ramey (2011)-type VAR on the data set of Ascari, Beck-Friis, Florio and Gobbi (2023, JME; supplementary file
Data/1-s2.0-S0304393222001404-mmc2.xlsx), with consumption inequality added.
The specification is inferred from the structure of their data file (I could not open the paper from this session):
  fixed block : SPF news variable, log real per-capita government spending, log real per-capita GDP, 3-month T-bill rate,
                Barro-Redlick average marginal tax rate
  rotating    : one extra variable at a time (hours, consumption of nondurables + services, investment, real wage, ...)
  4 lags, constant and quadratic trend, 1981Q4-2008Q4, flat (Jeffreys) prior, 5,000 draws, no stability filter.
News variable: F14 (their F(1,4); identical to F in data.xlsx up to scale) or n13 (their revision; identical to N).
Two recursive orderings: (FG) spending first, news second, as in Forni and Gambetti (2016) and in our paper;
                         (R)  news first, as in Ramey (2011).
Inequality is added as a rotating variable (standard deviation, 90-10 gap, Gini from data.xlsx), and in a 7-variable VAR
together with consumption.
Output: Tables/Table_Ascari_Replication.csv, Figures/Ascari_replication_{F14,n13}_{FG,R}.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
from scipy.stats import invwishart
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
from matplotlib.ticker import FormatStrFormatter
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
HOR,P,DRAWS=17,4,5000; rng=np.random.default_rng(565656)
m=pd.read_excel("Data/1-s2.0-S0304393222001404-mmc2.xlsx").rename(columns={"Unnamed: 0":"q"})
m["TIME"]=pd.PeriodIndex(m.q.str.upper(),freq="Q").to_timestamp(how="end").normalize().map(lambda t: t.replace(day=1))
d0=pd.read_excel("Data/data.xlsx",sheet_name="Import"); d0=d0[d0.TIME.notna()].copy(); d0["TIME"]=pd.to_datetime(d0.TIME)
m=m.merge(d0[["TIME","F","N","C_SD_LNCONS_SA","C_9010_LNCONS_SA","GINI"]],on="TIME",how="left")
m=m[(m.TIME>="1981-12-01")&(m.TIME<="2008-12-01")].reset_index(drop=True)
print("sample",m.q.iloc[0],"to",m.q.iloc[-1],len(m),"quarters | corr(F14, F) %.3f, corr(n13, N) %.3f"%(m.F14.corr(m.F),m.n13.corr(m.N)))
for c in ["lrgov","lrgdp","ltothourses","lrcndsv","lrinvfx","lrwbus","lrcnd","lrcsv","lrcdur"]: m[c]=100*m[c]
m["F14"]=400*m.F14; m["n13"]=400*m.n13; m["amtbr"]=100*m.amtbr
LABEL={"F14":"News $F_t(1,4)$","n13":"News $n_t(1,3)$","lrgov":"Government spending","lrgdp":"Real GDP","tb3":"3-month T-bill rate","amtbr":"Tax rate","ltothourses":"Hours",
       "lrcndsv":"Consumption (ND + S)","lrinvfx":"Investment","lrwbus":"Real wage","lrcnd":"Nondurables","lrcsv":"Services","lrcdur":"Durables","rrate_qoq":"Real rate (ex post)","rrate_qoq_p1":"Real rate (ex ante)",
       "C_SD_LNCONS_SA":"Inequality (standard deviation)","C_9010_LNCONS_SA":"Inequality (90-10 gap)","GINI":"Inequality (Gini)"}
ROT=["ltothourses","lrcndsv","lrinvfx","lrwbus","lrcnd","lrcsv","lrcdur","rrate_qoq_p1","C_SD_LNCONS_SA","C_9010_LNCONS_SA","GINI"]
assert m[["F14","n13","lrgov","lrgdp","tb3","amtbr"]+ROT].notna().all().all(), m[ROT].isna().sum()
def bvar(y):
    T,n=y.shape; tr=np.arange(1,T-P+1)/100.0
    X=np.hstack([y[P-l:T-l] for l in range(1,P+1)]+[np.ones((T-P,1)),tr[:,None],tr[:,None]**2]); Y=y[P:]; k=X.shape[1]
    XtXi=np.linalg.inv(X.T@X); B=XtXi@X.T@Y; S=(Y-X@B).T@(Y-X@B); Lx=np.linalg.cholesky((XtXi+XtXi.T)/2); out=np.empty((DRAWS,HOR,n,n)); expl=0
    for i in range(DRAWS):
        Sig=invwishart.rvs(df=T-P-k,scale=S,random_state=rng); Ls=np.linalg.cholesky((Sig+Sig.T)/2); PI=B+Lx@rng.standard_normal((k,n))@Ls.T
        A=np.zeros((n*P,n*P)); A[:n]=PI[:n*P].T; A[n:,:-n]=np.eye(n*(P-1)); expl+=np.max(np.abs(np.linalg.eigvals(A)))>=1; M=np.eye(n*P)
        for h in range(HOR): out[i,h]=M[:n,:n]@Ls; M=M@A
    return out,expl/DRAWS
def panel(a,z,name):
    q=np.percentile(z,[5,16,50,84,95],axis=0); h=np.arange(HOR)
    a.fill_between(h,q[0],q[4],color=(0,0,1),alpha=0.10,linewidth=0); a.fill_between(h,q[1],q[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
    a.plot(h,q[2],'k-.',lw=1.5); a.axhline(0,color='r',lw=1); a.set_xlim(0,HOR-1); a.set_xlabel(name,fontsize=12); a.yaxis.set_major_formatter(FormatStrFormatter('%.2f'))
rows=[]
def rec(spec,news,order,var,z,expl):
    q=np.percentile(z,[5,16,50,84,95],axis=0); r={"specification":spec,"news":news,"ordering":order,"variable":LABEL[var],"explosive_share":expl}
    for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"],r[f"lo90_h{kk}"],r[f"hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[0,kk],q[4,kk]
    r["prob_neg_h0"]=(z[:,0]<0).mean(); r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r); return r
for news in ("F14","n13"):
    for order in ("FG","R"):
        fixed=["lrgov",news,"lrgdp","tb3","amtbr"] if order=="FG" else [news,"lrgov","lrgdp","tb3","amtbr"]; store={}
        for x in ROT:
            cols=fixed+[x]; irf,expl=bvar(m[cols].to_numpy(float)); s=cols.index(news); z=irf[:,:,cols.index(x),s]; store[x]=z; r=rec("6-variable, rotating",news,order,x,z,expl)
            if x=="lrcndsv":
                for v in ("lrgov","lrgdp","tb3","amtbr"): store[v]=irf[:,:,cols.index(v),s]; rec("6-variable, rotating",news,order,v,store[v],expl)
            if x in ("lrcndsv","ltothourses","lrwbus","rrate_qoq_p1","C_SD_LNCONS_SA","C_9010_LNCONS_SA","GINI","lrcsv","lrcnd"):
                print(f"{news} {order} {LABEL[x][:28]:28s} h0 {r['h0']:+.2f}[{r['lo_h0']:+.2f},{r['hi_h0']:+.2f}] 90%[{r['lo90_h0']:+.2f},{r['hi90_h0']:+.2f}] P<0 {r['prob_neg_h0']:.2f} | h2 {r['h2']:+.2f}[{r['lo_h2']:+.2f},{r['hi_h2']:+.2f}] h4 {r['h4']:+.2f}[{r['lo_h4']:+.2f},{r['hi_h4']:+.2f}] h8 {r['h8']:+.2f}[{r['lo_h8']:+.2f},{r['hi_h8']:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f} expl {expl:.2f}",flush=True)
        for v in ("lrgov","lrgdp"): r=rows[[i for i,rr in enumerate(rows) if rr["news"]==news and rr["ordering"]==order and rr["variable"]==LABEL[v]][-1]]; print(f"{news} {order} {LABEL[v][:28]:28s} h0 {r['h0']:+.2f}[{r['lo_h0']:+.2f},{r['hi_h0']:+.2f}] h4 {r['h4']:+.2f}[{r['lo_h4']:+.2f},{r['hi_h4']:+.2f}] h8 {r['h8']:+.2f}[{r['lo_h8']:+.2f},{r['hi_h8']:+.2f}]")
        cols=fixed+["lrcndsv","C_SD_LNCONS_SA"]; irf,expl=bvar(m[cols].to_numpy(float)); s=cols.index(news)
        for v in ("lrcndsv","C_SD_LNCONS_SA"):
            r=rec("7-variable, consumption and inequality",news,order,v,irf[:,:,cols.index(v),s],expl)
            print(f"{news} {order} 7-var {LABEL[v][:22]:22s} h0 {r['h0']:+.2f}[{r['lo_h0']:+.2f},{r['hi_h0']:+.2f}] P<0 {r['prob_neg_h0']:.2f} | h2 {r['h2']:+.2f} h4 {r['h4']:+.2f}[{r['lo_h4']:+.2f},{r['hi_h4']:+.2f}] h8 {r['h8']:+.2f}[{r['lo_h8']:+.2f},{r['hi_h8']:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}",flush=True)
        show=["lrgov","lrgdp","tb3","amtbr","ltothourses","lrcndsv","lrinvfx","lrwbus","rrate_qoq_p1","C_SD_LNCONS_SA"]; fig,ax=plt.subplots(2,5,figsize=(18,6.8))
        for a_,v in zip(ax.flat,show): panel(a_,store[v],LABEL[v])
        fig.suptitle(f"Ramey-type VAR on the Ascari et al. data, 1981Q4-2008Q4: news shock, {LABEL[news]}, {'spending ordered first' if order=='FG' else 'news ordered first'}",x=0.01,ha='left',fontsize=13,fontweight='bold')
        fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/Ascari_replication_{news}_{order}.png',dpi=130); plt.close(fig)
        pd.DataFrame(rows).to_csv('Tables/Table_Ascari_Replication.csv',index=False)
