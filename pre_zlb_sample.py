"""
pre_zlb_sample.py
The two candidate specifications on the pre-ZLB sample 1981Q4-2008Q4 (the sample of Ascari et al., 2023, and the period
usually classified as monetary-led), compared with the full sample 1981Q4-2019Q4. Also with their consumption series
(lrcndsv, nondurables + services per capita, Data/data_ascari.xlsx) on the short sample.
BVAR V1 (tightness 0.2 and 0.4) and FAVAR A (0.2). News shock, 4 lags, 5,000 draws, inequality = standard deviation.
Sufficiency re-tested on each sample. Output: Tables/Table_Pre_ZLB_Sample.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
src=open('three_models_invar.py').read(); exec(src.split("# FAVAR: number of factors")[0])
x=pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); x["FYm"]=x.DRGDP3+x.DRGDP4+x.DRGDP5+x.DRGDP6
a=pd.read_excel("Data/data_ascari.xlsx"); a=a.loc[:,~a.columns.duplicated()]; a["TIME"]=pd.to_datetime(a.TIME); a["C_ascari"]=100*a.lrcndsv
d=d.merge(x[["TIME","FYm"]],on="TIME",how="left").merge(a[["TIME","C_ascari"]],on="TIME",how="left")
dfull,facfull=d.copy(),fac.copy(); mv="C_SD_LNCONS_SA"; rng=np.random.default_rng(545454); rows=[]
SP={"BVAR V1":(["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"],[],(0.2,0.4)),"FAVAR A":(["SUR","FED_FUNDS","CSCICP03USM665S"],["PC1","PC2","PC3"],(0.2,))}
for sample,end,cvs in [("1981Q4-2019Q4","2019-12-01",["C_ndsv"]),("1981Q4-2008Q4","2008-12-01",["C_ndsv","C_ascari"])]:
    keep=(dfull.TIME<=end).to_numpy(); d=dfull[keep].reset_index(drop=True); fac=facfull[keep]
    for lab,(sub,pcs,lams) in SP.items():
        for cv in cvs:
            cols=["FEDGOV","FYm","F","GDP",cv]+sub+[mv]+pcs; t=suff3(cols,len(pcs)); rej=sum(int((t[k]<0.1).sum()) for k in t); s=cols.index("F")
            for lam in lams:
                irf,_=minnesota_irf(d[cols].to_numpy(float),4,lam,5000); r={"sample":sample,"T":len(d),"model":lab,"consumption":cv,"lambda":lam,"sufficiency_rejections":rej,"tests":3*len(t["news"])}
                for v,l in [(cv,"c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g"),("FED_FUNDS","rate")]:
                    z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[5,16,50,84,95],axis=0)
                    for kk in (0,1,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
                    r[f"{l}_hi90_h0"]=q[4,0]; r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
                rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Pre_ZLB_Sample.csv',index=False)
                print(f"{sample} {lab} {cv:8s} lam {lam} rej {rej}/{r['tests']} | C h0 {r['c_h0']:+.2f}[{r['c_lo_h0']:+.2f},{r['c_hi_h0']:+.2f}] P<0 {r['c_prob_neg_h0']:.2f} h1 {r['c_h1']:+.2f}[{r['c_lo_h1']:+.2f},{r['c_hi_h1']:+.2f}] h2 {r['c_h2']:+.2f}[{r['c_lo_h2']:+.2f},{r['c_hi_h2']:+.2f}] h4 {r['c_h4']:+.2f}[{r['c_lo_h4']:+.2f},{r['c_hi_h4']:+.2f}] h8 {r['c_h8']:+.2f}[{r['c_lo_h8']:+.2f},{r['c_hi_h8']:+.2f}] falls {1-r['c_prob_pos_cum_0_4']:.2f}/{1-r['c_prob_pos_cum_0_8']:.2f} | Y h0 {r['y_h0']:+.2f} | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h4 {r['ineq_h4']:+.2f} P+ {r['ineq_prob_pos_cum_0_4']:.2f} | rate P+ {r['rate_prob_pos_cum_0_4']:.2f} | G h8 {r['g_h8']:+.2f}",flush=True)
