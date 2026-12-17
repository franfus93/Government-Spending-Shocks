"""
why_static_purge_works.py
Decomposes the impact response of consumption (and GDP, inequality) to the statically purged news shock.
VAR(4), OLS, with spending, the GDP growth forecast FY, F(1,4), GDP, consumption (ND + S), bond yield, consumer
confidence, S&P 500, unemployment and inequality (s.d.). The innovation of the purged series F - b*FY is, to a close
approximation, u_F - b*u_FY, where u are the reduced-form innovations (after removing the spending innovation).
The impact response of a variable x to a one-s.d. purged-news shock is then
    [cov(u_x, u_F) - b*cov(u_x, u_FY)] / sd(u_F - b*u_FY)
i.e. a "spending forecast" part and a "growth forecast" part. b = 1.63 (static slope); b = 1 (share); b = in-VAR value.
Output: Tables/Table_Why_Static_Purge_Works.csv
"""
import warnings; warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
s=open('impact_consumption_search.py').read(); exec(s[s.index("import warnings"):s.index("mv=\"C_SD_LNCONS_SA\"; p=4")])
mv="C_SD_LNCONS_SA"; cols=["FEDGOV","FYm","F","GDP","C_ndsv","x10YBOND","CSCICP03USM665S","SP500","UNRATE",mv]; p=4
y=d[cols].to_numpy(float); T=len(y); X=np.hstack([np.ones((T-p,1))]+[y[p-l:T-l] for l in range(1,p+1)]); u=y[p:]-X@np.linalg.lstsq(X,y[p:],rcond=None)[0]
u=u-np.outer(u[:,0],(u[:,0]@u)/(u[:,0]@u[:,0])); u[:,0]=0          # remove the spending (surprise) innovation
uF,uY=u[:,cols.index("F")],u[:,cols.index("FYm")]; n=len(u); cov=lambda a,b:(a@b)/n
b_static=bb[1]; b_invar=cov(uF,uY)/cov(uY,uY)
print("static slope (levels) %.2f | slope between the innovations (what the in-VAR ordering uses) %.2f | corr of the two innovations %.2f"%(b_static,b_invar,cov(uF,uY)/np.sqrt(cov(uF,uF)*cov(uY,uY))))
print("s.d. of innovations: F %.2f, FY %.2f | level correlation of F and FY %.2f"%(np.sqrt(cov(uF,uF)),np.sqrt(cov(uY,uY)),d.F.corr(d.FYm)))
rows=[]
for lab,b in [("in-VAR (estimated on innovations)",b_invar),("0.45 (dynamic slope)",0.45),("1 (spending share)",1.0),("1.63 (static purge)",b_static)]:
    e=uF-b*uY; sd=np.sqrt(cov(e,e)); r={"weight on GDP forecast":lab,"b":b,"share of shock variance from growth-forecast innovations":(b*b*cov(uY,uY)-0*1)/cov(e,e),"corr of shock with growth-forecast innovation":cov(e,uY)/(sd*np.sqrt(cov(uY,uY)))}
    for v,l in [("C_ndsv","consumption"),("GDP","GDP"),(mv,"inequality"),("SP500","S&P 500")]:
        ux=u[:,cols.index(v)]; r[f"{l}: spending-forecast part"]=cov(ux,uF)/sd; r[f"{l}: growth-forecast part"]=-b*cov(ux,uY)/sd; r[f"{l}: total impact"]=cov(ux,e)/sd
    rows.append(r)
t=pd.DataFrame(rows); t.to_csv('Tables/Table_Why_Static_Purge_Works.csv',index=False); pd.set_option("display.width",300)
print(t[["weight on GDP forecast","share of shock variance from growth-forecast innovations","corr of shock with growth-forecast innovation"]].round(2).to_string(index=False))
for l in ("consumption","GDP","inequality"):
    print(t[["weight on GDP forecast",f"{l}: spending-forecast part",f"{l}: growth-forecast part",f"{l}: total impact"]].round(3).to_string(index=False))
ux=u[:,cols.index("C_ndsv")]; print("corr of consumption innovation with F innovation %.2f, with FY innovation %.2f"%(cov(ux,uF)/np.sqrt(cov(ux,ux)*cov(uF,uF)),cov(ux,uY)/np.sqrt(cov(ux,ux)*cov(uY,uY))))
