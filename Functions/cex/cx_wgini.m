function g = cx_wgini(x, w)
% CX_WGINI  Gini coefficient with frequency weights (the formula of Stata's ineqdec0, which
%   differs from this one only by terms of order one over the sum of weights).
[x, o] = sort(x(:)); f = w(o) / sum(w); F = cumsum(f);
g = 2 * sum(f .* x .* (F - f / 2)) / sum(f .* x) - 1;
end
