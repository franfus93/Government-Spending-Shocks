"""Short and long real rates after a news shock: Cleveland Fed 1-year and 10-year real rates (monthly files).

Model counterparts: the average of the model's short real rates over the next 4 quarters (1-year) and the next
40 quarters (10-year), from Tables/model_regimeM_real_rate_news.csv.
Data: baseline BVAR, real rates in place of the 10-year Treasury rate, 1982Q1-2019Q4. Timing variants for the
1-year rate: last month of the quarter, quarterly average, first month of the next quarter is not used.
Output: Tables/real_rate_term_structure.csv, Figures/real_rate_term_structure.png
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import slides_bvar as B

def monthly(path, name):
    m = pd.read_csv(path); m.columns = ["DATE", "R"]
    m["DATE"] = pd.to_datetime(m.DATE); m["R"] = pd.to_numeric(m.R, errors="coerce"); m = m.dropna()
    m["TIME"] = pd.to_datetime(dict(year=m.DATE.dt.year, month=3 * m.DATE.dt.quarter, day=1))
    out = m.groupby("TIME").R.mean().rename(name + "_avg").to_frame()
    out[name + "_m3"] = m[m.DATE.dt.month % 3 == 0].set_index("TIME").R
    return out.reset_index()

d = B.load_data().merge(monthly("Data/REAINTRATREARAT1YE_monthly.csv", "RR1"), on="TIME", how="left")
dr = d[d.RR10.notna() & d.RR1_m3.notna()].reset_index(drop=True)
print(f"sample {dr.TIME.min().date()} to {dr.TIME.max().date()}; std of quarterly change: 1-year m3 {dr.RR1_m3.diff().std():.2f}, 1-year avg {dr.RR1_avg.diff().std():.2f}, 10-year {dr.RR10.diff().std():.2f}")
mod = pd.read_csv("Tables/model_regimeM_real_rate_news.csv").real_rate.to_numpy(float); mod = np.r_[mod, np.zeros(40)]
m1 = np.array([mod[h:h + 4].mean() for h in range(17)]); m10 = np.array([mod[h:h + 40].mean() for h in range(17)])
print("model-implied 1-year real rate :", np.round(m1, 4).tolist())
rows, keep = [], {}
SPECS = {"1-year (last month) replaces bond yield": ["RR1_m3"], "1-year (quarterly average) replaces bond yield": ["RR1_avg"],
         "1-year and 10-year (last month) together": ["RR10", "RR1_m3"], "1-year and 10-year (1-year averaged)": ["RR10", "RR1_avg"]}
for lab, rr in SPECS.items():
    ex = [rr[0] if x == "x10YBOND" else x for x in B.EXTRAS] + rr[1:]
    news, _ = B.irfs(dr, ex, "C_SD_LNCONS_SA")
    for v in rr:
        z = news[v]; r = dict(spec=lab, rate=v)
        for h in (0, 1, 2, 3, 4, 6, 8):
            lo, md, hi = np.percentile(z[:, h], [16, 50, 84]); r[f"q{h}"] = f"{md:+.3f} [{lo:+.3f}, {hi:+.3f}]"; r[f"P{h}"] = round((z[:, h] > 0).mean(), 2)
        r["P_ineq_year1"] = round((news["C_SD_LNCONS_SA"][:, :5].sum(1) > 0).mean(), 2)
        rows.append(r)
    if lab == "1-year and 10-year (last month) together": keep = {v: news[v] for v in rr}
res = pd.DataFrame(rows); res.to_csv("Tables/real_rate_term_structure.csv", index=False)
pd.set_option("display.width", 260); pd.set_option("display.max_colwidth", 60); print(res.T.to_string())

plt.rcParams.update({"font.family": "STIXGeneral", "mathtext.fontset": "stix", "font.size": 20})
NAVY, ACCENT, GREY = "#17365D", "#D95319", "#667085"
fig, ax = plt.subplots(2, 2, figsize=(14, 8)); x = np.arange(17)
for j, (mm, v, ttl) in enumerate(((m1, "RR1_m3", "1-year real rate"), (m10, "RR10", "10-year real rate"))):
    a = ax[0, j]; a.axvspan(0, 4, color=ACCENT, alpha=0.07, lw=0); a.axhline(0, color=GREY, lw=0.8); a.plot(x, mm, color=NAVY, lw=3)
    a.set_title("Model: " + ttl, color=NAVY, fontweight="bold", fontsize=21)
    a = ax[1, j]; lo, md, hi = np.percentile(keep[v], [16, 50, 84], axis=0)
    a.fill_between(x, lo, hi, color=(0.8, 0.8, 1.0), ec="k", lw=0.8); a.plot(x, md, "k-.", lw=2); a.axhline(0, color="r", lw=1)
    a.set_title("Data: " + ttl, color=NAVY, fontweight="bold", fontsize=21); a.set_xlabel("Quarters")
for a in ax.ravel():
    a.set_xlim(0, 16); a.set_xticks([0, 4, 8, 12, 16]); a.spines[["top", "right"]].set_visible(False)
fig.tight_layout(h_pad=1.5, w_pad=2); fig.savefig("Figures/real_rate_term_structure.png", dpi=200, bbox_inches="tight")
