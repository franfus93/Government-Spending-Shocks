function r = sl_rr_path_row(block, spec, z)
% SL_RR_PATH_ROW  One table row for a response z (draws x horizons): median and 68% band at
%   quarters 0, 1, 2, 4, 8 and 12, the share of positive draws at each, and the probability that
%   the response cumulated over the first year (two years) is positive.
r = struct('block', block, 'real_rate', spec);
for h = [0 1 2 4 8 12]
    [s, p] = sl_rr_band(z(:, h+1)); r.(sprintf('q%d', h)) = s; r.(sprintf('P%d', h)) = round(p * 100) / 100;
end
r.P_year1 = round(mean(sum(z(:, 1:5), 2) > 0) * 100) / 100;
r.P_2y = round(mean(sum(z(:, 1:9), 2) > 0) * 100) / 100;
end
