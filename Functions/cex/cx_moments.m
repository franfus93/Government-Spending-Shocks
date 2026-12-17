function [qs, raw, nh] = cx_moments(hid, hq, c, fw, lim)
% CX_MOMENTS  Inequality measures by quarter (step003 of the Coibion et al. do-files).
%   hid, hq, c, fw  household, quarter, consumption and weight of each household-quarter
%   lim             [lower upper] trimming limits for positive consumption
%   qs   quarters;  nh  households used;  raw  one column per measure:
%        standard deviation of logs, 90-10, 90-50 and 50-10 gaps of logs, Gini, Gini without zeros,
%        Gini of the logs (the "Gini" of Mangiante and Meichtry; it moves like the standard
%        deviation of logs divided by the mean log, and is not the Gini of consumption)
%   Each quarter uses the households also observed in the previous quarter.
c(c < 0) = NaN; pos = c > 0;
c(pos) = min(max(c(pos), lim(1)), lim(2));
lc = nan(size(c)); lc(pos) = log(c(pos));
[~, loc] = ismember([hid, hq - 1], [hid, hq], 'rows');
lag_c = nan(size(c)); lag_c(loc > 0) = c(loc(loc > 0));
lag_lc = nan(size(c)); lag_lc(loc > 0) = lc(loc(loc > 0));
qs = (min(hq):max(hq))'; T = numel(qs);
raw = nan(T, 7); nh = zeros(T, 1);
for t = 1:T
    k = hq == qs(t) & ~isnan(lc) & ~isnan(lag_lc);
    nh(t) = sum(k);
    if nh(t) > 1
        m = sum(fw(k) .* lc(k)) / sum(fw(k));
        q = cx_wpctile(lc(k), fw(k), [10 50 90]);
        raw(t, 7) = cx_wgini(lc(k), fw(k));                                % Gini of the logs
        raw(t, 1:4) = [sqrt(sum(fw(k) .* (lc(k) - m).^2) / (sum(fw(k)) - 1)), q(3) - q(1), q(3) - q(2), q(2) - q(1)];
    end
    k = hq == qs(t) & ~isnan(c) & ~isnan(lag_c);
    if sum(k) > 1, raw(t, 5) = cx_wgini(c(k), fw(k)); end                 % zeros included
    k = hq == qs(t) & ~isnan(lc) & ~isnan(lag_c);
    if sum(k) > 1, raw(t, 6) = cx_wgini(c(k), fw(k)); end                 % zeros excluded
end
end
