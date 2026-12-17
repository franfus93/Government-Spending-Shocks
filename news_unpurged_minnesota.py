# Unpurged F(1,4) under the same Minnesota prior as news_purged_minnesota.py. Output: Tables/Table_News_Unpurged_Minnesota.csv
import numpy as np, pandas as pd
src=open('news_purged_minnesota.py').read()
exec(src.split("rows=[]; keep={}")[0])
rng=np.random.default_rng(7878)
rows=[]
for sn in ["medium VAR (11)","FAVAR with consumption","FAVAR, paper"]:
    for mn,mv in MEAS.items():
        for lam in (None,0.5,0.2,0.1):
            cols=system(sn,"F",mv); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,3000)
            row={"system":sn,"news":"F(1,4), not purged","inequality":mn,"lambda":"flat" if lam is None else lam}
            x=irf[:,:,cols.index(mv),1]; q=np.percentile(x,[16,50,84],axis=0)
            for kk in (0,1,2,3,4): row[f"ineq_h{kk}"],row[f"ineq_lo_h{kk}"],row[f"ineq_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            row["ineq_prob_pos_h0"]=(x[:,0]>0).mean(); row["ineq_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
            row["surprise_ineq_prob_neg_cum_0_4"]=(irf[:,:5,cols.index(mv),0].sum(1)<0).mean()
            for v,lab in [("GDP","y"),("FEDGOV","g")]+([("CONS","c")] if "CONS" in cols else []):
                z=irf[:,:,cols.index(v),1]; zq=np.percentile(z,[16,50,84],axis=0)
                for kk in (0,2,4,8): row[f"{lab}_h{kk}"],row[f"{lab}_lo_h{kk}"],row[f"{lab}_hi_h{kk}"]=zq[1,kk],zq[0,kk],zq[2,kk]
                row[f"{lab}_prob_neg_cum_0_4"]=(z[:,:5].sum(1)<0).mean(); row[f"{lab}_prob_neg_cum_0_8"]=(z[:,:9].sum(1)<0).mean()
            rows.append(row)
            print(f"{sn:23s} {mn:18s} lam={row['lambda']!s:4s} ineq h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] h1 {q[1,1]:+.2f} P>0 h0 {row['ineq_prob_pos_h0']:.2f} cum {row['ineq_prob_pos_cum_0_4']:.2f} | surprise falls {row['surprise_ineq_prob_neg_cum_0_4']:.2f} | "
                  +(f"C h0 {row['c_h0']:+.2f} h4 {row['c_h4']:+.2f} P(C<0) {row['c_prob_neg_cum_0_4']:.2f}/{row['c_prob_neg_cum_0_8']:.2f} | " if "CONS" in cols else "")+f"Y h4 {row['y_h4']:+.2f} P(Y<0) {row['y_prob_neg_cum_0_4']:.2f} | G h4 {row['g_h4']:+.2f} P(G>0) {1-row['g_prob_neg_cum_0_8']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_News_Unpurged_Minnesota.csv',index=False)
