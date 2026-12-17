function [s, p, q] = sl_rr_band(z)
% SL_RR_BAND  Summary of the draws of one response at one horizon (z is a column of draws).
%   s  text "median [16th, 84th percentile]"    p  share of positive draws    q  [16 50 84] percentiles
q = sl_pctile(z(:), [16 50 84])';
s = sprintf('%+.3f [%+.3f, %+.3f]', q(2), q(1), q(3));
p = mean(z(:) > 0);
end
