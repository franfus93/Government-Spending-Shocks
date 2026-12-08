"""News variable = residual of F(1,4) on its own lags, computed before the VAR.
Variants: AR(1), AR(4), and AR(4) together with the baseline GDP-forecast terms. The first p quarters are lost.
Slide BVAR and FAVAR. Output: Tables/f_own_lags.csv, Figures/f_own_lags_*.png (AR(4))."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

SPECS = {"baseline (no own lags; GDP forecast + revision)": (0, ["FY", "nY"]), "raw F(1,4), no cleaning": (0, []),
         "residual of AR(1)": (1, []), "residual of AR(4)": (4, []), "residual of AR(4) + GDP forecast + revision": (4, ["FY", "nY"])}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data()
    for name, (p, extra) in SPECS.items():
        d = d0.copy()
        X = np.column_stack([np.ones(len(d))] + [d.F.shift(l) for l in range(1, p + 1)] + [d[v] for v in extra])
        ok = ~np.isnan(X).any(1); y = d.F.to_numpy(float)
        b = np.linalg.lstsq(X[ok], y[ok], rcond=None)[0]
        d["F_cl"] = y - X @ b
        d = d[ok].reset_index(drop=True)
        e = d.F_cl.to_numpy(float)
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), news_variable=name, quarters=len(d), R2=round(1 - e.var() / d.F.var(), 2),
                   own_lag_coefs=" ".join(f"{v:+.2f}" for v in b[1:p + 1]), resid_autocorr=round(np.corrcoef(e[1:], e[:-1])[0, 1], 2),
                   corr_with_n=round(np.corrcoef(e, d.N)[0, 1], 2), corr_with_GDP_forecast=round(np.corrcoef(e, d.FY)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(news["GDP"], 0)[1], spending_q8=q(news["FEDGOV"], 8)[1],
                   ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(), P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name == "residual of AR(4)":
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"f_own_lags_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"f_own_lags_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/f_own_lags.csv", index=False)
pd.set_option("display.width", 320); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
