"""
three_shocks.py
GDP forecast inside the VAR, three recursively identified shocks. F(1,4) is NOT purged.
  Ordering 1: spending, GDP forecast, F(1,4), ...  -> surprise, macro news, spending news
              (spending news orthogonal to the current GDP forecast)
  Ordering 2: spending, F(1,4), GDP forecast, ...  -> surprise, spending news, macro news
              (spending news may move the GDP forecast on impact)
Three models (small VAR, FAVAR, large VAR) x three inequality measures (s.d., 90-10, Gini).
4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
"""
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(303030)
NAME.update({"FY":"GDP forecast (SPF)","F":"$F_t(1,4)$"})
ORD={"1":(["FEDGOV","FY","F"],{"surprise":0,"macro news":1,"spending news":2}),
     "2":(["FEDGOV","F","FY"],{"surprise":0,"spending news":1,"macro news":2})}
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    for o,(head,shocks) in ORD.items():
        for mn,mv in MEAS3.items():
            cols=head+rest+[mv]+pcs
            # sufficiency of the three shocks
            y=d[cols].to_numpy(float); p=4; T=len(y)
            X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
            eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T; ps=[]
            for s in range(3):
                for pc in range(len(pcs),NPC):
                    for j in range(1,5):
                        Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                        b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                        ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
            ps=np.array(ps)
            irf,_=minnesota_irf(y,4,0.2,5000)
            rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"
            for sn,s in shocks.items():
                r={"model":title,"ordering":o,"inequality":mn,"shock":sn,"sufficiency_rejections_10pct":int((ps<0.10).sum()),"sufficiency_tests":len(ps)}
                for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("FY","fy"),("F","f"),(rate,"rate")]:
                    x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                    for kk in (0,1,2,4,8): r[f"{lab}_h{kk}"],r[f"{lab}_lo_h{kk}"],r[f"{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                    r[f"{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                rows.append(r)
                print(f"{title:16s} ord {o} {mn:18s} {sn:14s} ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h2 {r['ineq_h2']:+.2f} h4 {r['ineq_h4']:+.2f} P>0 h0 {r['ineq_prob_pos_h0']:.2f} cum {r['ineq_prob_pos_cum_0_4']:.2f} | C h0 {r['c_h0']:+.2f} h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] P(C>0) {r['c_prob_pos_cum_0_4']:.2f} | Y h4 {r['y_h4']:+.2f} P(Y>0) {r['y_prob_pos_cum_0_4']:.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f} P(G>0) {r['g_prob_pos_cum_0_4']:.2f} | FY h0 {r['fy_h0']:+.2f} | rate h4 {r['rate_h4']:+.2f} P>0 {r['rate_prob_pos_cum_0_4']:.2f} | suff rej {r['sufficiency_rejections_10pct']}/{len(ps)}",flush=True)
            if mn=="standard deviation":
                fig,ax=plt.subplots(3,6,figsize=(20,9.2))
                for r_,(sn,s) in enumerate(sorted(shocks.items(),key=lambda kv:["surprise","macro news","spending news"].index(kv[0]))):
                    for c,v in enumerate(["FEDGOV","FY","GDP","C_ndsv",rate]): panel(ax[r_,c],irf[:,:,cols.index(v),s],NAME[v])
                    panel(ax[r_,5],irf[:,:,cols.index(mv),s],"Inequality (s.d.)")
                    ax[r_,0].text(0,1.05,f"{title}, ordering {o}: {sn} shock",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=13,fontweight='bold').set_in_layout(False)
                fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Three_shocks_{key}_ordering{o}.png',dpi=130); plt.close(fig)
pd.DataFrame(rows).to_csv('Tables/Table_Three_Shocks.csv',index=False)
