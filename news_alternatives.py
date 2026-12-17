"""
news_alternatives.py
Response of aggregate consumption to a government spending news shock under
alternative constructions of the news shock. Bayesian VAR, Jeffreys prior, 4 lags.
All candidates are reported in Tables/Table_News_Alternatives.csv.
"""
import io, contextlib, sys
import numpy as np
import pandas as pd

sys.argv = ["x", "1"]
exec(open("var_consumption_news.py").read().split("CONS = {")[0])     # data d, bvar_irf, HOR
DRAWS = 2000
rng = np.random.default_rng(2026)

# FRED-QD factors (same extraction as the informational sufficiency test)
src = open("test_macro_orthogonality.py").read()
a, b = src.index("def prepare_missing"), src.index("# ── 3.")
with contextlib.redirect_stdout(io.StringIO()):
    ns = {"np": np, "pd": pd, "DATA_DIR": "Data"}
    exec(src[a:b], ns)
fac = ns["factor"]
assert fac.shape[0] == len(d)
for k in range(fac.shape[1]):
    d[f"PC{k+1}"] = fac[:, k]

MACRO = ["GDP", "CONS", "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS", "CSCICP03USM665S"]
INEQ = "C_SD_LNCONS_SA"
PCS = [f"PC{k}" for k in range(1, 6)]


def purge(series, X):
    X = np.column_stack([np.ones(len(X)), X])
    return series - X @ np.linalg.lstsq(X, series, rcond=None)[0]


lagpc = d[PCS].shift(1).bfill().to_numpy()
d["N_clean_lagPC"] = purge(d.N.to_numpy(), lagpc)
d["N_clean_PC"] = purge(d.N.to_numpy(), np.column_stack([d[PCS].to_numpy(), lagpc]))
d["F_clean_PC"] = purge(d.F.to_numpy(), np.column_stack([d[PCS].to_numpy(), lagpc]))
d["RAMEY_news"] = d["news"]
fp = d[d.FP > 0]

# name: (ordered variable list, news variable, data frame)
C = {
 "baseline F(1,4)":                         (["FEDGOV", "F"] + MACRO + [INEQ], "F", d),
 "baseline n(1,4)":                         (["FEDGOV", "N"] + MACRO + [INEQ], "N", d),
 "F after GDP and consumption":             (["FEDGOV", "GDP", "CONS", "F"] + MACRO[2:] + [INEQ], "F", d),
 "n after GDP and consumption":             (["FEDGOV", "GDP", "CONS", "N"] + MACRO[2:] + [INEQ], "N", d),
 "F after all macro variables":             (["FEDGOV"] + MACRO + ["F", INEQ], "F", d),
 "n after all macro variables":             (["FEDGOV"] + MACRO + ["N", INEQ], "N", d),
 "F after 5 factors (FAVAR ordering)":      (["FEDGOV"] + PCS + ["F", "GDP", "CONS", INEQ], "F", d),
 "n after 5 factors (FAVAR ordering)":      (["FEDGOV"] + PCS + ["N", "GDP", "CONS", INEQ], "N", d),
 "n cleaned on lagged factors":             (["FEDGOV", "N_clean_lagPC"] + MACRO + [INEQ], "N_clean_lagPC", d),
 "n cleaned on current and lagged factors": (["FEDGOV", "N_clean_PC"] + MACRO + [INEQ], "N_clean_PC", d),
 "F cleaned on current and lagged factors": (["FEDGOV", "F_clean_PC"] + MACRO + [INEQ], "F_clean_PC", d),
 "Ramey defence news, ordered first":       (["RAMEY_news", "FEDGOV"] + MACRO + [INEQ], "RAMEY_news", d),
 "Fisher-Peters returns, ordered first (to 2008)": (["FP", "FEDGOV", "GDP", "CONS", "SUR", "x10YBOND", INEQ], "FP", fp),
}

rows = []
for name, (cols, nw, df) in C.items():
    irf = bvar_irf(df[cols].to_numpy(float), 4, False, DRAWS)
    s = cols.index(nw)
    r = {"specification": name, "T": len(df), "n": len(cols)}
    for v, lab in [("CONS", "c"), ("GDP", "y"), ("FEDGOV", "g"), (INEQ, "ineq")]:
        x = irf[:, :, cols.index(v), s]
        q = np.percentile(x, [16, 50, 84], axis=0)
        for h in (0, 1, 2, 4, 8):
            r[f"{lab}_h{h}"] = q[1, h]; r[f"{lab}_lo_h{h}"] = q[0, h]; r[f"{lab}_hi_h{h}"] = q[2, h]
        r[f"{lab}_prob_neg_cum_0_4"] = (x[:, :5].sum(1) < 0).mean()
        r[f"{lab}_prob_neg_cum_0_8"] = (x[:, :9].sum(1) < 0).mean()
    rows.append(r)
    print(f"{name:48s} C: " + " ".join(f"h{h} {r[f'c_h{h}']:+.2f}[{r[f'c_lo_h{h}']:+.2f},{r[f'c_hi_h{h}']:+.2f}]" for h in (0, 2, 4, 8))
          + f" | P(C<0) 0-4 {r['c_prob_neg_cum_0_4']:.2f} 0-8 {r['c_prob_neg_cum_0_8']:.2f}"
          + f" | P(ineq>0) 0-4 {1-r['ineq_prob_neg_cum_0_4']:.2f} | G h8 {r['g_h8']:+.2f} P(G>0)0-8 {1-r['g_prob_neg_cum_0_8']:.2f} | P(Y<0)0-4 {r['y_prob_neg_cum_0_4']:.2f}", flush=True)
pd.DataFrame(rows).to_csv("Tables/Table_News_Alternatives.csv", index=False)
