function q = sl_pctile(z, p)
% SL_PCTILE  Percentiles down the first dimension, linear interpolation between order
%   statistics (position 1 + (n-1)*p/100). z is draws x horizons; p is a vector in [0,100].
%   Returns numel(p) x size(z,2). No toolbox needed.
z = sort(z, 1);
n = size(z, 1);
q = zeros(numel(p), size(z, 2));
for i = 1:numel(p)
    pos = 1 + (n - 1) * p(i) / 100;
    lo = floor(pos); hi = min(lo + 1, n); w = pos - lo;
    q(i, :) = (1 - w) * z(lo, :) + w * z(hi, :);
end
end
