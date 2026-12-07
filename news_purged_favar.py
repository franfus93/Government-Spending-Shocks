# Purged news (F(1,4) net of the 4-quarter SPF GDP forecast) in the paper's FAVAR:
# [G, news, GDP, (consumption), surplus, bond yield, inequality, PC1-PC5], 1981Q4-2019Q4.
import io, contextlib
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','mathtext.fontset':'cm','font.size':11})
rng=np.random.default_rng(1212)
src=open("test_macro_orthogonality.py").read(); a,b=src.index("def prepare_missing"),src.index("# ── 3.")
with contextlib.redirect_stdout(io.StringIO()):
    ns={"np":np,"pd":pd,"DATA_DIR":"Data"}; exec(src[a:b],ns)
fac=ns["factor"]; assert len(fac)==len(d)
PCS=[f"PC{k}" for k in range(1,6)]
for k in range(5): d[PCS[k]]=fac[:,k]
d["F_purged_FY"],_=purge(d.F.to_numpy(),np.column_stack([d.FY]))
d["C5010x"]=100*d.C_5010_LNCONS_SA
MEAS={"standard deviation":"C_SD_LNCONS_SA","50-10 gap":"C5010x","Gini":"GINI","90-10 gap":"C_9010_LNCONS_SA"}
def cols_for(news,cons,mv): return ["FEDGOV",news,"GDP"]+(["CONS"] if cons else [])+["SUR","x10YBOND",mv]+PCS
rows=[]; keep={}
for news,nl in [("F","F(1,4)"),("F_purged_FY","F(1,4) purged")]:
    for cons in (False,True):
        for mn,mv in MEAS.items():
            for p in (4,3,2):
                cols=cols_for(news,cons,mv)
                irf=bvar_irf(d[cols].to_numpy(float),p,False,5000 if p==4 else 2000)
                row={"news":nl,"with_consumption":cons,"inequality":mn,"lags":p,"n":len(cols)}
                if irf is None: row["note"]="no stable posterior draws"; rows.append(row); continue
                x=irf[:,:,cols.index(mv),1]; q=np.percentile(x,[16,50,84],axis=0); sd=d[mv].diff().std()
                for k in (0,1,2,4): row[f"ineq_h{k}"],row[f"ineq_lo_h{k}"],row[f"ineq_hi_h{k}"]=q[1,k],q[0,k],q[2,k]
                row["ineq_h0_in_sd"]=q[1,0]/sd; row["ineq_prob_pos_h0"]=(x[:,0]>0).mean(); row["ineq_prob_pos_cum_0_4"]=(x[:,:5].sum(1)>0).mean()
                row["surprise_ineq_prob_neg_cum_0_4"]=(irf[:,:5,cols.index(mv),0].sum(1)<0).mean()
                for v,lab in [("GDP","y"),("FEDGOV","g")]+([("CONS","c")] if cons else []):
                    z=irf[:,:,cols.index(v),1]; row[f"{lab}_h0"],row[f"{lab}_h4"],row[f"{lab}_h8"]=[np.median(z[:,k]) for k in (0,4,8)]
                    row[f"{lab}_prob_neg_cum_0_4"]=(z[:,:5].sum(1)<0).mean(); row[f"{lab}_prob_neg_cum_0_8"]=(z[:,:9].sum(1)<0).mean()
                rows.append(row)
                if p==4 and news=="F_purged_FY" and cons and mn in ("standard deviation","50-10 gap"): keep[mn]=(cols,irf)
                print(f"{nl:14s} cons={cons!s:5s} {mn:18s} p={p} ineq h0 {q[1,0]:+.2f}[{q[0,0]:+.2f},{q[2,0]:+.2f}] ({row['ineq_h0_in_sd']:+.2f} sd) P>0 h0 {row['ineq_prob_pos_h0']:.2f} cum {row['ineq_prob_pos_cum_0_4']:.2f} | surprise falls {row['surprise_ineq_prob_neg_cum_0_4']:.2f} | "
                      +(f"C h0 {row['c_h0']:+.2f} h4 {row['c_h4']:+.2f} h8 {row['c_h8']:+.2f} P(C<0) 0-4 {row['c_prob_neg_cum_0_4']:.2f} 0-8 {row['c_prob_neg_cum_0_8']:.2f} | " if cons else "")
                      +f"P(Y<0) {row['y_prob_neg_cum_0_4']:.2f} | G h4 {row['g_h4']:+.2f} P(G>0) {1-row['g_prob_neg_cum_0_8']:.2f}",flush=True)
pd.DataFrame(rows).to_csv('Tables/Table_News_Purged_FAVAR.csv',index=False)
h=np.arange(HOR); LAB={"FEDGOV":"Government Spending","GDP":"Real GDP","CONS":"Aggregate Consumption","x10YBOND":"Bond Yield"}
fig,ax=plt.subplots(2,5,figsize=(17,6.2))
for r,(mn,(cols,irf)) in enumerate(keep.items()):
    for c,v in enumerate(["FEDGOV","GDP","CONS","x10YBOND",MEAS[mn]]):
        qq=np.percentile(irf[:,:,cols.index(v),1],[5,16,50,84,95],axis=0); a_=ax[r,c]
        a_.fill_between(h,qq[0],qq[4],color=(0,0,1),alpha=0.10,linewidth=0); a_.fill_between(h,qq[1],qq[3],color=(0,0,1),alpha=0.20,edgecolor='k',linewidth=0.6)
        a_.plot(h,qq[2],'k-.',lw=1.5); a_.axhline(0,color='r',lw=1); a_.set_xlim(0,HOR-1)
        a_.set_xlabel(LAB.get(v,"Inequality: "+mn),fontsize=12); a_.yaxis.set_major_formatter(matplotlib.ticker.FormatStrFormatter('%.2f'))
    ax[r,0].set_title(f"FAVAR with purged news, inequality = {mn}",loc='left',fontsize=13,fontweight='bold')
fig.tight_layout(); fig.savefig('Figures/IRF_news_purged_FAVAR.png',dpi=140)
