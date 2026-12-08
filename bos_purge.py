"""Fiscal news F(1,4) purged of the Philadelphia Fed Business Outlook Survey (BOS) expectations.

The BOS asks manufacturers each month about conditions now and six months ahead; it is published in the third
week of the month. For SPF quarter t (answers collected mid-quarter) we use the survey of the FIRST month of the
quarter, published before SPF forecasters answer. Diffusion indexes (Data/bos/bos_dif.csv):
 GAF future general activity, GAC current general activity, NOF future new orders, NEF future employment.
Slide BVAR and FAVAR. Output: Tables/bos_purge.csv, Figures/bos_purge_*.png (future activity only).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

bos = pd.read_csv("Data/bos/bos_dif.csv")
bos["month"] = pd.to_datetime(bos.DATE, format="%b-%y")
bos.loc[bos.month > pd.Timestamp("2060-01-01"), "month"] -= pd.DateOffset(years=100)
bos = bos.set_index("month")
rows = []
for y in range(1981, 2020):
    for q in range(1, 5):
        m1 = pd.Timestamp(year=y, month=3 * (q - 1) + 1, day=1)
        rows.append({"TIME": pd.Timestamp(year=y, month=3 * q, day=1), **{f"bos_{c}": bos.loc[m1, c] for c in ("GAF", "GAC", "NOF", "NEF")},
                     "bos_dGAF": bos.loc[m1, "GAF"] - bos.loc[m1 - pd.DateOffset(months=3), "GAF"]})
Q = pd.DataFrame(rows)
SPECS = {"baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
         "BOS future activity": ["bos_GAF"],
         "BOS future activity + its 3-month change": ["bos_GAF", "bos_dGAF"],
         "BOS future + current activity": ["bos_GAF", "bos_GAC"],
         "BOS future activity, new orders, employment": ["bos_GAF", "bos_NOF", "bos_NEF"]}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(Q, on="TIME", how="left")
    if tag == "bvar": print("correlations with the SPF GDP forecast:", d0[["FY", "bos_GAF", "bos_GAC", "bos_NOF", "bos_NEF"]].corr().FY.round(2).to_dict())
    for name, regs in SPECS.items():
        d = d0.copy(); y = d.F.to_numpy(float)
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
        t = b / np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * (e @ e) / (len(y) - X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, first_stage=", ".join(f"{r[4:] if r.startswith('bos_') else r} {v:+.2f} (t {w:+.1f})" for r, v, w in zip(regs, b[1:], t[1:])),
                   R2=round(1 - e.var() / y.var(), 2), cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2],
                   cons_q8=q(c, 8)[1], P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(news["GDP"], 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(), P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name == "BOS future activity":
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"bos_purge_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"bos_purge_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/bos_purge.csv", index=False)
pd.set_option("display.width", 330); pd.set_option("display.max_columns", 40); pd.set_option("display.max_colwidth", 80)
print(res.T.to_string())
