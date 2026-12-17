"""Fiscal news F(1,4) purged of the Romer-Romer set of Fed staff (Greenbook) forecasts: real GDP growth,
GDP-deflator inflation and unemployment, from the latest Greenbook dated before the SPF survey month.

 GDP, INF : staff forecast summed over quarters t+1..t+4 (as the SPF spending forecast is built);
 dGDP, dINF: revision of the forecast for t+1..t+3 relative to the Greenbook used for quarter t-1;
 UN       : staff forecast of the unemployment rate in the current quarter t.
"Full Romer-Romer": growth and inflation forecasts for quarters t-1, t, t+1, t+2, their revisions, and UN (17 terms).
Slide BVAR and FAVAR. Output: Tables/greenbook_rr_purge.csv, Figures/greenbook_rr_*.png.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

def sheet(name):
    g = pd.read_excel("Data/greenbook/GBweb_Row_Format.xlsx", sheet_name=name)
    g["date"] = pd.to_datetime(g.GBdate.astype(str), format="%Y%m%d")
    g["q"] = [pd.Period(year=int(str(v)[:4]), quarter=int(str(v)[5]), freq="Q") for v in g.DATE]
    return g
GB = {"GDP": sheet("gRGDP"), "INF": sheet("gPGDP"), "UN": sheet("UNEMP")}
PRE = {"GDP": "gRGDP", "INF": "gPGDP", "UN": "UNEMP"}

def pick(g, t):
    return g[g.date < pd.Timestamp(year=t.year, month=3 * (t.quarter - 1) + 2, day=1)].iloc[-1]

def fc(v, row, target):
    h = (target - row.q).n
    col = f"{PRE[v]}{'B' + str(-h) if h < 0 else 'F' + str(h)}"
    return row[col] if col in row.index else np.nan

rows = []
for y in range(1981, 2020):
    for qq in range(1, 5):
        t = pd.Period(year=y, quarter=qq, freq="Q")
        r = {"TIME": pd.Timestamp(year=y, month=3 * qq, day=1)}
        for v in ("GDP", "INF"):
            g1, g0 = pick(GB[v], t), pick(GB[v], t - 1)
            r[v] = 4 * np.nanmean([fc(v, g1, t + k) for k in range(1, 5)])
            r["d" + v] = 3 * np.nanmean([fc(v, g1, t + k) - fc(v, g0, t + k) for k in range(1, 4)])
            for k in (-1, 0, 1, 2):
                r[f"{v}_h{k}"] = fc(v, g1, t + k); r[f"d{v}_h{k}"] = fc(v, g1, t + k) - fc(v, g0, t + k)
        r["UN"] = fc("UN", pick(GB["UN"], t), t)
        rows.append(r)
G = pd.DataFrame(rows)
G = G.rename(columns={c: "gb_" + c for c in G.columns if c != "TIME"})
FULL = [f"gb_{p}{v}_h{k}" for v in ("GDP", "INF") for p in ("", "d") for k in (-1, 0, 1, 2)] + ["gb_UN"]
SPECS = {"baseline: SPF GDP forecast + revision (same survey)": ["FY", "nY"],
         "Greenbook GDP": ["gb_GDP"],
         "Greenbook GDP + unemployment": ["gb_GDP", "gb_UN"],
         "Greenbook GDP + inflation + unemployment": ["gb_GDP", "gb_INF", "gb_UN"],
         "Greenbook GDP + inflation + unemployment + revisions": ["gb_GDP", "gb_INF", "gb_UN", "gb_dGDP", "gb_dINF"],
         "full Romer-Romer set (17 terms)": FULL}
out = []
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d0 = M.load_data().merge(G, on="TIME", how="left")
    if tag == "bvar": print("missing values:", d0[["gb_GDP", "gb_INF", "gb_UN", "gb_dGDP", "gb_dINF"] + FULL].isna().sum()[lambda s: s > 0].to_dict())
    for name, regs in SPECS.items():
        d = d0.copy(); y = d.F.to_numpy(float)
        Z = d[regs].to_numpy(float); Z = np.where(np.isnan(Z), np.nanmean(Z, 0), Z)
        X = np.column_stack([np.ones(len(d)), Z])
        b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
        t = b / np.sqrt(np.diag(np.linalg.pinv(X.T @ X)) * (e @ e) / (len(y) - X.shape[1]))
        d["F_cl"] = e
        news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
        q = lambda z, h: np.percentile(z[:, h], [16, 50, 84])
        c, i, s = news["C_ndsv"], news["C_SD_LNCONS_SA"], sur["C_SD_LNCONS_SA"]
        out.append(dict(model=tag.upper(), cleaning=name, n_regressors=len(regs),
                   first_stage=", ".join(f"{r.replace('gb_', '')} {v:+.2f} (t {w:+.1f})" for r, v, w in zip(regs, b[1:], t[1:])) if len(regs) <= 5 else "",
                   R2=round(1 - e.var() / y.var(), 2), cons_q0=q(c, 0)[1], cons_q4=q(c, 4)[1], cons_q4_lo=q(c, 4)[0], cons_q4_hi=q(c, 4)[2],
                   cons_q8=q(c, 8)[1], P_cons_falls_year1=(c[:, :5].sum(1) < 0).mean(), P_cons_falls_2y=(c[:, :9].sum(1) < 0).mean(),
                   gdp_q0=q(news["GDP"], 0)[1], ineq_q0=q(i, 0)[1], ineq_q0_lo=q(i, 0)[0], ineq_q4=q(i, 4)[1],
                   P_ineq_rises_year1=(i[:, :5].sum(1) > 0).mean(), P_ffr_rises_year1=(news["FED_FUNDS"][:, :5].sum(1) > 0).mean(),
                   surprise_ineq_q4=q(s, 4)[1], P_surprise_ineq_falls_year1=(s[:, :5].sum(1) < 0).mean()))
        if name == "Greenbook GDP + inflation + unemployment":
            shown = [v for v in news if not v.startswith("PC")]
            ncols = 5 if len(shown) > 8 else 4
            M.figure([(news[v], M.LABELS[v]) for v in shown], f"greenbook_rr_{tag}_news.png", ncols=ncols)
            M.figure([(sur[v], M.LABELS[v]) for v in shown], f"greenbook_rr_{tag}_surprise.png", ncols=ncols)
res = pd.DataFrame(out).round(3)
res.to_csv("Tables/greenbook_rr_purge.csv", index=False)
pd.set_option("display.width", 330); pd.set_option("display.max_columns", 40); pd.set_option("display.max_colwidth", 110)
print(res.T.to_string())
