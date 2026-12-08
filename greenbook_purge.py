"""Fiscal news F(1,4) purged of the Fed staff (Greenbook/Tealbook) GDP growth forecast made BEFORE the SPF round.

Logic (Romer and Romer): the staff forecast is finished before SPF forecasters answer, so news about
federal spending arriving in the survey window cannot have moved it.
Data: Philadelphia Fed Greenbook data set (Data/greenbook/GBweb_Row_Format.xlsx).
For SPF quarter t (answers collected around the middle of the quarter's second month) the Greenbook used is
the latest one dated before the first day of that second month.
 GB_FY  : staff forecast of real GDP growth, sum over quarters t+1..t+4 (same construction as the SPF FY);
          where the Greenbook does not reach t+4 (a few quarters), four times the mean of the available quarters
 GB_nY  : revision of the staff forecast for quarters t+1..t+3 relative to the Greenbook used for quarter t-1
 GB_now : staff forecast for the current quarter t;  GB_last: growth in t-1 as known to the staff
Slide BVAR and FAVAR. Output: Tables/greenbook_purge.csv, Figures/greenbook_purge_*.png (level + revision).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

gb = pd.read_excel("Data/greenbook/GBweb_Row_Format.xlsx", sheet_name="gRGDP")
gb["date"] = pd.to_datetime(gb.GBdate.astype(str), format="%Y%m%d")
gb["q"] = [pd.Period(year=int(str(v)[:4]), quarter=int(str(v)[5]), freq="Q") for v in gb.DATE]
COLS = {-4: "gRGDPB4", -3: "gRGDPB3", -2: "gRGDPB2", -1: "gRGDPB1", **{h: f"gRGDPF{h}" for h in range(10)}}

def pick(t):
    """Latest Greenbook dated before the first day of the second month of quarter t."""
    cutoff = pd.Timestamp(year=t.year, month=3 * (t.quarter - 1) + 2, day=1)
    return gb[gb.date < cutoff].iloc[-1]

def fc(row, target):
    """Staff forecast in Greenbook `row` for calendar quarter `target`."""
    h = (target - row.q).n
    return row[COLS[h]] if h in COLS else np.nan

rows = []
for y in range(1981, 2020):
    for qq in range(1, 5):
        t = pd.Period(year=y, quarter=qq, freq="Q")
        g1, g0 = pick(t), pick(t - 1)
        f = [fc(g1, t + k) for k in range(1, 5)]
        rows.append(dict(TIME=pd.Timestamp(year=y, month=3 * qq, day=1), GBdate=g1.date,
                         days_before_cutoff=(pd.Timestamp(year=y, month=3 * (qq - 1) + 2, day=1) - g1.date).days,
                         GB_FY=4 * np.nanmean(f), n_missing=int(np.isnan(f).sum()),
                         GB_nY=3 * np.nanmean([fc(g1, t + k) - fc(g0, t + k) for k in range(1, 4)]),
                         GB_now=fc(g1, t), GB_last=fc(g1, t - 1)))
G = pd.DataFrame(rows)

CLEANINGS = {
    "baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
    "Greenbook GDP forecast + revision": ["GB_FY", "GB_nY"],
    "Greenbook GDP forecast": ["GB_FY"],
    "Greenbook forecast + nowcast + last quarter": ["GB_FY", "GB_now", "GB_last"],
}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(G, on="TIME", how="left")
    if tag == "bvar":
        print(f"Greenbook used: {d0.days_before_cutoff.min()} to {d0.days_before_cutoff.max()} days before the cutoff "
              f"(median {d0.days_before_cutoff.median():.0f}); quarters with a missing horizon: {(d0.n_missing > 0).sum()}: "
              f"{[str(v.date()) for v in d0.TIME[d0.n_missing > 0]]}")
        print("correlations:", d0[["F", "FY", "nY", "GB_FY", "GB_nY", "GB_now"]].corr().round(2).to_string())
    for name, regs in CLEANINGS.items():
        d = d0.copy()
        assert d[regs].notna().all().all(), d[regs].isna().sum()
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b, *_ = np.linalg.lstsq(X, d.F, rcond=None)
        e = d.F - X @ b
        se = np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * e.var(ddof=X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, yv, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], news["GDP"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, coefs=" ".join(f"{v:+.2f}" for v in b[1:]),
                   tstats=" ".join(f"{v:+.1f}" for v in (b / se)[1:]), R2=round(1 - e.var() / d.F.var(), 2),
                   corr_with_baseline=round(np.corrcoef(e, d0.F_cl)[0, 1], 2),
                   cons_q0=q(c, 0)[1], cons_q0_lo=q(c, 0)[0], cons_q0_hi=q(c, 0)[2],
                   cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2], cons_q8=q(c, 8)[1],
                   P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(yv, 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(),
                   P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if regs == ["GB_FY", "GB_nY"]:
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"greenbook_purge_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"greenbook_purge_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/greenbook_purge.csv", index=False)
pd.set_option("display.width", 250); pd.set_option("display.max_columns", 40)
print(res.T.to_string())
