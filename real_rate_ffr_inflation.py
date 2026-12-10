"""The real rate as the fed funds rate minus inflation, after a news shock. Baseline BVAR, 1981Q4-2019Q4.

A. Built from the responses, with inflation added to the VAR (headline PCE, headline CPI, core CPI):
     realised   r_h = i_h - pi_h
     ex ante 1q r_h = i_h - pi_{h+1}
     ex ante 1y r_h = i_h - mean(pi_{h+1..h+4})
B. Built beforehand and entered as a variable in place of the 10-year Treasury rate:
     fed funds minus year-on-year PCE inflation; fed funds minus SPF expected CPI inflation over the next 4 quarters.
Output: Tables/real_rate_ffr_inflation.csv, Figures/real_rate_ffr_inflation.png
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B

B.OUT = "Figures"
d = B.load_data()
f = pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy()
f["TIME"] = pd.to_datetime(f.sasdate, format="%m/%d/%Y")
for nm, col in (("PCE", "PCECTPI"), ("CPI", "CPIAUCSL"), ("CORE", "CPILFESL")):
    lp = np.log(f[col].astype(float)); f["INF_" + nm] = 400 * lp.diff(); f["YOY_" + nm] = 100 * lp.diff(4)
cp = pd.read_excel("Data/SPF_Median_CPI_Level.xlsx")
cp["TIME"] = pd.to_datetime(dict(year=cp.YEAR, month=3 * cp.QUARTER, day=1)); cp["EPI"] = cp[["CPI3", "CPI4", "CPI5", "CPI6"]].mean(1)
d = d.merge(f[["TIME"] + [c for c in f.columns if c.startswith(("INF_", "YOY_"))]], on="TIME", how="left").merge(cp[["TIME", "EPI"]], on="TIME", how="left")
d["RR_yoy"] = d.FED_FUNDS - d.YOY_PCE; d["RR_spf"] = d.FED_FUNDS - d.EPI
rows = []
def add(block, spec, z):
    r = dict(block=block, real_rate=spec)
    for h in (0, 1, 2, 4, 8, 12):
        lo, md, hi = np.percentile(z[:, h], [16, 50, 84]); r[f"q{h}"] = f"{md:+.3f} [{lo:+.3f}, {hi:+.3f}]"; r[f"P{h}"] = round((z[:, h] > 0).mean(), 2)
    r["P_year1"] = round((z[:, :5].sum(1) > 0).mean(), 2); r["P_2y"] = round((z[:, :9].sum(1) > 0).mean(), 2); rows.append(r)
B.HOR = 22
panels = []
for nm in ("PCE", "CPI", "CORE"):
    news, _ = B.irfs(d, B.EXTRAS + ["INF_" + nm], "C_SD_LNCONS_SA")
    i, p = news["FED_FUNDS"], news["INF_" + nm]
    real = i[:, :17] - p[:, :17]; ex1 = i[:, :17] - p[:, 1:18]
    ex4 = i[:, :17] - np.mean([p[:, k:k + 17] for k in range(1, 5)], axis=0)
    add(f"A in-VAR, {nm}", "inflation itself", p[:, :17]); add(f"A in-VAR, {nm}", "realised: i - pi", real)
    add(f"A in-VAR, {nm}", "ex ante, next quarter", ex1); add(f"A in-VAR, {nm}", "ex ante, next 4 quarters", ex4)
    if nm == "PCE": panels = [(i[:, :17], "Fed Funds Rate"), (p[:, :17], "Inflation"), (real, "Fed Funds minus Inflation"), (ex4, "Fed Funds minus Expected Inflation (1 Year)")]
B.HOR = 17
for v, lab in (("RR_yoy", "fed funds - year-on-year PCE inflation"), ("RR_spf", "fed funds - SPF expected inflation (1y)")):
    dd = d[d[v].notna()].reset_index(drop=True)
    news, _ = B.irfs(dd, [v if x == "x10YBOND" else x for x in B.EXTRAS], "C_SD_LNCONS_SA")
    add("B variable", lab, news[v])
B.figure(panels, "real_rate_ffr_inflation.png", ncols=4)
res = pd.DataFrame(rows); res.to_csv("Tables/real_rate_ffr_inflation.csv", index=False)
pd.set_option("display.width", 300); pd.set_option("display.max_colwidth", 45)
print(res[["block", "real_rate", "q0", "q1", "q2", "q4", "q8", "q12", "P0", "P1", "P2", "P4", "P8", "P_year1", "P_2y"]].to_string(index=False))
