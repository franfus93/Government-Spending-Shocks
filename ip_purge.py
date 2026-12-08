"""Fiscal news F(1,4) purged of industrial production growth in the two months before the SPF forecasts.

Real-time data: Philadelphia Fed real-time data set, total industrial production, monthly vintages
(Data/realtime/iptMvMd.xlsx). The vintage of month M holds data through month M-1.
SPF forecasts for quarter t are collected around the middle of the quarter's second month.
 - "first-month vintage" (conservative): data through the last month of the previous quarter;
 - "second-month vintage": data through the first month of the current quarter (released about mid-month,
   so some forecasters may not have seen it).
Slide BVAR and FAVAR. Output: Tables/ip_purge.csv and Figures/ip_purge_*.png (first-month vintage, two-month growth).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

x = pd.read_excel("Data/realtime/iptMvMd.xlsx").set_index("DATE")

def ip_growth(year, quarter, vintage_month_in_quarter):
    """Log growth (x100) of IP in the latest two months of the vintage: (total, latest month, month before)."""
    vm = 3 * (quarter - 1) + vintage_month_in_quarter
    s = x[f"IPT{str(year)[2:]}M{vm}"].dropna()
    l = 100 * np.log(s.to_numpy(float)[-3:])
    last = pd.Period(s.index[-1].replace(":", "-"), "M"); assert last == pd.Period(f"{year}-{vm:02d}", "M") - 1, (year, quarter, last)
    return l[2] - l[0], l[2] - l[1], l[1] - l[0]

rows = []
for y in range(1981, 2020):
    for q in range(1, 5):
        a, b = ip_growth(y, q, 1), ip_growth(y, q, 2)
        rows.append(dict(TIME=pd.Timestamp(year=y, month=3 * q, day=1), IP2_v1=a[0], IPa_v1=a[1], IPb_v1=a[2], IP2_v2=b[0]))
ip = pd.DataFrame(rows)

CLEANINGS = {
    "baseline: GDP forecast + revision": ["FY", "nY"],
    "IP, 2 months, first-month vintage": ["IP2_v1"],
    "IP, each month separately, first-month vintage": ["IPa_v1", "IPb_v1"],
    "IP, 2 months, second-month vintage": ["IP2_v2"],
}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(ip, on="TIME", how="left")
    for name, regs in CLEANINGS.items():
        d = d0.copy()
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b, *_ = np.linalg.lstsq(X, d.F, rcond=None)
        e = d.F - X @ b
        se = np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * e.var(ddof=X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, yv, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, coefs=" ".join(f"{v:+.2f}" for v in b[1:]),
                   tstats=" ".join(f"{v:+.1f}" for v in (b / se)[1:]), R2=round(1 - e.var() / d.F.var(), 2),
                   corr_with_baseline=round(np.corrcoef(e, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(yv, 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if regs == ["IP2_v1"]:
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"ip_purge_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"ip_purge_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/ip_purge.csv", index=False)
pd.set_option("display.width", 250); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
