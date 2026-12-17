"""Fiscal news F(1,4) purged of monthly indicators (FRED-MD) that forecasters had seen before answering the SPF.

SPF answers for quarter t are collected around the middle of the quarter's second month. Two groups of indicators:
 - timely (labour market, financial, sentiment): value for the FIRST month of quarter t, released before the deadline
   (employment report on the first Friday of the second month; financial data and sentiment within the month);
 - slower (industrial production, capacity utilisation, real consumption): value for the LAST month of quarter t-1.
Changes are over the three months ending in that month. FRED-MD is the current vintage (revised data), from the
data shipped with the R package BVAR (Data/FRED-MD.csv); only the financial series are truly real time.
Slide BVAR and FAVAR. Output: Tables/fredmd_purge_screen.csv, Tables/fredmd_purge.csv, Figures/fredmd_purge_*.png.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

m = pd.read_csv("Data/FRED-MD.csv", index_col=0, parse_dates=True)
lg = lambda s: 100 * np.log(m[s])
mon = pd.DataFrame({
    "UNRATE": m.UNRATE, "dUNRATE": m.UNRATE.diff(3), "PAYEMS_g": lg("PAYEMS").diff(3), "CLAIMS": lg("CLAIMSx"),
    "dCLAIMS": lg("CLAIMSx").diff(3), "SPREAD": m.GS10 - m.TB3MS, "dFEDFUNDS": m.FEDFUNDS.diff(3), "dGS10": m.GS10.diff(3),
    "CREDIT": m.AAAFFM - m.T10YFFM, "SENT": m.UMCSENTx, "dSENT": m.UMCSENTx.diff(3),
    "INDPRO_g": lg("INDPRO").diff(3), "CUMFNS": m.CUMFNS, "PCE_g": lg("DPCERA3M086SBEA").diff(3), "CPI_12": lg("CPIAUCSL").diff(12),
})
TIMELY = ["UNRATE", "dUNRATE", "PAYEMS_g", "CLAIMS", "dCLAIMS", "SPREAD", "dFEDFUNDS", "dGS10", "CREDIT", "SENT", "dSENT"]
SLOW = ["INDPRO_g", "CUMFNS", "PCE_g", "CPI_12"]
rows = []
for y in range(1981, 2020):
    for q in range(1, 5):
        m1 = pd.Timestamp(year=y, month=3 * (q - 1) + 1, day=1)
        prev = m1 - pd.offsets.MonthBegin(1)
        rows.append({"TIME": pd.Timestamp(year=y, month=3 * q, day=1), **mon.loc[m1, TIMELY].to_dict(), **mon.loc[prev, SLOW].to_dict()})
Q = pd.DataFrame(rows)
Q = Q.rename(columns={c: "m_" + c for c in Q.columns if c != "TIME"})
TIMELY = ["m_" + c for c in TIMELY]; SLOW = ["m_" + c for c in SLOW]

SETS = {
    "baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
    "labour market": ["m_UNRATE", "m_dUNRATE", "m_PAYEMS_g", "m_dCLAIMS"],
    "financial and sentiment": ["m_SPREAD", "m_dFEDFUNDS", "m_dGS10", "m_CREDIT", "m_SENT"],
    "real activity": ["m_INDPRO_g", "m_CUMFNS", "m_PCE_g"],
    "changes only (no persistent levels)": ["m_dUNRATE", "m_PAYEMS_g", "m_dCLAIMS", "m_dFEDFUNDS", "m_dGS10", "m_dSENT", "m_INDPRO_g", "m_PCE_g"],
    "all indicators": TIMELY + SLOW,
}

def ols(X, yv):
    b, *_ = np.linalg.lstsq(X, yv, rcond=None)
    e = yv - X @ b
    se = np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * e.var(ddof=X.shape[1]))
    return b, b / se, e

out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(Q, on="TIME", how="left")
    if tag == "bvar":
        scr = []
        for v in TIMELY + SLOW:
            b, t, e = ols(np.column_stack([np.ones(len(d0)), d0[v]]), d0.F.to_numpy(float))
            scr.append(dict(indicator=v, group="timely" if v in TIMELY else "slow", coef=b[1], t=t[1], R2=1 - e.var() / d0.F.var(),
                            corr_with_SPF_GDP_forecast=np.corrcoef(d0[v], d0.FY)[0, 1]))
        scr = pd.DataFrame(scr).round(3); scr.to_csv("Tables/fredmd_purge_screen.csv", index=False)
        print("one indicator at a time: F(1,4) on a constant and the indicator"); print(scr.to_string(index=False))
    for name, regs in SETS.items():
        d = d0.copy()
        b, t, e = ols(np.column_stack([np.ones(len(d))] + [d[r] for r in regs]), d.F.to_numpy(float))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, yv, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, n_regressors=len(regs), R2=round(1 - e.var() / d.F.var(), 2),
                   corr_with_baseline=round(np.corrcoef(e, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(yv, 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if not name.startswith("baseline"):
            slug = name.split(" (")[0].replace(" ", "_")
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"fredmd_purge_{tag}_{slug}_news.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/fredmd_purge.csv", index=False)
pd.set_option("display.width", 280); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
