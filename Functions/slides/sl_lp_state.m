function [b0, se0, b1, se1] = sl_lp_state(dep, shock, other, Z, controls, wgt, nwlags)
% SL_LP_STATE  One local projection with a response that differs between two periods.
%   dep       the variable h quarters after the shock
%   shock     the shock;  other  the other shock, as a control
%   Z         1 in the second period, 0 in the first
%   controls  lags of the variables of the VAR
%   wgt       weight of each observation (1 over the volatility scale); [] for none
%   nwlags    lags of the Newey-West covariance matrix
%   b0, se0   response and standard error in the first period (Z = 0)
%   b1, se1   response and standard error in the second period (Z = 1)
X = [ones(numel(dep), 1), shock, shock .* Z, Z, other, other .* Z, controls];
if ~isempty(wgt), X = X .* repmat(wgt, 1, size(X, 2)); dep = dep .* wgt; end
b = X \ dep; u = dep - X * b;
XtXi = inv(X' * X); Xu = X .* repmat(u, 1, size(X, 2)); S = Xu' * Xu;
for l = 1:nwlags
    G = Xu(l+1:end, :)' * Xu(1:end-l, :);
    S = S + (1 - l / (nwlags + 1)) * (G + G');
end
V = XtXi * S * XtXi;
b0 = b(2); se0 = sqrt(V(2, 2));
b1 = b(2) + b(3); se1 = sqrt(V(2, 2) + V(3, 3) + 2 * V(2, 3));
end
