"""
impact_consumption_search_step2.py
Second step of impact_consumption_search.py, by group: for each (news measure, consumption measure) pair, the six
informationally sufficient specifications with the most negative OLS impact response of consumption are re-estimated
with the Minnesota prior (tightness 0.2, 2,000 draws) to get bands for consumption, inequality (s.d.), GDP and the
interest rate after a news shock. Output: Tables/Table_Impact_Consumption_Search_Step2_By_Group.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
mv="C_SD_LNCONS_SA"; s1=pd.read_csv('Tables/Table_Impact_Consumption_Search_Step1.csv'); s1["extras"]=s1.extras.fillna("")
ok=s1[(s1.sufficiency_rejections==0)&(s1.ols_impact_c<0)]; rng=np.random.default_rng(494949); rows=[]
for (nk,ck),g in ok.groupby(["news","consumption"]):
    for _,c in g.sort_values("ols_impact_c").head(6).iterrows():
        pre,nv=NEWS[nk]; cv=CONS[ck]; sub=c.extras.split(); cols=["FEDGOV"]+pre+[nv,"GDP",cv]+sub+[mv]; sh=cols.index(nv)
        irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,2000); rate="FED_FUNDS" if "FED_FUNDS" in sub else "x10YBOND"
        r={"news":nk,"consumption":ck,"extras":c.extras,"n":len(cols),"min_p":c.min_p,"n_sufficient_in_group":len(s1[(s1.news==nk)&(s1.consumption==ck)&(s1.sufficiency_rejections==0)]),"n_negative_in_group":len(g)}
        for v,l in [(cv,"c"),(mv,"ineq"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
            z=irf[:,:,cols.index(v),sh]; q=np.percentile(z,[5,16,50,84,95],axis=0)
            for kk in (0,1,2,4,8): r[f"{l}_h{kk}"],r[f"{l}_lo_h{kk}"],r[f"{l}_hi_h{kk}"]=q[2,kk],q[1,kk],q[3,kk]
            r[f"{l}_lo90_h0"],r[f"{l}_hi90_h0"]=q[0,0],q[4,0]; r[f"{l}_prob_neg_h0"]=(z[:,0]<0).mean(); r[f"{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
        rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_Impact_Consumption_Search_Step2_By_Group.csv',index=False)
t=pd.DataFrame(rows); pd.set_option("display.width",330)
c=["news","consumption","extras","c_h0","c_lo_h0","c_hi_h0","c_hi90_h0","c_prob_neg_h0","c_h4","c_hi_h4","c_h8","c_hi_h8","ineq_h0","ineq_lo_h0","ineq_prob_pos_cum_0_4","y_h0","rate_prob_pos_cum_0_4"]
print(t[c].round(2).to_string())
