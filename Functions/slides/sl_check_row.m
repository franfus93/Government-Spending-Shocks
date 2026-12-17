function [row, news, sur, cols] = sl_check_row(M, d, newsname, cfg, row)
% SL_CHECK_ROW  Run the slide VAR with one news variable and summarise the responses.
%   M         model from sl_check_model      d        data (M.d plus the news variable to use)
%   newsname  field of d used as the news variable
%   row       struct with the descriptive fields to put first (e.g. model, cleaning, R2)
%   The summary fields added are the ones reported in the tables of the specification checks:
%   medians (and 68% bands where shown) of the responses to the news shock, and posterior
%   probabilities of the sign of the response cumulated over the first year (or two).
SD = 'C_SD_LNCONS_SA';
cols = sl_cols(M.extras, SD, newsname, {}, M.nf);
[news, sur] = sl_irfs(d, cols, newsname, cfg);
c = sl_get(news, cols, 'C_ndsv'); i = sl_get(news, cols, SD); y = sl_get(news, cols, 'GDP');
g = sl_get(news, cols, 'FEDGOV'); f = sl_get(news, cols, 'FED_FUNDS'); s = sl_get(sur, cols, SD);
qc = sl_pctile(c, [16 50 84]); qi = sl_pctile(i, [16 50 84]); qy = sl_pctile(y, 50);
qg = sl_pctile(g, 50); qs = sl_pctile(s, 50);
row.cons_q0 = qc(2, 1); row.cons_q4 = qc(2, 5); row.cons_q4_lo = qc(1, 5); row.cons_q4_hi = qc(3, 5);
row.cons_q8 = qc(2, 9);
row.P_cons_falls_year1 = mean(sum(c(:, 1:5), 2) < 0); row.P_cons_falls_2y = mean(sum(c(:, 1:9), 2) < 0);
row.gdp_q0 = qy(1); row.spending_q8 = qg(9);
row.ineq_q0 = qi(2, 1); row.ineq_q0_lo = qi(1, 1); row.ineq_q0_hi = qi(3, 1); row.ineq_q4 = qi(2, 5);
row.P_ineq_rises_year1 = mean(sum(i(:, 1:5), 2) > 0);
row.P_ffr_rises_year1 = mean(sum(f(:, 1:5), 2) > 0);
row.surprise_ineq_q4 = qs(5); row.P_surprise_ineq_falls_year1 = mean(sum(s(:, 1:5), 2) < 0);
end
