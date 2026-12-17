"""Empirical counterparts of the model's cumulative expected real rate after a news shock.

A. Inside the VAR: add inflation to the slide BVAR. The response of the ex-ante short real rate at horizon h is
   r_h = (fed funds response at h) - (inflation response at h+1); its running sum is the model's statistic.
   Rates are annualised, so the running sum is divided by 4 (quarterly units, as in the model).
B. From the SPF: expected real rates = median forecast of the 3-month T-bill rate minus median forecast of CPI
   inflation for the same quarter. RR_now: current quarter; RR_1y: average over t+1..t+4; RR_fwd: quarter t+4.
   Each replaces the 10-year Treasury rate in the slide BVAR.
Output: Tables/real_rate_support.csv, Figures/real_rate_support_*.png.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B

B.OUT = "Figures"
d = B.load_data()
f = pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy()
f["TIME"] = pd.to_datetime(f.sasdate, format="%m/%d/%Y")
for name, col in (("INF_CPI", "CPIAUCSL"), ("INF_PCE", "PCECTPI"), ("INF_GDP", "GDPCTPI")):
    f[name] = 400 * np.log(f[col].astype(float)).diff()
tb = pd.read_excel("Data/SPF_Median_TBILL_Level.xlsx"); cp = pd.read_excel("Data/SPF_Median_CPI_Level.xlsx")
s = tb.merge(cp, on=["YEAR", "QUARTER"])
s["TIME"] = pd.to_datetime(dict(year=s.YEAR, month=3 * s.QUARTER, day=1))
s["RR_now"] = s.TBILL2 - s.CPI2
s["RR_1y"] = s[["TBILL3", "TBILL4", "TBILL5", "TBILL6"]].mean(1) - s[["CPI3", "CPI4", "CPI5", "CPI6"]].mean(1)
s["RR_fwd"] = s.TBILL6 - s.CPI6
d = d.merge(f[["TIME", "INF_CPI", "INF_PCE", "INF_GDP"]], on="TIME", how="left").merge(s[["TIME", "RR_now", "RR_1y", "RR_fwd"]], on="TIME", how="left")
print("missing:", d[["INF_CPI", "INF_PCE", "INF_GDP", "RR_now", "RR_1y", "RR_fwd"]].isna().sum().to_dict())
q = lambda z: np.percentile(z, [16, 50, 84], axis=0)
rows = []

# A. model statistic inside the VAR
B.HOR = 42
for inf in ("INF_PCE", "INF_CPI", "INF_GDP"):
    news, _ = B.irfs(d, B.EXTRAS + [inf], "C_SD_LNCONS_SA")
    i, p = news["FED_FUNDS"], news[inf]
    r = i[:, :41] - p[:, 1:42]                      # ex-ante short real rate, annualised
    cum = np.cumsum(r, 1) / 4
    for h in (0, 1, 2, 4, 8):
        lo, md, hi = q(r[:, h]); rows.append(dict(block="A in-VAR", spec=inf, stat=f"real rate, quarter {h}", median=md, lo=lo, hi=hi, P_pos=(r[:, h] > 0).mean()))
    for H in (4, 8, 16, 40):
        lo, md, hi = q(cum[:, H]); rows.append(dict(block="A in-VAR", spec=inf, stat=f"running sum to quarter {H}", median=md, lo=lo, hi=hi, P_pos=(cum[:, H] > 0).mean()))
    for v, lab in ((i, "fed funds"), (p, "inflation")):
        for h in (0, 2, 4):
            lo, md, hi = q(v[:, h]); rows.append(dict(block="A in-VAR", spec=inf, stat=f"{lab}, quarter {h}", median=md, lo=lo, hi=hi, P_pos=(v[:, h] > 0).mean()))
    c = news["C_SD_LNCONS_SA"]; rows.append(dict(block="A in-VAR", spec=inf, stat="inequality, impact", median=q(c[:, 0])[1], lo=q(c[:, 0])[0], hi=q(c[:, 0])[2], P_pos=(c[:, 0] > 0).mean()))
    if inf == "INF_PCE":
        B.figure([(i[:, :41], "Fed Funds Rate"), (p[:, :41], "Inflation"), (r, "Short Real Rate"), (cum, "Running Sum of the Real Rate")],
                 "real_rate_support_invar.png", ncols=4)
B.HOR = 17
# B. SPF expected real rates
for v, lab in (("RR_now", "SPF real rate, current quarter"), ("RR_1y", "SPF expected real rate, next 4 quarters"), ("RR_fwd", "SPF expected real rate, 4 quarters ahead")):
    news, _ = B.irfs(d, [v if x == "x10YBOND" else x for x in B.EXTRAS], "C_SD_LNCONS_SA")
    z = news[v]
    for h in (0, 1, 2, 4, 8):
        lo, md, hi = q(z[:, h]); rows.append(dict(block="B SPF", spec=lab, stat=f"quarter {h}", median=md, lo=lo, hi=hi, P_pos=(z[:, h] > 0).mean()))
    rows.append(dict(block="B SPF", spec=lab, stat="sum over first year", median=np.median(z[:, :5].sum(1)), lo=np.nan, hi=np.nan, P_pos=(z[:, :5].sum(1) > 0).mean()))
    c = news["C_SD_LNCONS_SA"]; rows.append(dict(block="B SPF", spec=lab, stat="inequality, impact", median=q(c[:, 0])[1], lo=q(c[:, 0])[0], hi=q(c[:, 0])[2], P_pos=(c[:, 0] > 0).mean()))
    B.figure([(news["FEDGOV"], "Government Spending"), (z, "Expected Real Rate"), (c, "Consumption Inequality")], f"real_rate_support_spf_{v}.png")
res = pd.DataFrame(rows).round(3)
res.to_csv("Tables/real_rate_support.csv", index=False)
pd.set_option("display.width", 220); pd.set_option("display.max_rows", 200)
print(res.to_string(index=False))
