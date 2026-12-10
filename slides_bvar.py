"""
slides_bvar.py
Figures for the slides: BVAR (main body of the presentation).

Model
  VAR without factors, 9 variables.
  Fiscal news: F(1,4), the SPF mean forecast of federal spending growth over the next four quarters, cleaned of the growth
  outlook as in Romer and Romer (2004): OLS residual of F(1,4) on the SPF mean forecast of GDP growth over the same four
  quarters and on the revision of that forecast since the previous survey (coefficients printed when the script runs).
  Order: government spending, cleaned F(1,4), real GDP, consumption (nondurables + services), federal surplus,
  10-year bond yield, fed funds rate, consumer confidence,
  consumption inequality.
  Recursive identification: surprise = innovation to government spending; news = innovation to cleaned F(1,4).
  Bayesian VAR, 4 lags, Minnesota prior (overall tightness 0.2) implemented with dummy observations,
  5,000 posterior draws, 1981Q4-2019Q4. Figures show the median and the 68% band; horizon in quarters.

Figures written to "Slides/Figures Slides/"
  bvar_surprise_inequality.png        government spending and consumption inequality (s.d.), surprise shock
  bvar_news_inequality.png            the same two panels, news shock
  bvar_news_inequality_measures.png   inequality after news: standard deviation, 90-10 gap, Gini
  bvar_news_full.png                  all variables, news shock
  bvar_surprise_full.png              all variables, surprise shock
  bvar_news_realrate.png              government spending, 10-year real rate, consumption inequality, news shock
                                            (the real rate replaces the 10-year bond yield; sample from 1982Q1)
  bvar_shock_surprise.png, bvar_shock_news.png   the identified shock series, with the episodes marked on the slide
  bvar_n_news_inequality.png                robustness: the forecast revision n(1,4) as the news variable
  bvar_internal_news.png                    robustness: unadjusted F(1,4) with the GDP growth forecast ordered before
                                            it inside the VAR (spending, consumption, inequality)

Data needed (all in Data/): data.xlsx, FRED-QD.csv, SPF_Mean_RGDP_Growth.xlsx, REAINTRATREARAT10Y.csv
Run from the repository root:  python slides_bvar.py
"""
import os, warnings
import numpy as np
import pandas as pd
from scipy.stats import invwishart
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FormatStrFormatter
warnings.filterwarnings("ignore")

# ---------------------------------------------------------------- settings
LAGS, LAM, DRAWS, HOR, SEED = 4, 0.2, 5000, 17, 2026
START, END = "1981-12-01", "2019-12-01"            # quarters are dated by their last month, as in data.xlsx
EXTRAS = ["SUR", "x10YBOND", "FED_FUNDS", "CSCICP03USM665S"]
NFACTORS = 0
REAL_RATE_REPLACES = "x10YBOND"               # variable the real rate replaces; None = add it to the model
OUT = os.path.join("Slides", "Figures Slides")
PREFIX = "bvar"
MEASURES = {"Standard Deviation": "C_SD_LNCONS_SA", "90-10 Gap": "C_9010_LNCONS_SA", "Gini": "GINI"}
LABELS = {"FEDGOV": "Government Spending", "FY": "GDP Growth Forecast", "F": "$F_t(1,4)$", "F_cl": "$F_t(1,4)$", "N": "$n_t(1,4)$",
          "GDP": "Real GDP", "C_ndsv": "Consumption", "SUR": "Federal Surplus", "x10YBOND": "Bond Yield", "FED_FUNDS": "Fed Funds Rate",
          "CSCICP03USM665S": "Consumer Confidence", "RR10": "Real Rate", "C_SD_LNCONS_SA": "Consumption Inequality",
          "C_9010_LNCONS_SA": "Consumption Inequality", "GINI": "Consumption Inequality"}
rng = np.random.default_rng(SEED)

# ---------------------------------------------------------------- data
def load_data():
    d = pd.read_excel("Data/data.xlsx", sheet_name="Import")
    d = d[d.TIME.notna()].copy()
    d["TIME"] = pd.to_datetime(d.TIME)
    # consumption of nondurables and services (FRED-QD), 100 x log
    f = pd.read_csv("Data/FRED-QD.csv").iloc[2:].copy()
    f["TIME"] = pd.to_datetime(f.sasdate, format="%m/%d/%Y")
    f["C_ndsv"] = 100 * np.log(f.PCNDx.astype(float) + f.PCESVx.astype(float))
    # SPF mean forecast of real GDP growth over the next four quarters, built like F(1,4), and its revision:
    # the forecast for quarters t+1..t+3 made in t minus the forecast for the same quarters made in t-1
    g = pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx")
    g["TIME"] = pd.to_datetime(dict(year=g.YEAR, month=3 * g.QUARTER, day=1))
    g["FY"] = g.DRGDP3 + g.DRGDP4 + g.DRGDP5 + g.DRGDP6
    g["nY"] = (g.DRGDP3 + g.DRGDP4 + g.DRGDP5) - (g.DRGDP4 + g.DRGDP5 + g.DRGDP6).shift(1)
    g["FY_prev"] = g.FY.shift(1)                                # the same forecast, made in the previous survey round
    # Cleveland Fed 10-year real interest rate, monthly: the value for the LAST month of each quarter.
    # SPF forecasts, which date the news, are collected in the middle of the quarter's second month, so the
    # third-month rate is observed after the news is out (a quarterly average would mix in pre-news months).
    r = pd.read_csv("Data/REAINTRATREARAT10Y_monthly.csv")
    r.columns = ["DATE", "RR10"]
    r["DATE"] = pd.to_datetime(r.DATE)
    r["RR10"] = pd.to_numeric(r.RR10, errors="coerce")
    r = r[r.DATE.dt.month % 3 == 0].dropna().copy()
    r["TIME"] = r.DATE
    r1 = pd.read_csv("Data/REAINTRATREARAT1YE_monthly.csv")        # Cleveland Fed 1-year real rate, same timing
    r1.columns = ["TIME", "RR1"]
    r1["TIME"] = pd.to_datetime(r1.TIME)
    r1["RR1"] = pd.to_numeric(r1.RR1, errors="coerce")
    r = r.merge(r1[r1.TIME.dt.month % 3 == 0].dropna(), on="TIME", how="left")
    d = (d.merge(f[["TIME", "C_ndsv"]], on="TIME", how="left").merge(g[["TIME", "FY", "nY", "FY_prev"]], on="TIME", how="left")
          .merge(r[["TIME", "RR10", "RR1"]], on="TIME", how="left"))
    d = d.merge(greenbook_gdp(), on="TIME", how="left")
    d = d[(d.TIME >= START) & (d.TIME <= END)].reset_index(drop=True)
    # fiscal news: F(1,4) cleaned of the level and the revision of the GDP growth forecast (Romer-Romer style)
    X = np.column_stack([np.ones(len(d)), d.FY, d.nY])
    b = np.linalg.lstsq(X, d.F, rcond=None)[0]
    d["F_cl"] = d.F - X @ b
    print(f"cleaning: F(1,4) = {b[0]:.2f} + {b[1]:.2f} x GDP growth forecast {b[2]:+.2f} x its revision + news measure"
          f"  (R2 = {1 - d.F_cl.var() / d.F.var():.2f})")
    # robustness: cleaning on forecasts made BEFORE the survey round (predetermined)
    for col, name, label in (("FY_gb", "F_gb", "Greenbook GDP growth forecast"), ("FY_prev", "F_prev", "previous-round SPF GDP growth forecast")):
        Xr = np.column_stack([np.ones(len(d)), d[col]])
        br = np.linalg.lstsq(Xr, d.F, rcond=None)[0]
        d[name] = d.F - Xr @ br
        print(f"cleaning ({label}): slope {br[1]:.2f}, R2 = {1 - d[name].var() / d.F.var():.2f}")
    return d

# ---------------------------------------------------------------- Bayesian VAR with a Minnesota prior
def greenbook_gdp():
    """Fed staff (Greenbook) forecast of real GDP growth over quarters t+1..t+4, from the latest Greenbook dated
    before the first day of the second month of quarter t, i.e. before SPF forecasters answer (Philadelphia Fed
    Greenbook data set). Where the Greenbook does not reach t+4 (five early quarters) the available quarters are scaled up."""
    gb = pd.read_excel("Data/greenbook/GBweb_Row_Format.xlsx", sheet_name="gRGDP")
    gb["date"] = pd.to_datetime(gb.GBdate.astype(str), format="%Y%m%d")
    gb["q"] = [pd.Period(year=int(str(v)[:4]), quarter=int(str(v)[5]), freq="Q") for v in gb.DATE]
    rows = []
    for t in pd.period_range("1981Q1", "2019Q4", freq="Q"):
        row = gb[gb.date < pd.Timestamp(year=t.year, month=3 * (t.quarter - 1) + 2, day=1)].iloc[-1]
        f = [row.get(f"gRGDPF{(t + k - row.q).n}", np.nan) for k in range(1, 5)]
        rows.append(dict(TIME=pd.Timestamp(year=t.year, month=3 * t.quarter, day=1), FY_gb=4 * np.nanmean(f)))
    return pd.DataFrame(rows)

def ar1(x):
    x = x - x.mean()
    return float(x[1:] @ x[:-1] / (x[:-1] @ x[:-1]))

def posterior(y, p=LAGS, lam=LAM, eps=1e-4):
    """Normal-inverse-Wishart posterior under a Minnesota prior with dummy observations (Banbura, Giannone and
    Reichlin, 2010): prior mean a random walk for persistent series (AR(1) coefficient >= 0.9) and white noise
    otherwise, lag decay 1/l, diffuse intercept. Returns posterior mean coefficients B, scale S, degrees of
    freedom, a square root of inv(X'X), and the data matrices."""
    T, n = y.shape
    delta = np.array([1.0 if ar1(y[:, i]) >= 0.9 else 0.0 for i in range(n)])
    sig = np.empty(n)
    for i in range(n):
        Xi = np.column_stack([np.ones(T - p)] + [y[p - l:T - l, i] for l in range(1, p + 1)])
        e = y[p:, i] - Xi @ np.linalg.lstsq(Xi, y[p:, i], rcond=None)[0]
        sig[i] = e.std(ddof=p + 1)
    Y = y[p:]
    X = np.hstack([y[p - l:T - l] for l in range(1, p + 1)] + [np.ones((T - p, 1))])
    k = n * p + 1
    Yd = np.vstack([np.diag(delta * sig) / lam, np.zeros((n * (p - 1), n)), np.diag(sig), np.zeros((1, n))])
    Xd = np.vstack([np.hstack([np.kron(np.diag(np.arange(1, p + 1)), np.diag(sig)) / lam, np.zeros((n * p, 1))]),
                    np.zeros((n, k)), np.hstack([np.zeros((1, n * p)), [[eps]]])])
    Ys, Xs = np.vstack([Y, Yd]), np.vstack([X, Xd])
    df = len(Ys) - k + 2
    XtXi = np.linalg.inv(Xs.T @ Xs)
    B = XtXi @ Xs.T @ Ys
    S = (Ys - Xs @ B).T @ (Ys - Xs @ B)
    try:
        Lx = np.linalg.cholesky((XtXi + XtXi.T) / 2)
    except np.linalg.LinAlgError:
        Lx = np.linalg.inv(np.linalg.qr(Xs, mode="r"))
    return B, S, df, Lx, X, Y

def minnesota_irf(y, p=LAGS, draws=DRAWS):
    """Posterior draws of Cholesky impulse responses, array (draw, horizon, variable, shock). Explosive draws are discarded."""
    n = y.shape[1]
    B, S, df, Lx, _, _ = posterior(y, p)
    k = n * p + 1
    out = np.empty((draws, HOR, n, n))
    i = 0
    while i < draws:
        Sig = invwishart.rvs(df=df, scale=S, random_state=rng)
        try:
            Ls = np.linalg.cholesky((Sig + Sig.T) / 2)
        except np.linalg.LinAlgError:
            continue
        PI = B + Lx @ rng.standard_normal((k, n)) @ Ls.T
        A = np.zeros((n * p, n * p))
        A[:n] = PI[:n * p].T
        A[n:, :-n] = np.eye(n * (p - 1))
        if np.max(np.abs(np.linalg.eigvals(A))) >= 1:
            continue
        M = np.eye(n * p)
        for h in range(HOR):
            out[i, h] = M[:n, :n] @ Ls
            M = M @ A
        i += 1
    return out

def columns(extras, ineq, news="F_cl", before_news=()):
    return ["FEDGOV"] + list(before_news) + [news, "GDP", "C_ndsv"] + extras + [ineq] + [f"PC{i + 1}" for i in range(NFACTORS)]

def irfs(d, extras, ineq, news="F_cl", before_news=()):
    """Responses to the news shock and to the surprise shock: two dicts, variable -> array (draw, horizon)."""
    cols = columns(extras, ineq, news, before_news)
    assert d[cols].notna().all().all(), d[cols].isna().sum()
    irf = minnesota_irf(d[cols].to_numpy(float))
    s_news, s_sur = cols.index(news), cols.index("FEDGOV")
    return ({v: irf[:, :, i, s_news] for i, v in enumerate(cols)}, {v: irf[:, :, i, s_sur] for i, v in enumerate(cols)})

# ---------------------------------------------------------------- plotting (same look as the other slide figures)
plt.rcParams.update({"font.family": "serif", "font.serif": ["STIXGeneral", "Times New Roman", "DejaVu Serif"],
                     "mathtext.fontset": "stix", "font.size": 20, "axes.linewidth": 0.8})

def panel(ax, z, label):
    lo, med, hi = np.percentile(z, [16, 50, 84], axis=0)
    h = np.arange(len(med))
    ax.fill_between(h, lo, hi, facecolor=(0.8, 0.8, 1.0), edgecolor="k", linewidth=0.8)
    ax.plot(h, med, "k-.", linewidth=1.8)
    ax.axhline(0, color="r", linewidth=1.0)
    ax.set_xlim(0, len(med) - 1)
    ax.set_xticks([0, 5, 10, 15])
    ax.margins(y=0)
    ax.yaxis.set_major_formatter(FormatStrFormatter("%.2f"))
    ax.set_xlabel(label, fontsize=22)

def figure(panels, name, ncols=None):
    """panels: list of (responses, label). One row by default; ncols sets a grid for the full set of responses."""
    if ncols is None:
        fig, axes = plt.subplots(1, len(panels), figsize=(6.5 * len(panels), 4.6), squeeze=False)
    else:
        nrows = -(-len(panels) // ncols)
        fig, axes = plt.subplots(nrows, ncols, figsize=(4.6 * ncols, 4.0 * nrows), squeeze=False)
    for ax in axes.flat[len(panels):]:
        ax.axis("off")
    for ax, (z, label) in zip(axes.flat, panels):
        panel(ax, z, label)
    fig.tight_layout(w_pad=3.0 if ncols is None else 1.5, h_pad=1.5)
    path = os.path.join(OUT, name)
    fig.savefig(path, dpi=150)
    plt.close(fig)
    print("saved", path)

def report(tag, z):
    lo, med, hi = np.percentile(z, [16, 50, 84], axis=0)
    print(f"  {tag:34s} impact {med[0]:+.2f} [{lo[0]:+.2f}, {hi[0]:+.2f}]   quarter 4 {med[4]:+.2f} [{lo[4]:+.2f}, {hi[4]:+.2f}]"
          f"   quarter 8 {med[8]:+.2f} [{lo[8]:+.2f}, {hi[8]:+.2f}]   P(cumulated over first year > 0) {(z[:, :5].sum(1) > 0).mean():.2f}")

def shock_series(d, extras, ineq):
    """Structural shocks at the posterior mean: dates, surprise, news."""
    cols = columns(extras, ineq)
    B, S, df, _, X, Y = posterior(d[cols].to_numpy(float))
    L = np.linalg.cholesky(S / (df - len(cols) - 1))
    eta = np.linalg.solve(L, (Y - X @ B).T).T
    eta = eta / eta.std(axis=0)
    return d.TIME.iloc[LAGS:].reset_index(drop=True), eta[:, cols.index("FEDGOV")], eta[:, cols.index("F_cl")]

def shock_figure(dates, shock, events, name):
    """events: list of (label, 'YYYY-MM-01')."""
    fig, ax = plt.subplots(figsize=(13, 7.2))
    x = dates.dt.year + (dates.dt.month - 1) / 12
    ax.plot(x, shock, "k-", linewidth=1.6)
    for label, when in events:
        i = int(np.argmax(dates == pd.Timestamp(when)))
        ax.axvline(x[i], color="0.45", linewidth=0.8)
        ax.text(x[i] + 0.25, shock[i], f"({label})", color="b" if shock[i] > 0 else "r", fontsize=26, va="center",
                family="sans-serif")
    ax.set_xlim(x.iloc[0], x.iloc[-1])
    ax.set_xticks(range(1985, 2020, 5))
    ax.tick_params(labelsize=30)
    ax.margins(y=0.07)
    fig.tight_layout()
    path = os.path.join(OUT, name)
    fig.savefig(path, dpi=150)
    plt.close(fig)
    print("saved", path)

# ---------------------------------------------------------------- main
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    d = load_data()
    print(f"sample {d.TIME.min().date()} to {d.TIME.max().date()}, {len(d)} quarters")

    # 1. inequality after the two shocks: spending and inequality; inequality measures after news
    both = {m: irfs(d, EXTRAS, v) for m, v in MEASURES.items()}
    res = {m: both[m][0] for m in MEASURES}
    base, base_surprise = both["Standard Deviation"]
    print("news shock, baseline model")
    report("government spending", base["FEDGOV"])
    report("consumption (ND + S)", base["C_ndsv"])
    report("fed funds rate", base["FED_FUNDS"])
    for m, v in MEASURES.items():
        report(f"inequality ({m})", res[m][v])
    print("surprise shock, baseline model")
    report("government spending", base_surprise["FEDGOV"])
    report("consumption (ND + S)", base_surprise["C_ndsv"])
    report("inequality (Standard Deviation)", base_surprise["C_SD_LNCONS_SA"])
    figure([(base_surprise["FEDGOV"], "Government Spending"), (base_surprise["C_SD_LNCONS_SA"], "Consumption Inequality")],
           f"{PREFIX}_surprise_inequality.png")
    figure([(base["FEDGOV"], "Government Spending"), (base["C_SD_LNCONS_SA"], "Consumption Inequality")],
           f"{PREFIX}_news_inequality.png")
    figure([(res[m][v], m) for m, v in MEASURES.items()], f"{PREFIX}_news_inequality_measures.png")

    # 2. full set of responses, news and surprise shocks (factors, if any, are not plotted)
    shown = [v for v in base if not v.startswith("PC")]
    ncols = 5 if len(shown) > 8 else 4
    figure([(base[v], LABELS[v]) for v in shown], f"{PREFIX}_news_full.png", ncols=ncols)
    figure([(base_surprise[v], LABELS[v]) for v in shown], f"{PREFIX}_surprise_full.png", ncols=ncols)

    # 3. real rate after a news shock: Cleveland Fed 10-year real rate, sample from 1982Q1
    dr = d[d.RR10.notna()].reset_index(drop=True)
    assert dr.TIME.diff().dropna().dt.days.between(89, 92).all(), "gap in the real-rate sample"
    if REAL_RATE_REPLACES is None:
        extras_rr = EXTRAS + ["RR10"]
    else:
        extras_rr = ["RR10" if v == REAL_RATE_REPLACES else v for v in EXTRAS]
    extras_rr = extras_rr + ["RR1"]                              # 1-year real rate alongside the 10-year one
    assert dr.RR1.notna().all()
    rr, _ = irfs(dr, extras_rr, "C_SD_LNCONS_SA")
    print(f"news shock, model with the 10-year real rate, sample {dr.TIME.min().date()} to {dr.TIME.max().date()}")
    report("government spending", rr["FEDGOV"])
    report("1-year real rate", rr["RR1"])
    report("10-year real rate", rr["RR10"])
    report("inequality (Standard Deviation)", rr["C_SD_LNCONS_SA"])
    figure([(rr["FEDGOV"], "Government Spending"), (rr["RR1"], "1-Year Real Rate"), (rr["RR10"], "10-Year Real Rate"),
            (rr["C_SD_LNCONS_SA"], "Consumption Inequality")], f"{PREFIX}_news_realrate.png", ncols=4)

    # 4. the identified shock series
    dates, sur, news = shock_series(d, EXTRAS, "C_SD_LNCONS_SA")
    SUR_EVENTS = [("1", "1983-12-01"), ("2", "1994-09-01"), ("2", "1999-12-01")]
    NEWS_EVENTS = [("1", "1986-03-01"), ("2", "1989-12-01"), ("3", "2001-12-01"), ("4", "2009-03-01")]
    print("shock values at the marked episodes (standard deviations)")
    for nm, ser, ev in (("surprise", sur, SUR_EVENTS), ("news", news, NEWS_EVENTS)):
        print("  " + nm + ": " + ", ".join(f"{w[:7]} {ser[int(np.argmax(dates == pd.Timestamp(w)))]:+.2f}" for _, w in ev))
    shock_figure(dates, sur, SUR_EVENTS, f"{PREFIX}_shock_surprise.png")
    shock_figure(dates, news, NEWS_EVENTS, f"{PREFIX}_shock_news.png")

    # 5. robustness: the forecast revision n(1,4) as the news variable
    nn, _ = irfs(d, EXTRAS, "C_SD_LNCONS_SA", news="N")
    print("news shock, revision n(1,4) as the news variable")
    report("government spending", nn["FEDGOV"])
    report("inequality (Standard Deviation)", nn["C_SD_LNCONS_SA"])
    figure([(nn["FEDGOV"], "Government Spending"), (nn["C_SD_LNCONS_SA"], "Consumption Inequality")],
           f"{PREFIX}_n_news_inequality.png")

    # 6. robustness: internal correction (unadjusted F(1,4), GDP growth forecast ordered before it)
    ic, _ = irfs(d, EXTRAS, "C_SD_LNCONS_SA", news="F", before_news=("FY",))
    print("news shock, internal correction")
    report("government spending", ic["FEDGOV"])
    report("consumption (ND + S)", ic["C_ndsv"])
    report("inequality (Standard Deviation)", ic["C_SD_LNCONS_SA"])
    figure([(ic["FEDGOV"], "Government Spending"), (ic["C_ndsv"], "Consumption"),
            (ic["C_SD_LNCONS_SA"], "Consumption Inequality")], f"{PREFIX}_internal_news.png")


    # 7. robustness: cleaning on predetermined GDP growth forecasts (Greenbook; previous SPF round)
    for news_var, tag, label in (("F_gb", "greenbook", "Greenbook GDP growth forecast"),
                                 ("F_prev", "prevspf", "previous-round SPF GDP growth forecast")):
        rb, rb_sur = irfs(d, EXTRAS, "C_SD_LNCONS_SA", news=news_var)
        print(f"news shock, F(1,4) cleaned of the {label}")
        report("government spending", rb["FEDGOV"])
        report("consumption (ND + S)", rb["C_ndsv"])
        report("fed funds rate", rb["FED_FUNDS"])
        report("inequality (Standard Deviation)", rb["C_SD_LNCONS_SA"])
        report("surprise: inequality", rb_sur["C_SD_LNCONS_SA"])
        figure([(rb["FEDGOV"], "Government Spending"), (rb["C_ndsv"], "Consumption"),
                (rb["C_SD_LNCONS_SA"], "Consumption Inequality")], f"{PREFIX}_{tag}_news.png")
        full = [v for v in rb if not v.startswith("PC")]
        figure([(rb[v], LABELS.get(v, "$F_t(1,4)$")) for v in full], f"{PREFIX}_{tag}_news_full.png", ncols=5 if len(full) > 8 else 4)
