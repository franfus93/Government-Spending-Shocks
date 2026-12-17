function [b, se, V] = sl_lp_nw(y, X, L)
% SL_LP_NW  OLS with Newey-West standard errors (Bartlett kernel, L lags). Rows with NaN are dropped.
%   b coefficients, se standard errors, V covariance matrix of b
ok = ~any(isnan([y, X]), 2); y = y(ok); X = X(ok, :);
[T, k] = size(X); XX = inv(X' * X); b = XX * (X' * y); u = y - X * b;
g = X .* repmat(u, 1, k); S = g' * g;
for l = 1:L
    G = g(l+1:end, :)' * g(1:end-l, :);
    S = S + (1 - l / (L + 1)) * (G + G');
end
V = XX * S * XX * T / (T - k); se = sqrt(diag(V));
end
