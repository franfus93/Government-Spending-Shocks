"""Candidate figure for the data real-rate slide: the baseline VAR with the Cleveland Fed 10-year real rate
(in place of the 10-year Treasury rate) and PCE inflation added. News shock.
Output: Figures/real_rate_best_plot.png and printed summary."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B

B.OUT = "Figures"
d = B.load_data()
f = pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy()
f["TIME"] = pd.to_datetime(f.sasdate, format="%m/%d/%Y")
f["INF"] = 400 * np.log(f.PCECTPI.astype(float)).diff()
d = d.merge(f[["TIME", "INF"]], on="TIME", how="left")
dr = d[d.RR10.notna()].reset_index(drop=True)
extras = ["RR10" if v == "x10YBOND" else v for v in B.EXTRAS]
for lab, ex in (("real rate only (current slide)", extras), ("real rate + inflation", extras + ["INF"])):
    news, _ = B.irfs(dr, ex, "C_SD_LNCONS_SA")
    print(lab)
    for v, nm in (("RR10", "10-year real rate"), ("FED_FUNDS", "fed funds"), ("C_ndsv", "consumption"), ("C_SD_LNCONS_SA", "inequality")) + ((("INF", "inflation"),) if "INF" in ex else ()):
        B.report(nm, news[v])
    if "INF" in ex:
        B.figure([(news["FEDGOV"], "Government Spending"), (news["INF"], "Inflation"), (news["RR10"], "10-Year Real Rate"),
                  (news["C_SD_LNCONS_SA"], "Consumption Inequality")], "real_rate_best_plot.png", ncols=4)
