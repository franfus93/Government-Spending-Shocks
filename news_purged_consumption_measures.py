# Purged-news specifications with alternative aggregate consumption series from FRED-QD.
# Output: Tables/Table_News_Purged_Consumption_Measures.csv
import numpy as np, pandas as pd
src=open('news_purged_minnesota.py').read()
exec(src.split("rows=[]; keep={}")[0])
rng=np.random.default_rng(9090)
f=pd.read_csv('Data/FRED-QD.csv').iloc[2:]
f["TIME"]=pd.to_datetime(f.sasdate,format="%m/%d/%Y")
for c in ["PCECC96","PCDGx","PCESVx","PCNDx","DPIC96"]: f[c]=f[c].astype(float)
f["C_total_qd"]=100*np.log(f.PCECC96); f["C_nd"]=100*np.log(f.PCNDx); f["C_sv"]=100*np.log(f.PCESVx)
f["C_dur"]=100*np.log(f.PCDGx); f["C_ndsv"]=100*np.log(f.PCNDx+f.PCESVx)
d=d.merge(f[["TIME","C_total_qd","C_nd","C_sv","C_dur","C_ndsv"]],on="TIME",how="left")
CM={"total (data.xlsx)":"CONS","total real PCE (FRED-QD)":"C_total_qd","nondurables + services":"C_ndsv","nondurables":"C_nd","services":"C_sv","durables":"C_dur"}
assert d[list(CM.values())].notna().all().all()
print("corr of quarterly changes with baseline series:",{k:round(float(d[v].diff().corr(d.CONS.diff())),2) for k,v in CM.items()})
def cols_for(sn,cv,mv):
    if sn=="medium VAR (11)": return ["FEDGOV","F_p","GDP",cv,"SUR","x10YBOND","RER","CP_REAL","FED_FUNDS","CSCICP03USM665S",mv]
    return ["FEDGOV","F_p","GDP",cv,"SUR","x10YBOND",mv]+PCS
rows=[]
for sn in ["medium VAR (11)","FAVAR with consumption"]:
    for lam in (0.2,None):
        for cn,cv in CM.items():
            for mn,mv in [("standard deviation","C_SD_LNCONS_SA"),("50-10 gap","C5010x")]:
                cols=cols_for(sn,cv,mv); irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,3000)
                row={"system":sn,"prior":"flat" if lam is None else f"Minnesota {lam}","consumption":cn,"inequality":mn}
                c=irf[:,:,cols.index(cv),1]; q=np.percentile(c,[16,50,84],axis=0)
                for kk in (0,1,2,4,8): row[f"c_h{kk}"],row[f"c_lo_h{kk}"],row[f"c_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                row["c_prob_neg_h0"]=(c[:,0]<0).mean(); row["c_prob_neg_cum_0_4"]=(c[:,:5].sum(1)<0).mean(); row["c_prob_neg_cum_0_8"]=(c[:,:9].sum(1)<0).mean()
                row["c_quarters_band_below_0"]=int((q[2,:9]<0).sum())
                x=irf[:,:,cols.index(mv),1]; xq=np.percentile(x,[16,50,84],axis=0)
                row["ineq_h0"],row["ineq_lo_h0"],row["ineq_hi_h0"]=xq[1,0],xq[0,0],xq[2,0]
                row["ineq_prob_pos_h0"]=(x[:,0]>0).mean(); row["ineq_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                row["surprise_ineq_prob_neg_cum_0_4"]=(irf[:,:5,cols.index(mv),0].sum(1)<0).mean()
                row["y_prob_neg_cum_0_4"]=(irf[:,:5,cols.index("GDP"),1].sum(1)<0).mean()
                rows.append(row)
                if mn=="standard deviation":
                    print(f"{sn:23s} {row['prior']:13s} {cn:26s} C "+" ".join(f"h{kk} {row[f'c_h{kk}']:+.2f}[{row[f'c_lo_h{kk}']:+.2f},{row[f'c_hi_h{kk}']:+.2f}]" for kk in (0,2,4,8))
                          +f" P(C<0) h0 {row['c_prob_neg_h0']:.2f} 0-4 {row['c_prob_neg_cum_0_4']:.2f} 0-8 {row['c_prob_neg_cum_0_8']:.2f} qtrs<0 {row['c_quarters_band_below_0']} | ineq h0 {xq[1,0]:+.2f} P>0 {row['ineq_prob_pos_h0']:.2f} cum {row['ineq_prob_pos_cum_0_4']:.2f} | P(Y<0) {row['y_prob_neg_cum_0_4']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_Consumption_Measures.csv',index=False)
