"""A two-indicator, real-time cleaning of fiscal news F(1,4): economic slack and household sentiment.

Both regressors were known to SPF forecasters before they answered (around the middle of the quarter's second month):
 - capacity utilisation in manufacturing for the last month of the previous quarter, as published at the time
   (Philadelphia Fed real-time data set, vintage of the first month of the quarter; Data/realtime/cumMvMd.xlsx);
 - University of Michigan consumer sentiment for the first month of the quarter (never revised; FRED-MD).
Slide BVAR and FAVAR, both shocks, plus the Forni-Gambetti informational sufficiency test
(shocks on 1-4 lags of each of the first 7 FRED-QD factors, 10% level).
Output: Tables/two_indicator_cleaning.csv, Figures/two_indicator_*.png.
"""
import os, sys, io, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
from scipy.stats import f as fdist
import slides_bvar as B, slides_favar as V

cu = pd.read_excel("Data/realtime/cumMvMd.xlsx").set_index("DATE")
md = pd.read_csv("Data/FRED-MD.csv", index_col=0, parse_dates=True)
rows = []
for y in range(1981, 2020):
    for q in range(1, 5):
        m1 = 3 * (q - 1) + 1
        s = cu[f"CUM{str(y)[2:]}M{m1}"].dropna()
        assert pd.Period(s.index[-1].replace(":", "-"), "M") == pd.Period(f"{y}-{m1:02d}", "M") - 1
        prev = pd.Timestamp(year=y, month=m1, day=1) - pd.offsets.MonthBegin(1)
        rows.append(dict(TIME=pd.Timestamp(year=y, month=3 * q, day=1), CU_rt=float(s.iloc[-1]), CU_revised=md.CUMFNS[prev],
                         SENT=md.UMCSENTx[pd.Timestamp(year=y, month=m1, day=1)]))
Q = pd.DataFrame(rows)
print(f"real-time vs revised capacity utilisation: correlation {np.corrcoef(Q.CU_rt, Q.CU_revised)[0, 1]:.2f}")

with contextlib.redirect_stdout(io.StringIO()):
    src = open("test_macro_orthogonality.py").read()
    ns = {"np": np, "pd": pd, "DATA_DIR": "Data"}
    exec(src[src.index("def prepare_missing"):src.index("# ── 3.")], ns)
FAC = ns["factor"][:, :7]

def sufficiency(M, d, cols):
    """Number of rejections at 10% (of 28) for the surprise and the news shock."""
    y = d[cols].to_numpy(float); p = M.LAGS
    Bm, S, df, _, X, Y = M.posterior(y, p)
    eta = (Y - X @ Bm) @ np.linalg.inv(np.linalg.cholesky(S / (df - len(cols) - 1))).T
    rej = {}
    for name, j in (("surprise", cols.index("FEDGOV")), ("news", cols.index("F_cl"))):
        e = eta[:, j]; n = 0
        for k in range(7):
            for L in range(1, 5):
                Z = np.column_stack([np.ones(len(e) - 4)] + [FAC[p + 4 - l:len(FAC) - l, k] for l in range(1, L + 1)])
                ee = e[4:]; u = ee - Z @ np.linalg.lstsq(Z, ee, rcond=None)[0]
                F = ((ee - ee.mean()) @ (ee - ee.mean()) - u @ u) / L / (u @ u / (len(ee) - L - 1))
                n += fdist.sf(F, L, len(ee) - L - 1) < 0.10
        rej[name] = int(n)
    return rej

SPECS = {"baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
         "slack + sentiment, real time": ["CU_rt", "SENT"],
         "slack + sentiment, revised capacity utilisation": ["CU_revised", "SENT"],
         "slack only, real time": ["CU_rt"], "sentiment only": ["SENT"]}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(Q, on="TIME", how="left")
    assert len(FAC) == len(d0)
    cols = M.columns(M.EXTRAS, "C_SD_LNCONS_SA")
    for name, regs in SPECS.items():
        d = d0.copy(); y = d.F.to_numpy(float)
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
        t = b / np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * (e @ e) / (len(y) - X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        suff = sufficiency(M, d, cols)
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s, g = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"], news["GDP"]
        out.append(dict(model=tag.upper(), cleaning=name, first_stage=", ".join(f"{r} {v:+.2f} (t {w:+.1f})" for r, v, w in zip(regs, b[1:], t[1:])),
                   R2=round(1 - e.var() / y.var(), 2), cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2],
                   cons_q8=q(c, 8)[1], cons_q8_lo=q(c, 8)[0], cons_q8_hi=q(c, 8)[2],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q4=q(g, 4)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q0_hi=q(i, 0)[2], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(), P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean(),
                   sufficiency_rejections_news=suff["news"], sufficiency_rejections_surprise=suff["surprise"]))
        if name == "slack + sentiment, real time":
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"two_indicator_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"two_indicator_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/two_indicator_cleaning.csv", index=False)
pd.set_option("display.width", 320); pd.set_option("display.max_columns", 40); pd.set_option("display.max_colwidth", 60)
print(res.T.to_string())
