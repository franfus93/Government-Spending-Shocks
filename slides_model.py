"""Model figures for the slides: monetary-led regime.

The responses are read from two CSV files in Tables/. Those files were
recovered from the original model figures (fig3_regimeM.jpg and
fig4_regimeM_ineq.jpg), because the simulation code is not in this
repository; replace the CSVs with the simulated responses to redraw the
figures exactly.
"""
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

OUT = "Slides/Figures Slides"
NEWS_LAG = 4
NAVY, ACCENT, GREY = "#17365D", "#D95319", "#667085"

plt.rcParams.update({
    "font.family": "STIXGeneral", "mathtext.fontset": "stix", "font.size": 17,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.edgecolor": GREY, "axes.linewidth": 0.8,
    "xtick.color": GREY, "ytick.color": GREY, "xtick.labelcolor": "black", "ytick.labelcolor": "black",
})


def figure(data, panels, titles, shape, size, name, legend_y):
    d = pd.read_csv(data)
    fig, axes = plt.subplots(*shape, figsize=size, squeeze=False)
    for ax, var in zip(axes.ravel(), panels):
        s = d[d.variable == var].pivot(index="period", columns="shock", values="response")
        ax.axvspan(0, NEWS_LAG, color=ACCENT, alpha=0.07, lw=0)
        ax.axhline(0, color=GREY, lw=0.8)
        ax.plot(s.index, s["surprise"], color=NAVY, lw=2.8, label="Surprise")
        ax.plot(s.index, s["news"], color=ACCENT, lw=2.8, ls=(0, (4, 2)), label="News")
        ax.set_title(titles.get(var, var), fontsize=19, color=NAVY, fontweight="bold", pad=8)
        ax.set_xlim(0, 19); ax.set_xticks([0, 4, 8, 12, 16])
        ax.margins(y=0.08)
        ax.locator_params(axis="y", nbins=4)
        ax.tick_params(length=3)
    for ax in axes[-1]:
        ax.set_xlabel("Quarters")
    handles, labels = axes[0, 0].get_legend_handles_labels()
    handles.append(plt.Rectangle((0, 0), 1, 1, color=ACCENT, alpha=0.15, lw=0))
    labels.append("News announced, spending not yet in place")
    fig.legend(handles, labels, loc="upper center", ncol=3, frameon=False, fontsize=18,
               bbox_to_anchor=(0.5, legend_y), handlelength=2.6, columnspacing=2.5)
    fig.tight_layout(rect=(0, 0, 1, 0.94 if shape[0] > 1 else 0.90), w_pad=1.6, h_pad=1.4)
    fig.savefig(f"{OUT}/{name}.png", dpi=200, bbox_inches="tight", transparent=True)
    plt.close(fig)
    print("saved", name)


figure("Tables/model_regimeM_aggregate_responses.csv",
       ["Output", "Consumption", "Labour", "Wages",
        "Inflation", "Nominal interest rate", "Taxes", "Government borrowing"],
       {"Labour": "Hours"}, (2, 4), (17, 5.7), "model_aggregate", 1.03)

figure("Tables/model_regimeM_inequality_responses.csv",
       ["Government spending", "Consumption: savers",
        "Consumption: hand-to-mouth", "Consumption inequality"],
       {"Consumption: savers": "Savers' consumption",
        "Consumption: hand-to-mouth": "Hand-to-mouth consumption"},
       (1, 4), (17, 4.4), "model_inequality", 1.05)


def real_rate_figure():
    """News shock: nominal rate, ex-ante real rate and its running sum.
    Values recovered from fig7_sufficient.jpg (left panel)."""
    d = pd.read_csv("Tables/model_regimeM_real_rate_news.csv")
    fig, ax = plt.subplots(figsize=(10, 5.6))
    ax.axvspan(0, NEWS_LAG, color=ACCENT, alpha=0.07, lw=0)
    ax.axhline(0, color=GREY, lw=0.8)
    ax.plot(d.period, d.nominal_rate, color=GREY, lw=2.2, label="Nominal rate")
    ax.plot(d.period, d.real_rate, color=ACCENT, lw=2.8, ls=(0, (4, 2)), label=r"Real rate expected at announcement, $E_0 r_j$")
    ax.plot(d.period, d.cumulative_real_rate, color=NAVY, lw=3.2, label="Its running sum")
    end = d.cumulative_real_rate.iloc[-1]
    ax.annotate(rf"$\sum_j E_0 r_j$ = +{end:.2f}", xy=(39, end), xytext=(29, end - 0.05), color=NAVY, fontsize=18,
                fontweight="bold", arrowprops=dict(arrowstyle="-", color=NAVY, lw=1))
    ax.set_xlim(0, 39); ax.set_xticks(range(0, 40, 8)); ax.set_xlabel("Quarters")
    ax.margins(y=0.08); ax.set_yticks([-0.15, -0.10, -0.05, 0, 0.05]); ax.tick_params(length=3)
    handles, labels = ax.get_legend_handles_labels()
    handles.append(plt.Rectangle((0, 0), 1, 1, color=ACCENT, alpha=0.15, lw=0))
    labels.append("News announced, spending not yet in place")
    fig.legend(handles, labels, loc="upper center", ncol=2, frameon=False, fontsize=18,
               bbox_to_anchor=(0.5, 1.05), handlelength=2.6, columnspacing=2.2)
    fig.tight_layout(rect=(0, 0, 1, 0.88))
    fig.savefig(f"{OUT}/model_real_rate.png", dpi=200, bbox_inches="tight", transparent=True)
    plt.close(fig)
    print("saved model_real_rate")


real_rate_figure()
