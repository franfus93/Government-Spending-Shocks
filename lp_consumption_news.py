"""
lp_consumption_news.py
Local projections of consumption, GDP and inequality on the government spending
news shock, with the same recursive identification as the VAR: the news shock is
the innovation to F_t(1,4) given current government spending and p lags of all
variables. Newey-West standard errors. Responses are per one-s.d. news shock.
"""
import numpy as np
import pandas as pd

d = pd.read_excel("Data/data.xlsx", sheet_name="Import")
d = d[d.TIME.notna()].reset_index(drop=True)
MED = ["FEDGOV", "F", "GDP", "CONS", "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS",
       "CSCICP03USM665S", "C_SD_LNCONS_SA"]
SMALL = ["FEDGOV", "F", "GDP", "CONS", "SUR", "x10YBOND", "C_SD_LNCONS_SA"]
HOR = 17


def nw(X, u, L):
    Xu = X * u[:, None]
    S = Xu.T @ Xu
    for l in range(1, L + 1):
        G = Xu[l:].T @ Xu[:-l]
        S += (1 - l / (L + 1)) * (G + G.T)
    Xi = np.linalg.inv(X.T @ X)
    return Xi @ S @ Xi


def lp(cols, p, news="F", cumulative=False):
    y = d[cols].to_numpy(float)
    T, n = y.shape
    ig, inw = cols.index("FEDGOV"), cols.index(news)
    lags = np.hstack([y[p - l:T - l] for l in range(1, p + 1)])
    base = np.hstack([np.ones((T - p, 1)), y[p:, [ig]], lags])        # controls
    f = y[p:, inw]
    e = f - base @ np.linalg.lstsq(base, f, rcond=None)[0]             # news innovation
    sd = e.std(ddof=base.shape[1])
    out = {}
    for v in cols:
        if v in ("FEDGOV",):
            pass
        iv = cols.index(v)
        b, s = [], []
        for h in range(HOR):
            Y = y[p + h:, iv]
            X = np.hstack([f[:len(Y), None], base[:len(Y)]])
            beta = np.linalg.lstsq(X, Y, rcond=None)[0]
            V = nw(X, Y - X @ beta, h + 1)
            b.append(beta[0] * sd); s.append(np.sqrt(V[0, 0]) * sd)
        out[v] = (np.array(b), np.array(s))
    return out


rows = []
for name, cols, p in [("medium, 4 lags", MED, 4), ("medium, 2 lags", MED, 2),
                      ("small, 4 lags", SMALL, 4), ("small, 2 lags", SMALL, 2)]:
    for news in ["F", "N"]:
        c2 = [news if c == "F" else c for c in cols]
        r = lp(c2, p, news)
        for v in ["FEDGOV", "GDP", "CONS", "C_SD_LNCONS_SA"]:
            b, s = r[v]
            for h in range(HOR):
                rows.append(dict(spec=name, news=news, variable=v, h=h, beta=b[h], se=s[h]))
res = pd.DataFrame(rows)
res.to_csv("Tables/Table_LP_News.csv", index=False)
for (spec, news), g in res.groupby(["spec", "news"], sort=False):
    print(f"\n{spec} | news = {news}")
    for v in ["FEDGOV", "GDP", "CONS", "C_SD_LNCONS_SA"]:
        x = g[g.variable == v].set_index("h")
        print(f"  {v:16s}", "  ".join(f"h{h}: {x.beta[h]:+.2f} ({x.beta[h]/x.se[h]:+.1f})" for h in (0, 1, 2, 4, 8, 12, 16)))
