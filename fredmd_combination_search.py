"""Search over combinations of predetermined FRED-MD indicators for cleaning F(1,4).

Candidates: the 15 indicators of fredmd_purge.py. Every subset of 1 to 6 indicators is used to clean F(1,4);
for each, responses are computed at the posterior mean of the slide BVAR and FAVAR (no simulation).
A subset "passes" if, in BOTH models and cumulated over the first year (quarters 0-4):
  news: consumption < 0, inequality > 0, fed funds rate > 0;   surprise: inequality < 0.
Score = the weakest of the four results relative to the baseline cleaning (1 = as strong as the baseline),
taking the weaker of the two models. The best subsets of each size are then estimated with the full posterior.
Output: Tables/fredmd_combination_search.csv (all subsets), Tables/fredmd_combination_top.csv (full posterior).
"""
import os, sys, io, contextlib, itertools
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

with contextlib.redirect_stdout(io.StringIO()):
    src = open("fredmd_purge.py").read()
    ns = {"__file__": os.path.abspath("fredmd_purge.py")}
    exec(src[:src.index("SETS = {")], ns)
Q, CAND = ns["Q"], ns["TIMELY"] + ns["SLOW"]
MAXK, TOP_PER_SIZE = 6, 3

def point(M, y):
    """Cholesky responses at the posterior mean: array (horizon, variable, shock)."""
    n, p = y.shape[1], M.LAGS
    Bm, S, df, *_ = M.posterior(y, p)
    L = np.linalg.cholesky(S / (df - n - 1))
    A = np.zeros((n * p, n * p)); A[:n] = Bm[:n * p].T; A[n:, :-n] = np.eye(n * (p - 1))
    out = np.empty((5, n, n)); Mm = np.eye(n * p)
    for h in range(5):
        out[h] = Mm[:n, :n] @ L; Mm = Mm @ A
    return out

models = {}
for tag, M in (("bvar", B), ("favar", V)):
    d = M.load_data().merge(Q, on="TIME", how="left")
    cols = M.columns(M.EXTRAS, "C_SD_LNCONS_SA")
    models[tag] = (M, d, cols, d[cols].to_numpy(float), [cols.index(v) for v in ("F_cl", "FEDGOV", "C_ndsv", "C_SD_LNCONS_SA", "FED_FUNDS")])
yF = models["bvar"][1].F.to_numpy(float); Xc = models["bvar"][1][CAND].to_numpy(float); n_obs = len(yF)

def stats(resid):
    r = {}
    for tag, (M, d, cols, Y, (jF, jG, jC, jI, jR)) in models.items():
        Y2 = Y.copy(); Y2[:, jF] = resid
        z = point(M, Y2).sum(0)
        r[tag] = np.array([-z[jC, jF], z[jI, jF], z[jR, jF], -z[jI, jG]])   # all four should be positive
    return r

base = stats(models["bvar"][1].F_cl.to_numpy(float))
rows = []
for k in range(1, MAXK + 1):
    for S in itertools.combinations(range(len(CAND)), k):
        X = np.column_stack([np.ones(n_obs), Xc[:, S]])
        e = yF - X @ np.linalg.lstsq(X, yF, rcond=None)[0]
        st = stats(e)
        rel = np.minimum(st["bvar"] / base["bvar"], st["favar"] / base["favar"])
        rows.append(dict(size=k, indicators=" ".join(CAND[j][2:] for j in S), R2=1 - e.var() / yF.var(),
                         passes=bool((rel > 0).all()), score=rel.min(),
                         cons=rel[0], ineq_news=rel[1], fed_funds=rel[2], ineq_surprise=rel[3]))
res = pd.DataFrame(rows)
res.round(3).to_csv("Tables/fredmd_combination_search.csv", index=False)
print(f"{len(res)} subsets; {res.passes.sum()} pass all four sign checks in both models ({100 * res.passes.mean():.1f}%)")
print(res.groupby("size").agg(subsets=("passes", "size"), passing=("passes", "sum"), share=("passes", "mean"), best_score=("score", "max")).round(3).to_string())
ok = res[res.passes]
print("share of passing subsets that include each indicator (vs share among all subsets):")
print(pd.DataFrame({"passing": [ok.indicators.str.split().apply(lambda s: c[2:] in s).mean() for c in CAND],
                    "all": [res.indicators.str.split().apply(lambda s: c[2:] in s).mean() for c in CAND]}, index=[c[2:] for c in CAND]).round(2).to_string())
print("which single result fails most often:", (res[["cons", "ineq_news", "fed_funds", "ineq_surprise"]] <= 0).mean().round(2).to_dict())

top = pd.concat([ok[ok["size"] == k].nlargest(TOP_PER_SIZE, "score") for k in range(1, MAXK + 1)])
print("best subsets by size (point estimates, relative to baseline):"); print(top.round(2).to_string(index=False))
out = []
for _, r in top.iterrows():
    regs = ["m_" + v for v in r.indicators.split()]
    for tag, (M, d, cols, Y, _) in models.items():
        dd = d.copy(); X = np.column_stack([np.ones(n_obs)] + [dd[v] for v in regs])
        dd["F_cl"] = yF - X @ np.linalg.lstsq(X, yF, rcond=None)[0]
        news, sur = M.irfs(dd, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), size=r["size"], indicators=r.indicators, R2=round(r.R2, 2),
                        cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2],
                        P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), ineq_q0=q(i, 0)[1],
                        P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                        P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                        P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
full = pd.DataFrame(out).round(3)
full.to_csv("Tables/fredmd_combination_top.csv", index=False)
pd.set_option("display.width", 300); pd.set_option("display.max_columns", 40); pd.set_option("display.max_colwidth", 70)
print(full.to_string(index=False))
