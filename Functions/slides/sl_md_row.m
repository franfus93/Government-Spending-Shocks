function [s, news, sur, cols] = sl_md_row(M, d, newsname, cfg)
% SL_MD_ROW  Run the slide VAR with one news variable (sl_check_row) and return every summary
%   used in the tables of the indicator-cleaning checks: the fields of sl_check_row plus the
%   68% band of consumption at impact and at quarter 8, and the GDP response at quarter 4.
[s, news, sur, cols] = sl_check_row(M, d, newsname, cfg, struct());
c = sl_pctile(sl_get(news, cols, 'C_ndsv'), [16 50 84]);
y = sl_pctile(sl_get(news, cols, 'GDP'), 50);
s.cons_q0_lo = c(1, 1); s.cons_q0_hi = c(3, 1); s.cons_q8_lo = c(1, 9); s.cons_q8_hi = c(3, 9);
s.gdp_q4 = y(5);
end
