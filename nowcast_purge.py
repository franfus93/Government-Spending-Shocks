"""Fiscal news purged of the SPF nowcast of GDP growth instead of the four-quarter forecast.

The nowcast (SPF mean forecast of current-quarter real GDP growth, DRGDP2) mostly reflects data
already released, so it is close to predetermined with respect to news about the next four quarters.
Compares, in the slide BVAR and FAVAR, the baseline cleaning with three nowcast-based cleanings.
Output: Tables/nowcast_purge.csv
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

g = pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx")
g["TIME"] = pd.to_datetime(dict(year=g.YEAR, month=3 * g.QUARTER, day=1))
g["Y0"] = g.DRGDP2                                  # nowcast: growth in the current quarter
g["nY0"] = g.DRGDP2 - g.DRGDP3.shift(1)             # its revision: same quarter, forecast made one quarter earlier
g["FY_lag"] = (g.DRGDP3 + g.DRGDP4 + g.DRGDP5 + g.DRGDP6).shift(1)

CLEANINGS = {
    "baseline: 4q forecast + revision": ["FY", "nY"],
    "nowcast": ["Y0"],
    "nowcast + its revision": ["Y0", "nY0"],
    "nowcast + lagged 4q forecast": ["Y0", "FY_lag"],
}
rows = []
for model, M in (("BVAR", B), ("FAVAR", V)):
    d0 = M.load_data().merge(g[["TIME", "Y0", "nY0", "FY_lag"]], on="TIME", how="left")
    for name, regs in CLEANINGS.items():
        d = d0.copy()
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b = np.linalg.lstsq(X, d.F, rcond=None)[0]
        d["F_cl"] = d.F - X @ b
        r2 = 1 - d.F_cl.var() / d.F.var()
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, y, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        row = dict(model=model, cleaning=name, coefs=" ".join(f"{x:+.2f}" for x in b[1:]), R2=round(r2, 2),
                   corr_with_baseline=round(np.corrcoef(d.F_cl, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(y, 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean())
        rows.append(row)
out = pd.DataFrame(rows).round(3)
out.to_csv("Tables/nowcast_purge.csv", index=False)
pd.set_option("display.width", 250); pd.set_option("display.max_columns", 40)
print(out.T.to_string())
