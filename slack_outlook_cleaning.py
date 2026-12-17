"""Predetermined cleanings of F(1,4) that pair a measure of current slack with a measure of the expected outlook.

Slack (state of the economy now):
 CU   capacity utilisation in manufacturing, last month of quarter t-1, real-time vintage (Philadelphia Fed);
 UN   unemployment rate, first month of quarter t (published on the first Friday of the second month; FRED-MD).
Outlook (expectations formed before the SPF round):
 GB   Fed staff (Greenbook) GDP growth forecast for t+1..t+4, latest Greenbook before the survey month;
 BOS  Business Outlook Survey, expected activity six months ahead, first month of quarter t;
 SENT Michigan consumer sentiment, first month of quarter t;
 SPF1 the SPF's own GDP growth forecast from the previous round (quarter t-1).
Slide BVAR and FAVAR. Output: Tables/slack_outlook_cleaning.csv, Figures/slack_outlook_*.png.
"""
import os, sys, io, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

def run_until(path, marker, extra=None):
    ns = {"__file__": os.path.abspath(path), **(extra or {})}
    with contextlib.redirect_stdout(io.StringIO()):
        src = open(path).read(); exec(src[:src.index(marker)], ns)
    return ns
G = run_until("greenbook_purge.py", "CLEANINGS = {")["G"][["TIME", "GB_FY"]].rename(columns={"GB_FY": "GB"})
T = run_until("two_indicator_cleaning.py", "with contextlib.redirect_stdout")["Q"][["TIME", "CU_rt", "SENT"]].rename(columns={"CU_rt": "CU"})
S = run_until("bos_purge.py", "SPECS = {")["Q"][["TIME", "bos_GAF"]].rename(columns={"bos_GAF": "BOS"})
md = pd.read_csv("Data/FRED-MD.csv", index_col=0, parse_dates=True)
U = pd.DataFrame([dict(TIME=pd.Timestamp(year=y, month=3 * q, day=1), UN=md.UNRATE[pd.Timestamp(year=y, month=3 * q - 2, day=1)])
                  for y in range(1981, 2020) for q in range(1, 5)])
spf = pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx")
spf["TIME"] = pd.to_datetime(dict(year=spf.YEAR, month=3 * spf.QUARTER, day=1))
spf["SPF1"] = (spf.DRGDP3 + spf.DRGDP4 + spf.DRGDP5 + spf.DRGDP6).shift(1)
spf["SPF1rev"] = ((spf.DRGDP3 + spf.DRGDP4 + spf.DRGDP5) - (spf.DRGDP4 + spf.DRGDP5 + spf.DRGDP6).shift(1)).shift(1)   # previous round's revision

SPECS = {"baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
         "Greenbook GDP (robustness 1)": ["GB"],
         "capacity utilisation + Greenbook GDP": ["CU", "GB"],
         "unemployment + Greenbook GDP": ["UN", "GB"],
         "capacity utilisation + unemployment + Greenbook GDP": ["CU", "UN", "GB"],
         "capacity utilisation + BOS expected activity": ["CU", "BOS"],
         "capacity utilisation + previous-round SPF GDP forecast": ["CU", "SPF1"],
         "unemployment + previous-round SPF GDP forecast": ["UN", "SPF1"],
         "previous-round SPF GDP forecast only": ["SPF1"],
         "previous-round SPF GDP forecast + its revision": ["SPF1", "SPF1rev"],
         "capacity utilisation + unemployment + previous-round SPF GDP forecast": ["CU", "UN", "SPF1"],
         "capacity utilisation + unemployment": ["CU", "UN"],
         "capacity utilisation + consumer sentiment (earlier result)": ["CU", "SENT"]}
PLOT = {"capacity utilisation + Greenbook GDP": "cu_greenbook", "capacity utilisation + previous-round SPF GDP forecast": "cu_spf_lag",
        "unemployment + previous-round SPF GDP forecast": "un_spf_lag",
        "capacity utilisation + unemployment + previous-round SPF GDP forecast": "cu_un_spf_lag",
        "capacity utilisation + unemployment": "cu_un", "previous-round SPF GDP forecast only": "spf_lag"}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data()
    for X_ in (G, T, S, U, spf[["TIME", "SPF1", "SPF1rev"]]): d0 = d0.merge(X_, on="TIME", how="left")
    if tag == "bvar": print("correlations:"); print(d0[["F", "FY", "CU", "UN", "GB", "BOS", "SENT", "SPF1"]].corr().round(2).to_string())
    for name, regs in SPECS.items():
        d = d0.copy(); y = d.F.to_numpy(float)
        assert d[regs].notna().all().all(), (name, d[regs].isna().sum().to_dict())
        X = np.column_stack([np.ones(len(d))] + [d[r] for r in regs])
        b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
        t = b / np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * (e @ e) / (len(y) - X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, first_stage=", ".join(f"{r} {v:+.2f} (t {w:+.1f})" for r, v, w in zip(regs, b[1:], t[1:])),
                   R2=round(1 - e.var() / y.var(), 2), cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2],
                   cons_q8=q(c, 8)[1], P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(news["GDP"], 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(), P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name in PLOT:
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"slack_outlook_{PLOT[name]}_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"slack_outlook_{PLOT[name]}_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/slack_outlook_cleaning.csv", index=False)
pd.set_option("display.width", 350); pd.set_option("display.max_columns", 40); pd.set_option("display.max_colwidth", 70)
print(res.T.to_string())
