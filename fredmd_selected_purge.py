"""Disciplined versions of the "all monthly indicators" cleaning of F(1,4).

Candidates: the 15 predetermined FRED-MD indicators of fredmd_purge.py (timely ones for the first month of the
quarter, slower ones for the last month of the previous quarter). Instead of using all 15:
 - BIC: the subset with the lowest BIC (exhaustive search over all subsets);
 - LASSO: penalty chosen by 10-fold cross-validation, then OLS on the selected indicators (post-LASSO);
 - slack and inflation: unemployment, capacity utilisation, 12-month CPI inflation (chosen a priori);
 - cross-fitted: coefficients estimated leaving out the block of years the observation belongs to (5 blocks),
   so that no observation is cleaned with coefficients fitted to itself.
Slide BVAR and FAVAR. Output: Tables/fredmd_selected_purge.csv, Figures/fredmd_selected_purge_*.png.
"""
import os, sys, io, contextlib, itertools
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
from sklearn.linear_model import LassoCV
import slides_bvar as B, slides_favar as V

with contextlib.redirect_stdout(io.StringIO()):
    src = open("fredmd_purge.py").read()
    ns = {"__file__": os.path.abspath("fredmd_purge.py")}
    exec(src[:src.index("SETS = {")], ns)
Q, CAND = ns["Q"], ns["TIMELY"] + ns["SLOW"]

def ols(X, y):
    X1 = np.column_stack([np.ones(len(y)), X]) if X.shape[1] else np.ones((len(y), 1))
    b, *_ = np.linalg.lstsq(X1, y, rcond=None)
    e = y - X1 @ b
    se = np.sqrt(np.diag(np.linalg.inv(X1.T @ X1)) * (e @ e) / (len(y) - X1.shape[1]))
    return b, b / se, e

def crossfit(X, y, blocks=5):
    e = np.empty(len(y)); idx = np.array_split(np.arange(len(y)), blocks)
    for hold in idx:
        tr = np.setdiff1d(np.arange(len(y)), hold)
        b = ols(X[tr], y[tr])[0]
        e[hold] = y[hold] - np.column_stack([np.ones(len(hold)), X[hold]]) @ b
    return e - e.mean()

d_ref = B.load_data().merge(Q, on="TIME", how="left")
y = d_ref.F.to_numpy(float); Xall = d_ref[CAND].to_numpy(float); n = len(y)
b, t, e = ols(Xall, y)
print("all 15 indicators:"); print(pd.DataFrame({"coef": b[1:], "t": t[1:]}, index=CAND).round(2).to_string())
best = (np.inf, ())
for k in range(0, len(CAND) + 1):
    for S in itertools.combinations(range(len(CAND)), k):
        ee = ols(Xall[:, S], y)[2]
        bic = n * np.log(ee @ ee / n) + (k + 1) * np.log(n)
        if bic < best[0]: best = (bic, S)
BIC = [CAND[j] for j in best[1]]
Z = (Xall - Xall.mean(0)) / Xall.std(0)
las = LassoCV(cv=10, random_state=0, max_iter=100000).fit(Z, y)
LASSO = [CAND[j] for j in np.flatnonzero(las.coef_)]
SLACK = ["m_UNRATE", "m_CUMFNS", "m_CPI_12"]
for lab, S in (("BIC", BIC), ("LASSO", LASSO), ("slack and inflation", SLACK)):
    bb, tt, _ = ols(d_ref[S].to_numpy(float), y)
    print(f"{lab}: " + ", ".join(f"{v} {c:+.2f} (t {s:+.1f})" for v, c, s in zip(S, bb[1:], tt[1:])))

SETS = {"baseline: SPF GDP forecast + revision (same survey)": (["FY", "nY"], False),
        "all 15 indicators": (CAND, False), "all 15 indicators, cross-fitted": (CAND, True),
        "BIC-selected": (BIC, False), "BIC-selected, cross-fitted": (BIC, True),
        "post-LASSO": (LASSO, False), "post-LASSO, cross-fitted": (LASSO, True),
        "slack and inflation": (SLACK, False), "slack and inflation, cross-fitted": (SLACK, True)}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(Q, on="TIME", how="left")
    for name, (regs, cf) in SETS.items():
        d = d0.copy(); X = d[regs].to_numpy(float)
        e = crossfit(X, y) if cf else ols(X, y)[2]
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, yv, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, n_regressors=len(regs), share_removed=round(1 - e.var() / d.F.var(), 2),
                   corr_with_baseline=round(np.corrcoef(e, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q0_lo=q(c, 0)[0], cons_q0_hi=q(c, 0)[2],
                   cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(yv, 0)[1], spending_q8=q(news["FEDGOV"], 8)[1],
                   ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name in ("BIC-selected", "post-LASSO", "slack and inflation"):
            slug = name.replace(" ", "_").replace("-", "_")
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"fredmd_selected_purge_{tag}_{slug}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"fredmd_selected_purge_{tag}_{slug}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/fredmd_selected_purge.csv", index=False)
pd.set_option("display.width", 320); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
