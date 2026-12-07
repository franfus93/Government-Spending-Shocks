"""
news_distant_and_proxy.py
Two further constructions of the government spending news shock.

(A) Distant-horizon SPF news, 1981Q4-2008Q4, using the forecasts by horizon in
    the Ascari et al. (2023) replication file: forecasts for quarters 3-4 ahead,
    with and without controlling for the near-term forecasts.
(B) Ramey's defence news as an external instrument (proxy SVAR) in the baseline
    VAR, 1981Q4-2019Q4, with a wild bootstrap.

Output: Tables/Table_News_Distant.csv, Tables/Table_News_Proxy.csv
"""
import sys
import numpy as np
import pandas as pd

sys.argv = ["x", "1"]
exec(open("var_consumption_news.py").read().split("CONS = {")[0])     # d, bvar_irf, HOR
rng = np.random.default_rng(777)
INEQ = "C_SD_LNCONS_SA"
MACRO = ["GDP", "CONS", "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS", "CSCICP03USM665S"]

# ---------------------------------------------------------------- (A)
a = pd.read_excel("Data/1-s2.0-S0304393222001404-mmc2.xlsx", sheet_name="data")
a = a.rename(columns={a.columns[0]: "q"})
a["TIME"] = pd.PeriodIndex(a.q.str.upper(), freq="Q").to_timestamp(how="end").to_period("M").to_timestamp()
for c in ["f0", "f1", "f2", "f3", "f4", "F02", "F12", "F14", "F24", "F34"]:
    a[c] = 400 * a[c]
a["n_far"] = (a.f2 + a.f3) - (a.f3.shift(1) + a.f4.shift(1))        # revision for quarters t+2, t+3
m = d.merge(a[["TIME", "f0", "f1", "f2", "f3", "f4", "F02", "F12", "F14", "F24", "F34", "n_far", "pdvmily"]], on="TIME", how="inner")
m = m[(m.TIME >= "1981-12-01") & (m.TIME <= "2008-12-01")].dropna(subset=["F34"]).reset_index(drop=True)
print("distant-horizon sample:", m.TIME.iloc[0].date(), m.TIME.iloc[-1].date(), len(m),
      "| corr(F14 here, F in data.xlsx) = %.2f" % np.corrcoef(m.F14, m.F)[0, 1])

SM = ["GDP", "CONS", "SUR", "x10YBOND"]
A = {
 "F(1,4), this sample":                         (["FEDGOV", "F14"], "F14"),
 "F(2,4)":                                      (["FEDGOV", "F24"], "F24"),
 "F(3,4)":                                      (["FEDGOV", "F34"], "F34"),
 "F(3,4) after forecasts for quarters 0-2":     (["FEDGOV", "F02", "F34"], "F34"),
 "4-quarter-ahead forecast after quarters 0-3": (["FEDGOV", "F02", "f3", "f4"], "f4"),
 "revision for quarters 2-3 ahead":             (["FEDGOV", "n_far"], "n_far"),
}
rowsA = []
for sysname, rest, p in [("medium, 2 lags", MACRO, 2), ("small, 4 lags", SM, 4), ("small, 2 lags", SM, 2)]:
    for name, (head, nw) in A.items():
        cols = head + rest + [INEQ]
        df = m.dropna(subset=cols)
        irf = bvar_irf(df[cols].to_numpy(float), p, False, 2000)
        r = {"system": sysname, "news": name, "T": len(df)}
        if irf is None:
            r["note"] = "no stable posterior draws"
            rowsA.append(r); print(sysname, name, "no stable posterior draws", flush=True); continue
        s = cols.index(nw)
        for v, lab in [("CONS", "c"), ("GDP", "y"), ("FEDGOV", "g"), (INEQ, "ineq")]:
            x = irf[:, :, cols.index(v), s]
            qq = np.percentile(x, [16, 50, 84], axis=0)
            for h in (0, 2, 4, 8):
                r[f"{lab}_h{h}"], r[f"{lab}_lo_h{h}"], r[f"{lab}_hi_h{h}"] = qq[1, h], qq[0, h], qq[2, h]
            r[f"{lab}_prob_neg_cum_0_4"] = (x[:, :5].sum(1) < 0).mean()
        rowsA.append(r)
        print(f"{sysname:15s} {name:44s} C " + " ".join(f"h{h} {r[f'c_h{h}']:+.2f}[{r[f'c_lo_h{h}']:+.2f},{r[f'c_hi_h{h}']:+.2f}]" for h in (0, 2, 4, 8))
              + f" | P(C<0) {r['c_prob_neg_cum_0_4']:.2f} P(Y<0) {r['y_prob_neg_cum_0_4']:.2f} P(ineq>0) {1-r['ineq_prob_neg_cum_0_4']:.2f} | G h4 {r['g_h4']:+.2f} h8 {r['g_h8']:+.2f}", flush=True)
pd.DataFrame(rowsA).to_csv("Tables/Table_News_Distant.csv", index=False)

# ---------------------------------------------------------------- (B)
def var_ols(y, p):
    T, n = y.shape
    X = np.hstack([np.ones((T - p, 1))] + [y[p - l:T - l] for l in range(1, p + 1)])
    B = np.linalg.lstsq(X, y[p:], rcond=None)[0]
    return B, y[p:] - X @ B


def proxy_irf(y, z, p, purge_g):
    B, u = var_ols(y, p)
    n = y.shape[1]
    zz = z[p:] - z[p:].mean()
    if purge_g:                                   # instrument orthogonal to the surprise (spending) innovation
        zz = zz - u[:, 0] * (u[:, 0] @ zz) / (u[:, 0] @ u[:, 0])
    Sig = u.T @ u / (len(u) - B.shape[0])
    b = u.T @ zz / len(u)
    b = b / np.sqrt(b @ np.linalg.solve(Sig, b))  # one-s.d. shock
    A = np.zeros((n * p, n * p)); A[:n] = B[1:].T; A[n:, :-n] = np.eye(n * (p - 1))
    out = np.empty((HOR, n)); M = np.eye(n * p)
    for h in range(HOR):
        out[h] = M[:n, :n] @ b; M = M @ A
    # first-stage F of each reduced-form residual on the instrument
    Fst = [(np.corrcoef(u[:, j], zz)[0, 1] ** 2) / (1 - np.corrcoef(u[:, j], zz)[0, 1] ** 2) * (len(u) - 2) for j in range(n)]
    return out, B, u, np.array(Fst)


cols = ["FEDGOV", "F"] + MACRO + [INEQ]
y = d[cols].to_numpy(float); p = 4; n = len(cols)
rowsB = []
for zname in ["news", "RAMEY"]:
    z = d[zname].to_numpy(float) / d[zname].std()
    for purge in (False, True):
        point, B, u, Fst = proxy_irf(y, z, p, purge)
        boot = []
        for _ in range(2000):
            eta = rng.choice([-1.0, 1.0], size=len(u))
            ys = y.copy()
            for t in range(p, len(y)):
                x = np.concatenate([[1.0]] + [ys[t - l] for l in range(1, p + 1)])
                ys[t] = x @ B + u[t - p] * eta[t - p]
            zs = z.copy(); zs[p:] = z[p:] * eta
            boot.append(proxy_irf(ys, zs, p, purge)[0])
        boot = np.array(boot)
        r = {"instrument": f"Ramey defence news ({zname} column, {(d[zname] != 0).sum()} non-zero quarters)",
             "orthogonal_to_spending_innovation": purge,
             "first_stage_F_news_residual": Fst[1], "first_stage_F_spending_residual": Fst[0], "first_stage_F_max": Fst.max()}
        for v, lab in [("CONS", "c"), ("GDP", "y"), ("FEDGOV", "g"), ("F", "news"), (INEQ, "ineq")]:
            j = cols.index(v); qq = np.percentile(boot[:, :, j], [16, 84], axis=0)
            for h in (0, 2, 4, 8):
                r[f"{lab}_h{h}"], r[f"{lab}_lo_h{h}"], r[f"{lab}_hi_h{h}"] = point[h, j], qq[0, h], qq[1, h]
            r[f"{lab}_boot_share_neg_cum_0_4"] = (boot[:, :5, j].sum(1) < 0).mean()
        rowsB.append(r)
        print(f"proxy {zname:5s} purge={purge!s:5s} F-stat: news resid {Fst[1]:.1f}, G resid {Fst[0]:.1f}, max {Fst.max():.1f} ({cols[Fst.argmax()]}) | C "
              + " ".join(f"h{h} {r[f'c_h{h}']:+.2f}[{r[f'c_lo_h{h}']:+.2f},{r[f'c_hi_h{h}']:+.2f}]" for h in (0, 2, 4, 8))
              + f" | ineq h0 {r['ineq_h0']:+.2f}[{r['ineq_lo_h0']:+.2f},{r['ineq_hi_h0']:+.2f}] h2 {r['ineq_h2']:+.2f} | Y h0 {r['y_h0']:+.2f} h4 {r['y_h4']:+.2f} | G h0 {r['g_h0']:+.2f} h8 {r['g_h8']:+.2f} | SPF news h0 {r['news_h0']:+.2f}", flush=True)
pd.DataFrame(rowsB).to_csv("Tables/Table_News_Proxy.csv", index=False)
