"""Like-for-like comparison of the real rate in the model and in the data after a news shock.

The data series is a 10-year real rate: at each date it averages the short real rates expected over the next ten years.
The model counterpart at horizon h is therefore the average of the model's short real rates from h onwards
(40 quarters; the model path is available for 40 quarters and is about zero by then, so later terms are set to zero).
Model path: Tables/model_regimeM_real_rate_news.csv (recovered from the model figure).
Output: Figures/model_long_rate.png and printed values.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import slides_bvar as B

m = pd.read_csv("Tables/model_regimeM_real_rate_news.csv")
r = np.r_[m.real_rate.to_numpy(float), np.zeros(40)]
long_rate = np.array([r[h:h + 40].mean() for h in range(17)])
print("model short real rate, quarters 0-16:", np.round(r[:17], 3).tolist())
print("model-implied 10-year real rate     :", np.round(long_rate, 4).tolist())
print("peak at quarter", int(long_rate.argmax()), "| ratio impact/peak", round(long_rate[0] / long_rate.max(), 2))

d = B.load_data(); dr = d[d.RR10.notna()].reset_index(drop=True)
news, _ = B.irfs(dr, ["RR10" if v == "x10YBOND" else v for v in B.EXTRAS], "C_SD_LNCONS_SA")
lo, md, hi = np.percentile(news["RR10"], [16, 50, 84], axis=0)
print("data 10-year real rate (median)     :", np.round(md, 3).tolist())
print("data peak at quarter", int(md.argmax()), "| ratio impact/peak", round(md[0] / md.max(), 2))

plt.rcParams.update({"font.family": "STIXGeneral", "mathtext.fontset": "stix", "font.size": 20})
NAVY, ACCENT, GREY = "#17365D", "#D95319", "#667085"
fig, ax = plt.subplots(1, 3, figsize=(18, 4.6))
x = np.arange(17)
ax[0].axvspan(0, 4, color=ACCENT, alpha=0.07, lw=0); ax[0].axhline(0, color=GREY, lw=0.8)
ax[0].plot(x, r[:17], color=ACCENT, lw=2.8, ls=(0, (4, 2))); ax[0].set_title("Model: short real rate", color=NAVY, fontweight="bold", fontsize=21)
ax[1].axvspan(0, 4, color=ACCENT, alpha=0.07, lw=0); ax[1].axhline(0, color=GREY, lw=0.8)
ax[1].plot(x, long_rate, color=NAVY, lw=3); ax[1].set_title("Model: implied 10-year real rate", color=NAVY, fontweight="bold", fontsize=21)
ax[2].fill_between(x, lo, hi, color=(0.8, 0.8, 1.0), ec="k", lw=0.8); ax[2].plot(x, md, "k-.", lw=2); ax[2].axhline(0, color="r", lw=1)
ax[2].set_title("Data: 10-year real rate", color=NAVY, fontweight="bold", fontsize=21)
for a in ax:
    a.set_xlim(0, 16); a.set_xticks([0, 4, 8, 12, 16]); a.set_xlabel("Quarters"); a.spines[["top", "right"]].set_visible(False)
fig.tight_layout(w_pad=2)
fig.savefig("Figures/model_long_rate.png", dpi=200, bbox_inches="tight"); print("saved")
