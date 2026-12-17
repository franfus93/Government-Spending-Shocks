"""
favar_static_cleanings.py
FAVAR with F(1,4) (SPF mean) cleaned statically: F(1,4) is replaced by the OLS residual on a set of SPF
forecast LEVELS (median, quarters t+1..t+4) before entering the VAR. Thirteen cleaning sets.
Order: spending, cleaned F(1,4), GDP, consumption ND+S, surplus, bond yield, inequality (s.d.), PC1-PC4.
Minnesota prior (lambda = 0.2), 4 lags, 1981Q4-2019Q4, 3,000 draws.
Output: Tables/Table_FAVAR_Static_Cleanings.csv, Figures/FAVAR_static_cleanings_{1,2,3}.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
fsrc=open('full_forecast_cleaning.py').read()
exec(fsrc.split('d["F_s4"],r2F,bF=')[0])
def lvl(n,nm):
    x=spf(n); x[nm]=100*np.log(x[f"{n}6"]/x[f"{n}2"]); return x[["TIME",nm]]
rc=spf("RECESS"); rc["FREC"]=rc[["RECESS2","RECESS3","RECESS4","RECESS5"]].mean(axis=1)
bd=spf("BOND"); bd["FBD"]=bd.BOND6
for x in [lvl("RCONSUM","FC"),lvl("RNRESIN","FNR"),lvl("RRESINV","FRR"),lvl("RSLGOV","FSL"),rc[["TIME","FREC"]],bd[["TIME","FBD"]]]: d=d.merge(x,on="TIME",how="left")
EXTRA=["Y_now","FC","FNR","FRR","FSL","FREC","FBD"]; assert d[EXTRA].notna().all().all(), d[EXTRA].isna().sum()
fl=np.vstack([fac[:1,:NPC],fac[:-1,:NPC]]); FL=[f"PCL{i+1}" for i in range(NPC)]
for i,nm in enumerate(FL): d[nm]=fl[:,i]
SETS={
 "01 GDP growth forecast":                              ["FY"],
 "02 GDP growth: nowcast and forecast":                 ["Y_now","FY"],
 "03 unemployment forecast":                            ["FUN"],
 "04 GDP growth and unemployment":                      ["FY","FUN"],
 "05 GDP growth, inflation, T-bill, unemployment":      LV,
 "06 inflation, T-bill and bond yield":                 ["FPI4","FTB","FBD"],
 "07 recession probability":                            ["FREC"],
 "08 private demand: consumption and investment growth":["FC","FNR","FRR"],
 "09 state and local spending growth":                  ["FSL"],
 "10 lagged macro factors (seven)":                     FL,
 "11 all SPF forecasts":                                ["Y_now"]+LV+["FBD","FREC","FC","FNR","FRR","FSL"],
}
rng=np.random.default_rng(292929); title,rest,pcs=MODELS["B_FAVAR"]; mv=MEAS3["standard deviation"]; rows=[]; keep={}
series={}
for nm,S in SETS.items():
    r,r2,b=stat_purge(d.F.to_numpy(),d[S].to_numpy()); series[nm]=(r,r2,dict(zip(S,np.round(b,2))))
series["12 spending share: F minus GDP growth forecast (slope 1)"]=((d.F-d.FY).to_numpy(),np.nan,{"FY":1.0})
series["13 F minus 0.45 x GDP growth forecast (dynamic slope)"]=((d.F-0.45*d.FY).to_numpy(),np.nan,{"FY":0.45})
for nm,(ser,r2,b) in series.items():
    d["F_c"]=ser; cols=["FEDGOV","F_c"]+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,3000); keep[nm]=(cols,irf)
    r={"cleaning":nm,"R2":r2,"slopes":str(b),"corr_with_F":np.corrcoef(ser,d.F)[0,1]}
    for sname,sv in (("news","F_c"),("surprise","FEDGOV")):
        for v,l in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate")]:
            z=irf[:,:,cols.index(v),cols.index(sv)]; q=np.percentile(z,[16,50,84],axis=0)
            for kk in (0,1,2,4,8,12,16): r[f"{sname}_{l}_h{kk}"],r[f"{sname}_{l}_lo_h{kk}"],r[f"{sname}_{l}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
            r[f"{sname}_{l}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{sname}_{l}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
    rows.append(r); pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_Static_Cleanings.csv',index=False)
    print(f"{nm[:44]:44s} R2 {r2:.2f} corrF {r['corr_with_F']:.2f} {b} | ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f}[{r['news_c_lo_h8']:+.2f},{r['news_c_hi_h8']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y h0 {r['news_y_h0']:+.2f} h4 {r['news_y_h4']:+.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} | rate {r['news_rate_prob_pos_cum_0_4']:.2f} || surp ineq h4 {r['surprise_ineq_h4']:+.2f} falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
names=list(series)
for part,sel in [(1,names[:5]),(2,names[5:9]),(3,names[9:])]:
    fig,ax=plt.subplots(len(sel),5,figsize=(17,3.1*len(sel)+0.2),squeeze=False)
    for r_,nm in enumerate(sel):
        cols,irf=keep[nm]; s=cols.index("F_c")
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
        panel(ax[r_,4],irf[:,:,cols.index(mv),s],"Inequality (standard deviation)")
        ax[r_,0].text(0,1.05,f"FAVAR, news shock, F(1,4) cleaned statically of: {nm[3:]}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_static_cleanings_{part}.png',dpi=130); plt.close(fig)
print("done")
