"""
news_gdp_forecast_purge.py
Government spending news cleaned of macroeconomic news, using SPF median
forecasts of real GDP (and the implied price forecasts). Baseline Bayesian VAR,
Jeffreys prior, 1981Q4-2019Q4. Output: Tables/Table_News_GDP_Purge.csv
"""
import sys, warnings
import numpy as np
import pandas as pd

warnings.filterwarnings("ignore")
sys.argv = ["x", "1"]
exec(open("var_consumption_news.py").read().split("CONS = {")[0])     # d, bvar_irf, HOR
rng = np.random.default_rng(31415)
INEQ = "C_SD_LNCONS_SA"
MACRO = ["GDP", "CONS", "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS", "CSCICP03USM665S"]

r = pd.read_excel("Data/SPF_Median_RGDP_Level.xlsx")
n = pd.read_excel("Data/SPF_Median_NGDP_Level.xlsx")
s = r.merge(n, on=["YEAR", "QUARTER"])
s["TIME"] = pd.to_datetime(dict(year=s.YEAR, month=3 * s.QUARTER, day=1))
lg = lambda a, b: 400 * np.log(s[a] / s[b])
s["Y_now"] = lg("RGDP2", "RGDP1")                                   # current-quarter growth nowcast
s["FY"] = lg("RGDP6", "RGDP2")                                      # expected growth, quarters 1-4 ahead
s["nY_now"] = lg("RGDP2", "RGDP1") - lg("RGDP3", "RGDP2").shift(1)  # revision, current quarter
s["nY"] = lg("RGDP5", "RGDP2") - lg("RGDP6", "RGDP3").shift(1)      # revision, quarters 1-3 ahead
for k in range(1, 7):
    s[f"P{k}"] = s[f"NGDP{k}"] / s[f"RGDP{k}"]
s["FP"] = lg("P6", "P2")                                            # expected inflation, quarters 1-4 ahead
s["nP"] = lg("P5", "P2") - lg("P6", "P3").shift(1)
s = s.rename(columns={"FP": "FPI"})
d = d.drop(columns=[c for c in ["FP"] if c in d]).merge(s[["TIME", "Y_now", "FY", "nY_now", "nY", "FPI", "nP"]], on="TIME", how="left")
assert d[["Y_now", "FY", "nY_now", "nY", "FPI", "nP"]].notna().all().all(), d[["Y_now","FY","nY_now","nY","FPI","nP"]].isna().sum()
print("corr(F, FY)=%.2f  corr(N, nY)=%.2f  corr(N, nY_now)=%.2f  corr(F, Y_now)=%.2f" % (
    d.F.corr(d.FY), d.N.corr(d.nY), d.N.corr(d.nY_now), d.F.corr(d.Y_now)))


def purge(y, X):
    X = np.column_stack([np.ones(len(X)), X])
    b = np.linalg.lstsq(X, y, rcond=None)[0]
    res = y - X @ b
    return res, 1 - res.var() / y.var()


lag = lambda c: d[c].shift(1).bfill().to_numpy()
d["F_purged"], r2F = purge(d.F.to_numpy(), np.column_stack([d.Y_now, d.FY, lag("Y_now"), lag("FY")]))
d["N_purged"], r2N = purge(d.N.to_numpy(), np.column_stack([d.nY_now, d.nY, lag("nY_now"), lag("nY")]))
d["F_rel"] = d.F - d.FY                                             # expected change in the spending share
print("R2 of F on GDP forecasts: %.2f | R2 of n on GDP forecast revisions: %.2f" % (r2F, r2N))

C = {
 "baseline F(1,4)":                                    (["FEDGOV", "F"] + MACRO + [INEQ], "F"),
 "baseline n(1,4)":                                    (["FEDGOV", "N"] + MACRO + [INEQ], "N"),
 "F after GDP forecasts":                              (["FEDGOV", "Y_now", "FY", "F"] + MACRO + [INEQ], "F"),
 "n after GDP forecast revisions":                     (["FEDGOV", "nY_now", "nY", "N"] + MACRO + [INEQ], "N"),
 "F after GDP and price forecasts":                    (["FEDGOV", "Y_now", "FY", "FPI", "F"] + MACRO + [INEQ], "F"),
 "n after GDP and price forecast revisions":           (["FEDGOV", "nY_now", "nY", "nP", "N"] + MACRO + [INEQ], "N"),
 "F purged of GDP forecasts":                          (["FEDGOV", "F_purged"] + MACRO + [INEQ], "F_purged"),
 "n purged of GDP forecast revisions":                 (["FEDGOV", "N_purged"] + MACRO + [INEQ], "N_purged"),
 "F minus GDP forecast (spending share)":              (["FEDGOV", "F_rel"] + MACRO + [INEQ], "F_rel"),
 "F after GDP forecasts, GDP and consumption":         (["FEDGOV", "Y_now", "FY", "GDP", "CONS", "F"] + MACRO[2:] + [INEQ], "F"),
 "n after GDP forecast revisions, GDP and consumption": (["FEDGOV", "nY_now", "nY", "GDP", "CONS", "N"] + MACRO[2:] + [INEQ], "N"),
}
rows = []
for p in (4, 2):
    for name, (cols, nw) in C.items():
        irf = bvar_irf(d[cols].to_numpy(float), p, False, 2000)
        row = {"specification": name, "lags": p, "n": len(cols)}
        if irf is None:
            row["note"] = "no stable posterior draws"; rows.append(row); print(p, name, "no stable draws", flush=True); continue
        sh = cols.index(nw)
        for v, lab in [("CONS", "c"), ("GDP", "y"), ("FEDGOV", "g"), (INEQ, "ineq"), ("x10YBOND", "bond")]:
            x = irf[:, :, cols.index(v), sh]
            q = np.percentile(x, [16, 50, 84], axis=0)
            for h in (0, 1, 2, 4, 8):
                row[f"{lab}_h{h}"], row[f"{lab}_lo_h{h}"], row[f"{lab}_hi_h{h}"] = q[1, h], q[0, h], q[2, h]
            row[f"{lab}_prob_neg_cum_0_4"] = (x[:, :5].sum(1) < 0).mean()
            row[f"{lab}_prob_neg_cum_0_8"] = (x[:, :9].sum(1) < 0).mean()
        row["ineq_prob_pos_h0"] = (irf[:, 0, cols.index(INEQ), sh] > 0).mean()
        rows.append(row)
        print(f"p={p} {name:52s} C " + " ".join(f"h{h} {row[f'c_h{h}']:+.2f}[{row[f'c_lo_h{h}']:+.2f},{row[f'c_hi_h{h}']:+.2f}]" for h in (0, 2, 4, 8))
              + f" | P(C<0) 0-4 {row['c_prob_neg_cum_0_4']:.2f} 0-8 {row['c_prob_neg_cum_0_8']:.2f} | P(Y<0) {row['y_prob_neg_cum_0_4']:.2f}"
              + f" | ineq h0 {row['ineq_h0']:+.2f}[{row['ineq_lo_h0']:+.2f},{row['ineq_hi_h0']:+.2f}] P>0 h0 {row['ineq_prob_pos_h0']:.2f} cum {1-row['ineq_prob_neg_cum_0_4']:.2f}"
              + f" | G h4 {row['g_h4']:+.2f} h8 {row['g_h8']:+.2f} P(G>0) {1-row['g_prob_neg_cum_0_8']:.2f} | bond h2 {row['bond_h2']:+.2f}", flush=True)
pd.DataFrame(rows).to_csv("Tables/Table_News_GDP_Purge.csv", index=False)
