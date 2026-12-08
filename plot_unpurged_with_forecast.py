"""
plot_unpurged_with_forecast.py
IRFs with unpurged F(1,4) and the SPF GDP growth forecast (mean, quarters t+1..t+4) inside the VAR, for two orderings:
  first : spending, GDP growth forecast, F(1,4), ...   news is orthogonal to growth news of the same quarter
  last  : spending, F(1,4), ..., GDP growth forecast   only the lags of the forecast are controlled for
Other variables: real GDP, consumption (ND + S), federal surplus, bond yield, fed funds rate, consumer confidence, inequality.
Minnesota prior (tightness 0.2), 4 lags, 1981Q4-2019Q4, 5,000 draws; 68% and 90% bands. Sufficiency tested for each.
Output: Figures/Unpurged_FY_{first,last}_{news,surprise}_all.png, Figures/Unpurged_FY_{first,last}_measures_news.png,
        Tables/Table_Unpurged_With_Forecast.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
sub=["SUR","x10YBOND","FED_FUNDS","CSCICP03USM665S"]; p=4; T=len(d)
LABEL={"FEDGOV":"Government spending","FYm":"GDP growth forecast (SPF)","F":"Spending forecast F(1,4)","GDP":"Real GDP","C_ndsv":"Consumption (ND + S)","SUR":"Federal surplus","x10YBOND":"Bond yield","FED_FUNDS":"Fed funds rate","CSCICP03USM665S":"Consumer confidence"}
rng=np.random.default_rng(616161); rows=[]
for order in ("first","last"):
    store={}
    for mn,mv in MEAS3.items():
        cols=(["FEDGOV","FYm","F","GDP","C_ndsv"]+sub+[mv]) if order=="first" else (["FEDGOV","F","GDP","C_ndsv"]+sub+[mv,"FYm"]); y=d[cols].to_numpy(float); sn=cols.index("F")
        Xr=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-Xr@np.linalg.lstsq(Xr,y[p:],rcond=None)[0]; eta=np.linalg.solve(np.linalg.cholesky(u.T@u/(len(u)-Xr.shape[1])),u.T).T; out=[]
        for si,nm in [(0,"surprise"),(sn,"news")]:
            e=eta[:,si]; tss=((e-e.mean())**2).sum(); ps=[]
            for pc in range(NPC):
                for j in range(1,5):
                    Z=np.column_stack([np.ones(T-p)]+[fac[p-l:T-l,pc] for l in range(1,j+1)]); rss=((e-Z@np.linalg.lstsq(Z,e,rcond=None)[0])**2).sum(); ps.append(1-fdist.cdf(((tss-rss)/j)/(rss/(len(e)-j-1)),j,len(e)-j-1))
            ps=np.array(ps); out.append(f"{nm} {(ps<0.10).sum()} at 10%, {(ps<0.05).sum()} at 5% (min p {ps.min():.2f})")
        print(f"GDP forecast ordered {order}, {mn}: sufficiency rejections of 28: "+"; ".join(out))
        irf,_=minnesota_irf(y,4,0.2,5000); store[mn]=(cols,irf,mv)
        for sname,sv in (("news","F"),("surprise","FEDGOV")):
            si=cols.index(sv)
            for i,v in enumerate(cols):
                z=irf[:,:,i,si]; q=np.percentile(z,[5,16,50,84,95],axis=0); r={"gdp_forecast_ordered":order,"inequality_measure":mn,"shock":sname,"variable":LABEL.get(v,f"Inequality ({mn})")}
                for kk in (0,1,2,4,8,12,16): r[f"h{kk}"],r[f"lo_h{kk}"],r[f"hi_h{kk}"],r[f"lo90_h{kk}"],r[f"hi90_h{kk}"]=q[2,kk],q[1,kk],q[3,kk],q[0,kk],q[4,kk]
                r["prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r["prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean(); rows.append(r)
                if mn=="standard deviation" or v==mv: print(f"  {sname:8s} {r['variable'][:30]:30s} h0 {q[2,0]:+.2f}[{q[1,0]:+.2f},{q[3,0]:+.2f}] h2 {q[2,2]:+.2f}[{q[1,2]:+.2f},{q[3,2]:+.2f}] h4 {q[2,4]:+.2f}[{q[1,4]:+.2f},{q[3,4]:+.2f}] h8 {q[2,8]:+.2f}[{q[1,8]:+.2f},{q[3,8]:+.2f}] P+ {r['prob_pos_cum_0_4']:.2f}/{r['prob_pos_cum_0_8']:.2f}")
    pd.DataFrame(rows).to_csv('Tables/Table_Unpurged_With_Forecast.csv',index=False)
    cols,irf,mv=store["standard deviation"]
    for sname,sv in (("news","F"),("surprise","FEDGOV")):
        fig,ax=plt.subplots(2,5,figsize=(18,6.8)); si=cols.index(sv)
        for i,v in enumerate(cols): panel(ax.flat[i],irf[:,:,i,si],LABEL.get(v,"Inequality (standard deviation)"))
        fig.suptitle(f"Unpurged F(1,4), GDP growth forecast ordered {order}: responses to the {'spending news' if sname=='news' else 'spending surprise'} shock",x=0.01,ha='left',fontsize=13,fontweight='bold')
        fig.tight_layout(rect=(0,0,1,0.95)); fig.savefig(f'Figures/Unpurged_FY_{order}_{sname}_all.png',dpi=130); plt.close(fig)
    fig,ax=plt.subplots(3,5,figsize=(17,9.2))
    for r_,mn in enumerate(MEAS3):
        c2,i2,m2=store[mn]; s2=c2.index("F")
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","FED_FUNDS"]): panel(ax[r_,cc],i2[:,:,c2.index(v),s2],LABEL[v])
        panel(ax[r_,4],i2[:,:,c2.index(m2),s2],f"Inequality ({mn})")
        ax[r_,0].text(0,1.05,f"Unpurged F(1,4), GDP growth forecast ordered {order}: news shock, inequality = {mn}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/Unpurged_FY_{order}_measures_news.png',dpi=130); plt.close(fig)
