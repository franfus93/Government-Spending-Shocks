"""
news_sign_restrictions.py
News shock identified with sign restrictions that IMPOSE a fall in aggregate
consumption. The surprise shock stays the first Cholesky shock. The news shock
is a rotation of the remaining shocks (zero impact on government spending) with:
  - the news variable rises on impact,
  - government spending is higher at horizons 4 to 8,
  - consumption falls over horizons 0..K.
The response of consumption inequality is left unrestricted.
Output: Tables/Table_News_SignRestrictions.csv
"""
import sys
import numpy as np
import pandas as pd

sys.argv = ["x", "1"]
exec(open("var_consumption_news.py").read().split("CONS = {")[0])     # d, bvar_irf, HOR
rng = np.random.default_rng(424242)
POST, ROT = 1000, 200
MACRO = ["GDP", "CONS", "SUR", "x10YBOND", "RER", "CP_REAL", "FED_FUNDS", "CSCICP03USM665S"]
INEQ = "C_SD_LNCONS_SA"

rows = []
for nw in ["F", "N"]:
    cols = ["FEDGOV", nw] + MACRO + [INEQ]
    n = len(cols)
    ig, inw, ic, iy, ii, ib = 0, 1, cols.index("CONS"), cols.index("GDP"), n - 1, cols.index("x10YBOND")
    irf = bvar_irf(d[cols].to_numpy(float), 4, False, POST)           # (POST, hor, var, shock)
    q = rng.standard_normal((POST, ROT, n - 1))
    q /= np.linalg.norm(q, axis=2, keepdims=True)
    cand = np.einsum("phvs,prs->prhv", irf[:, :, :, 1:], q)           # (POST, ROT, hor, var)
    sgn = np.sign(cand[:, :, 0, inw])[:, :, None, None]
    cand = cand * sgn                                                 # news variable rises on impact
    q = q * sgn[:, :, 0, 0][:, :, None]
    g_later = (cand[:, :, 4:9, ig] > 0).all(axis=2)
    for label, K, use_g in [("C<0 on impact", 0, True), ("C<0 for h=0..2", 2, True),
                            ("C<0 for h=0..3", 3, True), ("C<0 for h=0..3, G unrestricted", 3, False)]:
        ok = (cand[:, :, :K + 1, ic] < 0).all(axis=2)
        if use_g:
            ok &= g_later
        acc = cand[ok]                                                # (accepted, hor, var)
        r = {"news": nw, "restriction": label, "acceptance_rate": ok.mean(),
             "posterior_draws_with_any": ok.any(axis=1).mean(), "accepted": len(acc)}
        if len(acc) < 50:
            rows.append(r); print(nw, label, "too few accepted:", len(acc)); continue
        r["weight_on_cholesky_news"] = np.median(np.abs(q[ok][:, 0]))  # 1 = same as recursive news shock
        for v, lab in [(ii, "ineq"), (ic, "c"), (iy, "y"), (ig, "g"), (ib, "bond"), (inw, "news")]:
            qq = np.percentile(acc[:, :, v], [16, 50, 84], axis=0)
            for h in (0, 1, 2, 4, 8):
                r[f"{lab}_h{h}"], r[f"{lab}_lo_h{h}"], r[f"{lab}_hi_h{h}"] = qq[1, h], qq[0, h], qq[2, h]
        r["ineq_prob_pos_h0"] = (acc[:, 0, ii] > 0).mean()
        r["ineq_prob_pos_cum_0_4"] = (acc[:, :5, ii].sum(1) > 0).mean()
        r["y_prob_neg_cum_0_4"] = (acc[:, :5, iy].sum(1) < 0).mean()
        rows.append(r)
        print(f"{nw} | {label:32s} acc {r['acceptance_rate']:.3f} (draws with any: {r['posterior_draws_with_any']:.2f}) | "
              f"weight on recursive news {r['weight_on_cholesky_news']:.2f} | "
              "ineq " + " ".join(f"h{h} {r[f'ineq_h{h}']:+.2f}[{r[f'ineq_lo_h{h}']:+.2f},{r[f'ineq_hi_h{h}']:+.2f}]" for h in (0, 2, 4)) +
              f" P(ineq>0) h0 {r['ineq_prob_pos_h0']:.2f} cum0-4 {r['ineq_prob_pos_cum_0_4']:.2f} | "
              f"C h0 {r['c_h0']:+.2f} h4 {r['c_h4']:+.2f} | Y h0 {r['y_h0']:+.2f} P(Y<0) {r['y_prob_neg_cum_0_4']:.2f} | "
              f"G h8 {r['g_h8']:+.2f} | news h0 {r['news_h0']:+.2f} | bond h2 {r['bond_h2']:+.2f}", flush=True)
pd.DataFrame(rows).to_csv("Tables/Table_News_SignRestrictions.csv", index=False)
