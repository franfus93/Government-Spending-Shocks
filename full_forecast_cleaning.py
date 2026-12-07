"""
full_forecast_cleaning.py
Spending news cleaned of the full SPF macro forecast set: real GDP growth, CPI inflation, the 3-month
Treasury bill rate and unemployment (median forecasts, same four-quarter window as the spending forecast).
  F(1,4): levels of the four-quarter-ahead forecasts.   n(1,4): revisions of those forecasts.
Variants, in the three models (small VAR, FAVAR, large VAR):
  in-VAR 4   : the four macro forecasts ordered before the news variable inside the VAR
  in-VAR GDP : only the GDP forecast ordered before it (previous result, for comparison)
  static 4   : news variable regressed on the four forecasts before the VAR (static, levels)
  dynamic 4  : the same regression with four lags of the news variable and the forecasts
Nondurables + services, 4 lags, Minnesota prior (lambda = 0.2), 1981Q4-2019Q4.
Output: Tables/Table_Full_Forecast_Cleaning.csv and figures for the in-VAR variant.
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
tsrc=open('three_models.py').read()
exec(tsrc.split("rows=[]\nfor key,(title,rest,pcs) in MODELS.items():")[0])
rng=np.random.default_rng(121212)
def spf(n):
    x=pd.read_excel(f"Data/SPF_Median_{n}_Level.xlsx"); x["TIME"]=pd.to_datetime(dict(year=x.YEAR,month=3*x.QUARTER,day=1)); return x
c,tb,un=spf("CPI"),spf("TBILL"),spf("UNEMP")
c["FPI4"]=c[["CPI3","CPI4","CPI5","CPI6"]].mean(axis=1); c["nPI"]=c[["CPI3","CPI4","CPI5"]].mean(axis=1)-c[["CPI4","CPI5","CPI6"]].mean(axis=1).shift(1)
tb["FTB"]=tb.TBILL6; tb["nTB"]=tb.TBILL5-tb.TBILL6.shift(1)
un["FUN"]=un.UNEMP6; un["nUN"]=un.UNEMP5-un.UNEMP6.shift(1)
for x,v in [(c,["FPI4","nPI"]),(tb,["FTB","nTB"]),(un,["FUN","nUN"])]: d=d.merge(x[["TIME"]+v],on="TIME",how="left")
LV=["FY","FPI4","FTB","FUN"]; RV=["nY","nPI","nTB","nUN"]
assert d[LV+RV].notna().all().all(), d[LV+RV].isna().sum()
def stat_purge(y,Xc): X=np.column_stack([np.ones(len(Xc)),Xc]); b=np.linalg.lstsq(X,y,rcond=None)[0]; r=y-X@b; return r,1-r.var()/y.var(),b[1:]
def dyn_purge4(yv,Xc,L=4):
    T_=len(yv); Z=np.column_stack([np.ones(T_-L),Xc[L:]]+[yv[L-l:T_-l] for l in range(1,L+1)]+[Xc[L-l:T_-l] for l in range(1,L+1)])
    b=np.linalg.lstsq(Z,yv[L:],rcond=None)[0]; k=Xc.shape[1]; return yv-Xc@b[1:1+k],b[1:1+k]      # level series, dynamic slopes
d["F_s4"],r2F,bF=stat_purge(d.F.to_numpy(),d[LV].to_numpy()); d["N_s4"],r2N,bN=stat_purge(d.N.to_numpy(),d[RV].to_numpy())
d["F_d4"],bFd=dyn_purge4(d.F.to_numpy(),d[LV].to_numpy()); d["N_d4"],bNd=dyn_purge4(d.N.to_numpy(),d[RV].to_numpy())
print("F on forecast levels   (GDP, inflation, T-bill, unemployment): R2 %.2f, static slopes %s, dynamic slopes %s"%(r2F,np.round(bF,2),np.round(bFd,2)))
print("n on forecast revisions (GDP, inflation, T-bill, unemployment): R2 %.2f, static slopes %s, dynamic slopes %s"%(r2N,np.round(bN,2),np.round(bNd,2)))
NAME.update({"FY":"GDP forecast (SPF)","nY":"GDP forecast revision (SPF)"})
rows=[]
for key,(title,rest,pcs) in MODELS.items():
    for NV,MAC in [("F",LV),("N",RV)]:
        VARS={"in-VAR 4":(["FEDGOV"]+MAC+[NV],len(MAC)+1),"in-VAR GDP":(["FEDGOV",MAC[0],NV],2),
              "static 4":(["FEDGOV",NV+"_s4"],1),"dynamic 4":(["FEDGOV",NV+"_d4"],1)}
        for vn,(head,sn) in VARS.items():
            store={}
            for mn,mv in MEAS3.items():
                cols=head+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,4000 if vn=="in-VAR 4" else 2500)
                rate="FED_FUNDS" if "FED_FUNDS" in cols else "x10YBOND"; store[mn]=(cols,irf,mv,rate)
                r={"model":title,"news_variable":NV,"cleaning":vn,"inequality":mn,"n":len(cols)}
                for s,tag in [(0,"surprise"),(sn,"news")]:
                    for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),(rate,"rate")]:
                        x=irf[:,:,cols.index(v),s]; q=np.percentile(x,[16,50,84],axis=0)
                        for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                        r[f"{tag}_{lab}_prob_pos_h0"]=(x[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(x[:,:9].sum(1)>0).mean()
                rows.append(r)
                if mn=="standard deviation":
                    print(f"{title[:5]:5s} {NV} {vn:11s} n={len(cols):2d} NEWS C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f} falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y falls {1-r['news_y_prob_pos_cum_0_4']:.2f} | ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} rises {r['news_g_prob_pos_cum_0_8']:.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f} || SURPRISE ineq falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
            if vn=="in-VAR 4":
                for s,sname in [(sn,"news"),(0,"surprise")]:
                    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
                    for r_,mn in enumerate(MEAS3):
                        cols,irf,mv,rate=store[mn]
                        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv",rate]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
                        panel(ax[r_,4],irf[:,:,cols.index(mv),s],f"Inequality ({mn})")
                        ax[r_,0].text(0,1.05,f"{title}: {sname} shock, {'F' if NV=='F' else 'n'}(1,4) after four SPF forecasts, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
                    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Full_cleaning_{key}_{NV}_{sname}.png',dpi=130); plt.close(fig)
    pd.DataFrame(rows).to_csv('Tables/Table_Full_Forecast_Cleaning.csv',index=False)
