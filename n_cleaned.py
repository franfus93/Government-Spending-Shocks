"""Forecast revision n(1,3) as the news variable, cleaned of the SPF GDP growth forecast and its revision.
Slide BVAR and FAVAR. Output: Tables/n_cleaned.csv, Figures/n_cleaned_*.png (for the level + revision cleaning)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

CLEANINGS = {"n, unadjusted": [], "n cleaned: GDP forecast + revision": ["FY", "nY"], "n cleaned: GDP forecast revision only": ["nY"]}
rows = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data()
    for name, regs in CLEANINGS.items():
        d = d0.copy()
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b = np.linalg.lstsq(X, d.N, rcond=None)[0]
        d["N_cl"] = d.N - X @ b
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA", news="N_cl")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, y, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        rows.append(dict(model=tag.upper(), news_variable=name, coefs=" ".join(f"{x:+.2f}" for x in b[1:]),
                   R2=round(1 - d.N_cl.var() / d.N.var(), 2), corr_n_FY=round(np.corrcoef(d.N, d.FY)[0, 1], 2),
                   corr_n_nY=round(np.corrcoef(d.N, d.nY)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(y, 0)[1], spending_q8=q(news["FEDGOV"], 8)[1],
                   ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q0_hi=q(i, 0)[2], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if regs == ["FY", "nY"]:
            M.LABELS["N_cl"] = "$n_t(1,3)$, cleaned"
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"n_cleaned_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"n_cleaned_{tag}_surprise.png", ncols=ncols)
out = pd.DataFrame(rows).round(3)
out.to_csv("Tables/n_cleaned.csv", index=False)
pd.set_option("display.width", 250); pd.set_option("display.max_columns", 40)
print(out.T.to_string())
