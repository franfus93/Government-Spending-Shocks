"""Model figure for the slides: aggregate responses in the monetary-led regime.

The responses are read from Tables/model_regimeM_aggregate_responses.csv.
That file was recovered from the original model figure (fig3_regimeM.jpg),
because the simulation code is not in this repository; replace the CSV with
the simulated responses to redraw the figure exactly.
"""
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

DATA = "Tables/model_regimeM_aggregate_responses.csv"
OUT = "Slides/Figures Slides/model_aggregate.png"
NEWS_LAG = 4
NAVY, ACCENT, GREY = "#17365D", "#D95319", "#667085"
PANELS = ["Output", "Consumption", "Labour", "Wages",
          "Inflation", "Nominal interest rate", "Taxes", "Government borrowing"]
TITLES = {"Labour": "Hours"}

plt.rcParams.update({
    "font.family": "STIXGeneral", "mathtext.fontset": "stix", "font.size": 17,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.edgecolor": GREY, "axes.linewidth": 0.8,
    "xtick.color": GREY, "ytick.color": GREY, "xtick.labelcolor": "black", "ytick.labelcolor": "black",
})

d = pd.read_csv(DATA)
fig, axes = plt.subplots(2, 4, figsize=(17, 5.7))
for ax, name in zip(axes.ravel(), PANELS):
    s = d[d.variable == name].pivot(index="period", columns="shock", values="response")
    ax.axvspan(0, NEWS_LAG, color=ACCENT, alpha=0.07, lw=0)
    ax.axhline(0, color=GREY, lw=0.8)
    ax.plot(s.index, s["surprise"], color=NAVY, lw=2.8, label="Surprise")
    ax.plot(s.index, s["news"], color=ACCENT, lw=2.8, ls=(0, (4, 2)), label="News")
    ax.set_title(TITLES.get(name, name), fontsize=19, color=NAVY, fontweight="bold", pad=8)
    ax.set_xlim(0, 19); ax.set_xticks([0, 4, 8, 12, 16])
    ax.margins(y=0.08)
    ax.locator_params(axis="y", nbins=4)
    ax.tick_params(length=3)
for ax in axes[1]:
    ax.set_xlabel("Quarters")
handles, labels = axes[0, 0].get_legend_handles_labels()
handles.append(plt.Rectangle((0, 0), 1, 1, color=ACCENT, alpha=0.15, lw=0))
labels.append("News announced, spending not yet in place")
fig.legend(handles, labels, loc="upper center", ncol=3, frameon=False, fontsize=18,
           bbox_to_anchor=(0.5, 1.03), handlelength=2.6, columnspacing=2.5)
fig.tight_layout(rect=(0, 0, 1, 0.94), w_pad=1.6, h_pad=1.4)
fig.savefig(OUT, dpi=200, bbox_inches="tight", transparent=True)
print("saved", OUT)
