function [F, N, Fprev] = sl_spf_sums(file, stem, key)
% SL_SPF_SUMS  Four-quarter sums of SPF mean growth forecasts.
%   file  CSV with YEAR, QUARTER and <stem>2..<stem>6 (growth in quarters t..t+4, annualised)
%   F      forecast growth over quarters t+1..t+4: stem3 + stem4 + stem5 + stem6
%   N      its revision: growth over t+1..t+3 less the forecast for the same quarters made at t-1
%   Fprev  F of the previous survey round
G = sl_read_csv(file);
gkey = 4 * sl_col(G, 'YEAR') + sl_col(G, 'QUARTER');
g3 = sl_col(G, [stem '3']); g4 = sl_col(G, [stem '4']); g5 = sl_col(G, [stem '5']); g6 = sl_col(G, [stem '6']);
f = g3 + g4 + g5 + g6;
n = nan(size(f)); n(2:end) = (g3(2:end) + g4(2:end) + g5(2:end)) - (g4(1:end-1) + g5(1:end-1) + g6(1:end-1));
fp = nan(size(f)); fp(2:end) = f(1:end-1);
F = sl_lookup(key, gkey, f); N = sl_lookup(key, gkey, n); Fprev = sl_lookup(key, gkey, fp);
end
