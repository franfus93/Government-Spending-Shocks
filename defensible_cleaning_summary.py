# Summary and sufficiency test for the most defensible cleaning: F(1,4) ordered after the four SPF
# forecasts (GDP growth, inflation, T-bill rate, unemployment) inside the VAR. Reads the estimates
# from Tables/Table_Full_Forecast_Cleaning.csv and tests the OLS VAR(4) shocks against FRED-QD factors.
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
fsrc=open('full_forecast_cleaning.py').read()
exec(fsrc.split("NAME.update(")[0])
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    for mn,mv in MEAS3.items():
        cols=["FEDGOV"]+LV+["F"]+rest+[mv]+pcs; y=d[cols].to_numpy(float); p=4; T=len(y)
        X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
        eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-X.shape[1])),u.T).T
        r={"model":title,"inequality":mn,"variables":len(cols),"regressors_per_equation":X.shape[1],"observations":T-p}
        for s,nm in [(0,"surprise"),(len(LV)+1,"news")]:
            ps=[]
            for pc in range(len(pcs),NPC):
                for j in range(1,5):
                    Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); e=eta[:,s]
                    b=np.linalg.lstsq(Z,e,rcond=None)[0]; rss=((e-Z@b)**2).sum(); tss=((e-e.mean())**2).sum()
                    ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
            ps=np.array(ps); r[f"{nm}_tests"]=len(ps); r[f"{nm}_rejections_10pct"]=int((ps<0.10).sum()); r[f"{nm}_min_p"]=ps.min()
        rows.append(r)
suf=pd.DataFrame(rows); suf.to_csv('Tables/Table_Defensible_Cleaning_Sufficiency.csv',index=False)
pd.set_option('display.width',250); print(suf.round(2).to_string(index=False))
t=pd.read_csv('Tables/Table_Full_Forecast_Cleaning.csv'); t=t[(t.news_variable=="F")&(t.cleaning=="in-VAR 4")]
for _,r in t.iterrows():
    print(f"{r.model:16s} {r.inequality:18s} NEWS: G h4 {r.news_g_h4:+.2f} h8 {r.news_g_h8:+.2f} | Y h0 {r.news_y_h0:+.2f} h4 {r.news_y_h4:+.2f}[{r.news_y_lo_h4:+.2f},{r.news_y_hi_h4:+.2f}] falls {1-r.news_y_prob_pos_cum_0_4:.2f} | C h0 {r.news_c_h0:+.2f} h4 {r.news_c_h4:+.2f}[{r.news_c_lo_h4:+.2f},{r.news_c_hi_h4:+.2f}] h8 {r.news_c_h8:+.2f}[{r.news_c_lo_h8:+.2f},{r.news_c_hi_h8:+.2f}] falls {1-r.news_c_prob_pos_cum_0_4:.2f}/{1-r.news_c_prob_pos_cum_0_8:.2f} | rate h4 {r.news_rate_h4:+.2f}[{r.news_rate_lo_h4:+.2f},{r.news_rate_hi_h4:+.2f}] rises {r.news_rate_prob_pos_cum_0_4:.2f} | ineq h0 {r.news_ineq_h0:+.2f}[{r.news_ineq_lo_h0:+.2f},{r.news_ineq_hi_h0:+.2f}] h1 {r.news_ineq_h1:+.2f} h2 {r.news_ineq_h2:+.2f} h4 {r.news_ineq_h4:+.2f} P>0 h0 {r.news_ineq_prob_pos_h0:.2f} rises {r.news_ineq_prob_pos_cum_0_4:.2f}")
    print(f"{'':35s} SURPRISE: G h0 {r.surprise_g_h0:+.2f} | Y h0 {r.surprise_y_h0:+.2f}[{r.surprise_y_lo_h0:+.2f},{r.surprise_y_hi_h0:+.2f}] h4 {r.surprise_y_h4:+.2f} | C h0 {r.surprise_c_h0:+.2f} h4 {r.surprise_c_h4:+.2f}[{r.surprise_c_lo_h4:+.2f},{r.surprise_c_hi_h4:+.2f}] | rate h4 {r.surprise_rate_h4:+.2f} | ineq h0 {r.surprise_ineq_h0:+.2f} h1 {r.surprise_ineq_h1:+.2f} h4 {r.surprise_ineq_h4:+.2f}[{r.surprise_ineq_lo_h4:+.2f},{r.surprise_ineq_hi_h4:+.2f}] h8 {r.surprise_ineq_h8:+.2f}[{r.surprise_ineq_lo_h8:+.2f},{r.surprise_ineq_hi_h8:+.2f}] falls {1-r.surprise_ineq_prob_pos_cum_0_4:.2f}")
