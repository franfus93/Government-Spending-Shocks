"""
news_purged_inequality_grid.py
Response of consumption inequality to a news shock cleaned of SPF GDP forecasts,
across constructions of the cleaned shock, inequality measures, lags and samples.
Every specification is written to Tables/Table_News_Purged_Inequality_Grid.csv.
"""
import itertools
import numpy as np, pandas as pd
exec(open('news_gdp_forecast_purge.py').read().split("C = {")[0])     # d with forecasts, purge, bvar_irf
rng = np.random.default_rng(99)
d["F_purged_cur"], _ = purge(d.F.to_numpy(), np.column_stack([d.Y_now, d.FY]))
d["F_purged_FY"], _ = purge(d.F.to_numpy(), np.column_stack([d.FY]))
d["C9010x"] = d.C_9010_LNCONS_SA

NEWS = {
 "F purged (current and lagged GDP forecasts)": (["F_purged"], "F_purged", False),
 "F purged (current GDP forecasts)":            (["F_purged_cur"], "F_purged_cur", False),
 "F purged (4-quarter GDP forecast only)":      (["F_purged_FY"], "F_purged_FY", False),
 "F minus GDP forecast":                        (["F_rel"], "F_rel", False),
 "F after GDP forecasts":                       (["Y_now", "FY", "F"], "F", False),
 "F after GDP forecasts, GDP and consumption":  (["Y_now", "FY", "GDP", "CONS", "F"], "F", True),
 "n after GDP forecast revisions":              (["nY_now", "nY", "N"], "N", False),
 "n after GDP forecast revisions, GDP and consumption": (["nY_now", "nY", "GDP", "CONS", "N"], "N", True),
}
INEQS = {"standard deviation": "C_SD_LNCONS_SA", "Gini": "GINI", "90-10": "C9010x"}
SAMPLES = {"1981Q4-2019Q4": ("1981-12-01", "2019-12-01"), "1981Q4-2007Q4": ("1981-12-01", "2007-12-01"),
           "1984Q1-2019Q4": ("1984-03-01", "2019-12-01")}
rows = []
grid = list(itertools.product(NEWS, INEQS, SAMPLES, [2, 3, 4]))
for g, (nw, iq, smp, p) in enumerate(grid):
    head, shock, act_first = NEWS[nw]
    rest = MACRO[2:] if act_first else MACRO
    cols = ["FEDGOV"] + head + rest + [INEQS[iq]]
    a, b = SAMPLES[smp]
    df = d[(d.TIME >= a) & (d.TIME <= b)]
    irf = bvar_irf(df[cols].to_numpy(float), p, False, 1000)
    r = dict(news=nw, inequality=iq, sample=smp, lags=p)
    if irf is None:
        r["note"] = "no stable posterior draws"; rows.append(r); continue
    s = cols.index(shock); x = irf[:, :, -1, s]
    sd = df[INEQS[iq]].diff().std()                                   # scale: s.d. of quarterly changes
    q = np.percentile(x, [16, 50, 84], axis=0)
    for h in (0, 1, 2, 3, 4):
        r[f"ineq_h{h}"], r[f"ineq_lo_h{h}"], r[f"ineq_hi_h{h}"] = q[1, h], q[0, h], q[2, h]
    r["ineq_h0_in_sd_units"] = q[1, 0] / sd
    r["ineq_prob_pos_h0"] = (x[:, 0] > 0).mean()
    r["ineq_prob_pos_cum_0_2"] = (x[:, :3].sum(1) > 0).mean()
    r["ineq_prob_pos_cum_0_4"] = (x[:, :5].sum(1) > 0).mean()
    r["ineq_quarters_band_above_0"] = int((q[0, :9] > 0).sum())
    c = irf[:, :, cols.index("CONS"), s]
    r["c_h0"], r["c_h4"] = np.median(c[:, 0]), np.median(c[:, 4])
    r["c_prob_neg_cum_0_4"] = (c[:, :5].sum(1) < 0).mean()
    r["g_prob_pos_cum_0_8"] = (irf[:, :9, 0, s].sum(1) > 0).mean()
    r["ineq_surprise_prob_neg_cum_0_4"] = (irf[:, :5, -1, 0].sum(1) < 0).mean()
    rows.append(r)
    if g % 30 == 0: print(g, len(grid), flush=True)
pd.DataFrame(rows).to_csv("Tables/Table_News_Purged_Inequality_Grid.csv", index=False)
print("done")
