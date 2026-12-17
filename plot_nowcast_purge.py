"""Responses to news and surprise shocks when F(1,4) is purged of the SPF GDP nowcast only.
Slide BVAR and FAVAR; figures in Figures/nowcast_purge_*.png."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

g = pd.read_excel("Data/SPF_Mean_RGDP_Growth.xlsx")
g["TIME"] = pd.to_datetime(dict(year=g.YEAR, month=3 * g.QUARTER, day=1))
g["Y0"] = g.DRGDP2
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d = M.load_data().merge(g[["TIME", "Y0"]], on="TIME", how="left")
    X = np.column_stack([np.ones(len(d)), d.Y0])
    d["F_cl"] = d.F - X @ np.linalg.lstsq(X, d.F, rcond=None)[0]
    news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
    shown = [v for v in news if not v.startswith("PC")]
    ncols = 5 if len(shown) > 8 else 4
    M.figure([(news[v], M.LABELS[v]) for v in shown], f"nowcast_purge_{tag}_news.png", ncols=ncols)
    M.figure([(sur[v], M.LABELS[v]) for v in shown], f"nowcast_purge_{tag}_surprise.png", ncols=ncols)
