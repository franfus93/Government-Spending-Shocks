"""The 10-year real rate after a news shock, with the monthly Cleveland Fed series and different within-quarter timing.

SPF forecasts (which date the news) are collected around the middle of the quarter's second month.
 average : mean of the three months of the quarter (as in the slides so far)
 month 2 : the survey month
 month 3 : the last month of the quarter, after the news is out
Baseline BVAR with the real rate in place of the 10-year Treasury rate, with PCE inflation added; 1982Q1-2019Q4.
Output: Tables/real_rate_monthly_timing.csv, Figures/real_rate_monthly_*.png
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B

B.OUT = "Figures"
m = pd.read_csv("Data/REAINTRATREARAT10Y_monthly.csv"); m.columns = ["DATE", "R"]
m["DATE"] = pd.to_datetime(m.DATE); m["R"] = pd.to_numeric(m.R, errors="coerce"); m = m.dropna()
m["TIME"] = pd.to_datetime(dict(year=m.DATE.dt.year, month=3 * m.DATE.dt.quarter, day=1))
m["pos"] = (m.DATE.dt.month - 1) % 3 + 1
qd = m.groupby("TIME").R.mean().rename("RR_avg").to_frame()
for k in (1, 2, 3):
    qd[f"RR_m{k}"] = m[m.pos == k].set_index("TIME").R
d = B.load_data()
f = pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy()
f["TIME"] = pd.to_datetime(f.sasdate, format="%m/%d/%Y"); f["INF"] = 400 * np.log(f.PCECTPI.astype(float)).diff()
d = d.merge(f[["TIME", "INF"]], on="TIME", how="left").merge(qd.reset_index(), on="TIME", how="left")
dr = d[d.RR_avg.notna()].reset_index(drop=True)
print(f"sample {dr.TIME.min().date()} to {dr.TIME.max().date()}; quarterly average vs file used so far: max abs diff {np.abs(dr.RR_avg - dr.RR10).max():.3f}")
rows = []
for v, lab in (("RR_avg", "quarterly average"), ("RR_m2", "second month (survey month)"), ("RR_m3", "third month (after the survey)")):
    news, sur = B.irfs(dr, [v if x == "x10YBOND" else x for x in B.EXTRAS] + ["INF"], "C_SD_LNCONS_SA")
    z = news[v]
    r = dict(real_rate=lab)
    for h in (0, 1, 2, 4, 8):
        lo, md, hi = np.percentile(z[:, h], [16, 50, 84]); r[f"q{h}"] = f"{md:+.3f} [{lo:+.3f}, {hi:+.3f}]"; r[f"P_q{h}"] = round((z[:, h] > 0).mean(), 2)
    r["P_first_year"] = round((z[:, :5].sum(1) > 0).mean(), 2)
    r["ineq_q0"] = round(np.median(news["C_SD_LNCONS_SA"][:, 0]), 3); r["P_ineq_year1"] = round((news["C_SD_LNCONS_SA"][:, :5].sum(1) > 0).mean(), 2)
    r["infl_q0"] = round(np.median(news["INF"][:, 0]), 3); r["P_cons_falls_year1"] = round((news["C_ndsv"][:, :5].sum(1) < 0).mean(), 2)
    r["P_surprise_ineq_falls"] = round((sur["C_SD_LNCONS_SA"][:, :5].sum(1) < 0).mean(), 2)
    rows.append(r)
    B.figure([(news["FEDGOV"], "Government Spending"), (news["INF"], "Inflation"), (z, "10-Year Real Rate"),
              (news["C_SD_LNCONS_SA"], "Consumption Inequality")], f"real_rate_monthly_{v}.png", ncols=4)
res = pd.DataFrame(rows); res.to_csv("Tables/real_rate_monthly_timing.csv", index=False)
pd.set_option("display.width", 250); print(res.T.to_string())
