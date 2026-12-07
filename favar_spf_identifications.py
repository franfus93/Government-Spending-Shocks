"""
favar_spf_identifications.py
FAVAR (spending, news, GDP, consumption ND+S, surplus, bond yield, inequality, PC1-PC4), news variable F(1,4)
(SPF mean, as in the dataset). Alternative recursive identifications that order SPF forecast revisions first,
so the news shock is the part of F(1,4) not explained by what forecasters learned about the rest of the economy
in the same quarter. Revisions are for quarters t+1..t+3 (SPF medians). Minnesota prior (lambda = 0.2), 4 lags,
1981Q4-2019Q4. Order: revisions, spending, F(1,4), remaining variables, inequality, factors.
Output: Tables/Table_FAVAR_SPF_Identifications.csv, Figures/FAVAR_SPF_identifications_{1,2}.png
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
csrc=open('spf_checks.py').read()
exec(csrc.split("MIN=[")[0])
x=spf("RECESS"); o=pd.DataFrame(index=x.index)
o["nREC"]=x[["RECESS2","RECESS3","RECESS4"]].mean(axis=1)-x[["RECESS3","RECESS4","RECESS5"]].mean(axis=1).shift(1)
B=pd.concat([o,rate("BOND","nBDr"),qty("RCONSUM","nC")[["nC13"]],qty("RGDP","nYg")[["nYg_h0"]]],axis=1).reset_index()
d=d.merge(B,on="TIME",how="left")
Y,Y0,UN_,PI_,TB_,BD,REC,C_,NR_,RR_,SL_="nYq13","nYg_h0","nUNr13","nPIr13","nTBr13","nBDr13","nREC","nC13","nNR13","nRR13","nSL13"
allv=[Y,Y0,UN_,PI_,TB_,BD,REC,C_,NR_,RR_,SL_]; assert d[allv].notna().all().all(), d[allv].isna().sum()
X=np.column_stack([np.ones(len(d)),d[allv]]); print("R2 of F(1,4) on all eleven revisions: %.2f"%(1-(d.F-X@np.linalg.lstsq(X,d.F,rcond=None)[0]).var()/d.F.var()))
print("corr of F(1,4) with each:",{k:round(float(d.F.corr(d[k])),2) for k in allv})
SPEC={
 "0 no conditioning":                                   [],
 "1 GDP growth":                                        [Y],
 "2 GDP growth, incl. current quarter":                 [Y0,Y],
 "3 GDP growth, unemployment, inflation":               [Y,UN_,PI_],
 "4 GDP growth, unemployment, inflation, T-bill":       [Y,UN_,PI_,TB_],
 "5 as 4 plus bond yield":                              [Y,UN_,PI_,TB_,BD],
 "6 GDP growth, recession probability":                 [Y,REC],
 "7 private demand: consumption, investment":           [C_,NR_,RR_],
 "8 GDP growth, state and local spending":              [Y,SL_],
 "9 all eleven revisions":                              allv,
}
rng=np.random.default_rng(262626); title,rest,pcs=MODELS["B_FAVAR"]; rows=[]; keep={}
for sp,RS in SPEC.items():
    for mn,mv in MEAS3.items():
        cols=RS+["FEDGOV","F"]+rest+[mv]+pcs; irf,_=minnesota_irf(d[cols].to_numpy(float),4,0.2,2500)
        r={"identification":sp,"inequality":mn,"n":len(cols)}
        for s,tag in [(cols.index("FEDGOV"),"surprise"),(cols.index("F"),"news")]:
            for v,lab in [(mv,"ineq"),("C_ndsv","c"),("GDP","y"),("FEDGOV","g"),("x10YBOND","rate")]:
                z=irf[:,:,cols.index(v),s]; q=np.percentile(z,[16,50,84],axis=0)
                for kk in (0,1,2,4,8,12,16): r[f"{tag}_{lab}_h{kk}"],r[f"{tag}_{lab}_lo_h{kk}"],r[f"{tag}_{lab}_hi_h{kk}"]=q[1,kk],q[0,kk],q[2,kk]
                r[f"{tag}_{lab}_prob_pos_h0"]=(z[:,0]>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_4"]=(z[:,:5].sum(1)>0).mean(); r[f"{tag}_{lab}_prob_pos_cum_0_8"]=(z[:,:9].sum(1)>0).mean()
        rows.append(r)
        if mn=="standard deviation": keep[sp]=(cols,irf)
        print(f"{sp[:38]:38s} {mn[:4]:4s} | ineq h0 {r['news_ineq_h0']:+.2f}[{r['news_ineq_lo_h0']:+.2f},{r['news_ineq_hi_h0']:+.2f}] h2 {r['news_ineq_h2']:+.2f} rises {r['news_ineq_prob_pos_cum_0_4']:.2f} | C h0 {r['news_c_h0']:+.2f} h4 {r['news_c_h4']:+.2f}[{r['news_c_lo_h4']:+.2f},{r['news_c_hi_h4']:+.2f}] h8 {r['news_c_h8']:+.2f}[{r['news_c_lo_h8']:+.2f},{r['news_c_hi_h8']:+.2f}] falls {1-r['news_c_prob_pos_cum_0_4']:.2f}/{1-r['news_c_prob_pos_cum_0_8']:.2f} | Y h4 {r['news_y_h4']:+.2f} h8 {r['news_y_h8']:+.2f} | G h4 {r['news_g_h4']:+.2f} h8 {r['news_g_h8']:+.2f} | rate rises {r['news_rate_prob_pos_cum_0_4']:.2f} || surprise ineq h4 {r['surprise_ineq_h4']:+.2f} falls {1-r['surprise_ineq_prob_pos_cum_0_4']:.2f}",flush=True)
    pd.DataFrame(rows).to_csv('Tables/Table_FAVAR_SPF_Identifications.csv',index=False)
names=list(SPEC)
for part,sel in [(1,names[:5]),(2,names[5:])]:
    fig,ax=plt.subplots(len(sel),5,figsize=(17,3.1*len(sel)+0.2),squeeze=False)
    for r_,sp in enumerate(sel):
        cols,irf=keep[sp]; s=cols.index("F")
        for cc,v in enumerate(["FEDGOV","GDP","C_ndsv","x10YBOND"]): panel(ax[r_,cc],irf[:,:,cols.index(v),s],NAME[v])
        panel(ax[r_,4],irf[:,:,cols.index(MEAS3["standard deviation"]),s],"Inequality (standard deviation)")
        ax[r_,0].text(0,1.05,f"FAVAR, news shock, F(1,4) ordered after SPF revisions: {sp[2:]}",transform=ax[r_,0].transAxes,ha='left',va='bottom',fontsize=12,fontweight='bold').set_in_layout(False)
    fig.tight_layout(h_pad=2.6,rect=(0,0,1,0.97)); fig.savefig(f'Figures/FAVAR_SPF_identifications_{part}.png',dpi=130); plt.close(fig)
print("done")
