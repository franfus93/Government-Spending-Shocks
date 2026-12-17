function [w, par, logml] = sl_covid_scale(y, p, lam, t0, trend)
% SL_COVID_SCALE  Volatility scales for the Covid quarters (Lenza and Primiceri, 2022).
%   y   T x n data;  p lags;  lam prior tightness;  t0  row of y of the first Covid quarter (2020Q2)
%   The residual standard deviation is multiplied by s0 in t0, s1 in t0+1, s2 in t0+2, and by
%   1 + (s2 - 1) * rho^(j-2) in t0+j afterwards. The four parameters maximise the marginal
%   likelihood of the VAR.
%   trend  optional, true if the VAR has a linear trend (default false)
%   w  T x 1 scales (1 before t0);  par = [s0 s1 s2 rho];  logml  the maximised value
T = size(y, 1);
if nargin < 5 || isempty(trend), trend = false; end
obj = @(th) -ml(th, y, p, lam, t0, T, trend);
best = inf; th = [];
for start = [log([4 2 1.5]), 0; log([10 5 2]), 1; log([2 1.5 1.2]), -1]'
    [x, f] = fminsearch(obj, start', optimset('Display', 'off', 'MaxFunEvals', 3000, 'MaxIter', 3000, 'TolX', 1e-5, 'TolFun', 1e-7));
    if f < best, best = f; th = x; end
end
[w, par] = scales(th, t0, T); logml = -best;
end

function [w, par] = scales(th, t0, T)
s = 1 + exp(th(1:3)); rho = 1 / (1 + exp(-th(4)));           % scales above 1, decay between 0 and 1
w = ones(T, 1);
for j = 0:T - t0
    if j <= 2, w(t0 + j) = s(j + 1); else, w(t0 + j) = 1 + (s(3) - 1) * rho^(j - 2); end
end
par = [s(:)', rho];
end

function v = ml(th, y, p, lam, t0, T, trend)
w = scales(th, t0, T);
w(abs(w - 1) < 1e-3) = 1;                                    % back to normal: used again to calibrate the prior
try
    [~, ~, ~, ~, ~, ~, v] = sl_posterior(y, p, lam, w, trend);
catch
    v = -1e10;
end
if ~isfinite(v), v = -1e10; end
end
