"""Responses with F(1,4) purged of three predetermined monthly indicators: consumer sentiment and the
three-month change in the fed funds rate (first month of the quarter) and capacity utilisation (last month
of the previous quarter). Slide BVAR and FAVAR; figures in Figures/fredmd_three_*.png."""
import os, sys, io, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import slides_bvar as B, slides_favar as V

with contextlib.redirect_stdout(io.StringIO()):
    src = open("fredmd_purge.py").read()
    ns = {"__file__": os.path.abspath("fredmd_purge.py")}
    exec(src[:src.index("SETS = {")], ns)
REGS = ["m_SENT", "m_CUMFNS", "m_dFEDFUNDS"]
for tag, M in (("bvar", B), ("favar", V)):
    M.OUT = "Figures"
    d = M.load_data().merge(ns["Q"], on="TIME", how="left")
    X = np.column_stack([np.ones(len(d))] + [d[r] for r in REGS]); y = d.F.to_numpy(float)
    b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
    se = np.sqrt(np.diag(np.linalg.inv(X.T @ X)) * (e @ e) / (len(y) - X.shape[1]))
    if tag == "bvar":
        print("first stage:", ", ".join(f"{r[2:]} {c:+.2f} (t {t:+.1f})" for r, c, t in zip(REGS, b[1:], (b / se)[1:])), f"R2 {1 - e.var() / y.var():.2f}")
    d["F_cl"] = e
    news, sur = M.irfs(d, M.EXTRAS, "C_SD_LNCONS_SA")
    shown = [v for v in news if not v.startswith("PC")]
    ncols = 5 if len(shown) > 8 else 4
    M.figure([(news[v], M.LABELS[v]) for v in shown], f"fredmd_three_{tag}_news.png", ncols=ncols)
    M.figure([(sur[v], M.LABELS[v]) for v in shown], f"fredmd_three_{tag}_surprise.png", ncols=ncols)
    print(tag); M.report("news: consumption", news["C_ndsv"]); M.report("news: GDP", news["GDP"]); M.report("news: inequality", news["C_SD_LNCONS_SA"])
    M.report("news: fed funds", news["FED_FUNDS"]); M.report("surprise: inequality", sur["C_SD_LNCONS_SA"])
