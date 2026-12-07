"""
var_consumption_news.py
Response of aggregate consumption to a government spending news shock across
VAR specifications. Bayesian VAR with Jeffreys prior and Cholesky identification
(surprise = shock 1, news = shock 2), as in main_var.m.

Every specification in the grid is estimated and written to
Tables/Table_Consumption_News_Grid.csv; none is dropped.
"""
import itertools, sys
import numpy as np
import pandas as pd
from scipy.stats import invwishart

HOR = 17
DRAWS = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
rng = np.random.default_rng(12345)

d = pd.read_excel("Data/data.xlsx", sheet_name="Import")
d = d[d.TIME.notna()].reset_index(drop=True)
defl = d.USAGDPDEFQISMEI / 100
d["C_PCE"] = 100 * np.log(d.DPCERA3M086SBEA)          # real PCE index
d["C_ND"] = 100 * np.log(d.PCEND / defl)              # real nondurables
d["C_DG"] = 100 * np.log(d.PCEDG / defl)              # real durables


def bvar_irf(y, p, trend, draws):
    """Posterior draws of Cholesky IRFs: array (draws, hor, variable, shock)."""
    T, n = y.shape
    Y = y[p:]
    X = np.hstack([np.ones((T - p, 1))] + ([np.arange(1, T - p + 1)[:, None]] if trend else [])
                  + [y[p - l:T - l] for l in range(1, p + 1)])
    k = X.shape[1]
    nd = 1 + int(trend)
    XtXi = np.linalg.inv(X.T @ X)
    B = XtXi @ X.T @ Y
    S = (Y - X @ B).T @ (Y - X @ B)
    Lx = np.linalg.cholesky(XtXi)
    out = np.empty((draws, HOR, n, n))
    i = tries = 0
    while i < draws:
        tries += 1
        if tries > 50 * draws:
            return None
        Sig = invwishart.rvs(df=T - p - n * p - 1, scale=S, random_state=rng)
        Ls = np.linalg.cholesky(Sig)
        PI = B + Lx @ rng.standard_normal((k, n)) @ Ls.T
        A = np.zeros((n * p, n * p))
        A[:n] = PI[nd:].T
        A[n:, :-n] = np.eye(n * (p - 1))
        if np.max(np.abs(np.linalg.eigvals(A))) >= 1:
            continue
        M = np.eye(n * p)
        for h in range(HOR):
            out[i, h] = M[:n, :n] @ Ls
            M = M @ A
        i += 1
    return out


CONS = {"total (CONS)": "CONS", "real PCE index": "C_PCE", "nondurables": "C_ND", "durables": "C_DG"}
NEWS = {"F(1,4)": "F", "n(1,4)": "N", "F2": "F2"}
SAMPLES = {"1981Q4-2019Q4": ("1981-12-01", "2019-12-01"),
           "1981Q4-2007Q4": ("1981-12-01", "2007-12-01"),
           "1984Q1-2019Q4": ("1984-03-01", "2019-12-01")}
SYSTEMS = {"medium": ["GDP", None, "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS", "CSCICP03USM665S"],
           "small": ["GDP", None, "SUR", "x10YBOND"]}
LAGS = [2, 3, 4]
TREND = [False, True]

rows = []
grid = list(itertools.product(CONS, NEWS, SAMPLES, SYSTEMS, LAGS, TREND))
for g, (c, nw, smp, sysn, p, tr) in enumerate(grid):
    cols = ["FEDGOV", NEWS[nw]] + [CONS[c] if v is None else v for v in SYSTEMS[sysn]] + ["C_SD_LNCONS_SA"]
    a, b = SAMPLES[smp]
    y = d[(d.TIME >= a) & (d.TIME <= b)][cols].to_numpy(float)
    irf = bvar_irf(y, p, tr, DRAWS)
    row = dict(consumption=c, news=nw, sample=smp, system=sysn, lags=p, trend=tr)
    if irf is None:
        row["note"] = "no stable draws"
        rows.append(row); continue
    ic, ii, ig = cols.index(CONS[c]), len(cols) - 1, cols.index("GDP")
    cn = irf[:, :, ic, 1]            # consumption to news
    q = np.percentile(cn, [16, 50, 84], axis=0)
    for h in (0, 2, 4, 8, 12, 16):
        row[f"c_med_h{h}"] = q[1, h]
    row["c_min_med_0_8"] = q[1, :9].min()
    row["c_any_h_band_below0"] = bool((q[2] < 0).any())
    row["c_any_h_band_above0"] = bool((q[0] > 0).any())
    row["c_prob_neg_h0"] = (cn[:, 0] < 0).mean()
    row["c_prob_neg_h4"] = (cn[:, 4] < 0).mean()
    row["c_prob_neg_cum_0_4"] = (cn[:, :5].sum(1) < 0).mean()
    row["c_prob_neg_cum_0_8"] = (cn[:, :9].sum(1) < 0).mean()
    ineq = irf[:, :, ii, 1]
    row["ineq_prob_pos_cum_0_4"] = (ineq[:, :5].sum(1) > 0).mean()
    row["ineq_s_prob_neg_cum_0_4"] = (irf[:, :5, ii, 0].sum(1) < 0).mean()
    row["gdp_prob_neg_cum_0_4"] = (irf[:, :5, ig, 1].sum(1) < 0).mean()
    row["g_med_h8"] = np.median(irf[:, 8, 0, 1])
    rows.append(row)
    if g % 40 == 0:
        print(g, len(grid), flush=True)

pd.DataFrame(rows).to_csv("Tables/Table_Consumption_News_Grid.csv", index=False)
print("done", len(rows))
