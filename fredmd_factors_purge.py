"""Fiscal news F(1,4) purged of monthly FRED-MD factors dated before the SPF forecasts.

Monthly factors: FRED-MD series transformed with the McCracken-Ng codes, outliers removed, principal components
with the EM algorithm for missing values (same routines as the FRED-QD factors of the FAVAR), 1978M1-2019M12.
For SPF quarter t (answers collected mid-quarter) the conditioning set is one of:
 - "last month":    the factors in the last month of quarter t-1 (all series released before the survey closes);
 - "three months":  the factors in each of the three months of quarter t-1;
 - "first month of t": the factors in the first month of quarter t (NOT strictly predetermined: several series
                    for that month are released after the survey deadline).
Caveats: current-vintage (revised) data; loadings estimated on the full sample.
Slide BVAR and FAVAR. Output: Tables/fredmd_factors_purge.csv, Figures/fredmd_factors_purge_*.png.
"""
import os, sys, io, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

src = open("test_macro_orthogonality.py").read()
ns = {"np": np, "pd": pd}
exec(src[src.index("def prepare_missing"):src.index('print("\\n=== Estimating factors')], ns)

raw = pd.read_csv("Data/FRED-MD.csv", index_col=0, parse_dates=True)
codes = pd.read_csv("Data/FRED-MD_tcodes.csv").set_index("variable").fred_md
CODE = {"none": 1, "1st-diff": 2, "2nd-diff": 3, "log": 4, "log-diff": 5, "log-2nd-diff": 6, "pct-ch-diff": 7}
tcode = np.array([CODE[codes[c]] for c in raw.columns], float)
raw = raw.loc["1977-11-01":"2019-12-01"]
with contextlib.redirect_stdout(io.StringIO()):
    yt = ns["prepare_missing"](raw.to_numpy(float), tcode)[2:]
    yt = ns["remove_outliers"](yt)
    fac = ns["factors_em"](yt, 8, jj=2, DEMEAN=2)
K = fac.shape[1]
fm = pd.DataFrame(fac, index=raw.index[2:], columns=[f"MF{i + 1}" for i in range(K)])
Xs = (yt - np.nanmean(yt, 0)) / np.nanstd(yt, 0)
share = [np.nanmean([np.corrcoef(fm.iloc[:, k][~np.isnan(Xs[:, j])], Xs[:, j][~np.isnan(Xs[:, j])])[0, 1] ** 2
                     for j in range(Xs.shape[1])]) for k in range(K)]
print(f"monthly factors: {K} selected by the information criterion; average R2 on the series: {np.round(share, 3).tolist()}")

rows = []
for y in range(1981, 2020):
    for q in range(1, 5):
        m1 = pd.Timestamp(year=y, month=3 * (q - 1) + 1, day=1)
        r = {"TIME": pd.Timestamp(year=y, month=3 * q, day=1)}
        for lag, lab in ((1, "L1"), (2, "L2"), (3, "L3"), (0, "C0")):
            v = fm.loc[m1 - pd.DateOffset(months=lag)]
            r.update({f"{c}_{lab}": v[c] for c in fm.columns})
        rows.append(r)
Q = pd.DataFrame(rows)
f = lambda k, labs: [f"MF{i + 1}_{l}" for i in range(k) for l in labs]
SETS = {
    "baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
    "3 factors, last month of t-1": f(3, ["L1"]),
    f"{K} factors, last month of t-1": f(K, ["L1"]),
    "3 factors, three months of t-1": f(3, ["L1", "L2", "L3"]),
    f"{K} factors, three months of t-1": f(K, ["L1", "L2", "L3"]),
    "3 factors, first month of t": f(3, ["C0"]),
    f"{K} factors, first month of t": f(K, ["C0"]),
}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(Q, on="TIME", how="left")
    for name, regs in SETS.items():
        d = d0.copy()
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b, *_ = np.linalg.lstsq(X, d.F.to_numpy(float), rcond=None)
        e = d.F.to_numpy(float) - X @ b
        n, k = X.shape
        r2 = 1 - e.var() / d.F.var()
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, yv, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, n_regressors=len(regs), R2=round(r2, 2),
                   adj_R2=round(1 - (1 - r2) * (n - 1) / (n - k), 2), corr_with_baseline=round(np.corrcoef(e, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(yv, 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name.endswith("last month of t-1") or name.endswith("three months of t-1"):
            slug = name.replace(",", "").replace(" ", "_").replace("-", "")
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"fredmd_factors_purge_{tag}_{slug}_news.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/fredmd_factors_purge.csv", index=False)
pd.set_option("display.width", 300); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
