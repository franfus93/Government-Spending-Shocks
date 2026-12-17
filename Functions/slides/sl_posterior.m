function [B, S, df, Lx, X, Y, logml] = sl_posterior(y, p, lam, w, trend)
% SL_POSTERIOR  Normal-inverse-Wishart posterior of a VAR(p) under a Minnesota prior
%   implemented with dummy observations (Banbura, Giannone and Reichlin, 2010).
%   Prior mean: random walk for persistent series (AR(1) coefficient >= 0.9), white noise
%   otherwise; lag decay 1/l; overall tightness lam; diffuse intercept.
%   B   posterior mean coefficients, lags first, then the intercept, then the trend if any
%   S   posterior scale matrix;  df  degrees of freedom
%   Lx  lower Cholesky factor of inv(X'X) (data and dummies);  X, Y  the data matrices
%   w   optional T x 1 scale of the residual standard deviation in each period (default 1).
%       Each observation is divided by its scale, as in Lenza and Primiceri (2022); the
%       periods with a scale other than 1 are left out when the prior is calibrated.
%       With w given, X and Y are the scaled data.
%   trend  optional, true to add a linear time trend to every equation (diffuse prior, as
%       for the intercept). Default false.
%   logml  log marginal likelihood (used to choose the scales, sl_covid_scale.m)
epsc = 1e-4;
[T, n] = size(y);
if nargin < 4 || isempty(w), w = ones(T, 1); end
w = w(:); wr = w(p+1:end);
if nargin < 5 || isempty(trend), trend = false; end
delta = zeros(1, n); sig = zeros(1, n);
for i = 1:n
    x = y(:, i) - mean(y(:, i));
    delta(i) = double((x(2:end)' * x(1:end-1)) / (x(1:end-1)' * x(1:end-1)) >= 0.9);
    Xi = ones(T - p, 1);
    for l = 1:p, Xi = [Xi, y(p-l+1:T-l, i)]; end %#ok<AGROW>
    reg = wr == 1;                                    % calibrate on the periods with normal volatility
    e = y(p+1:end, i) - Xi * (Xi(reg, :) \ y([false(p, 1); reg], i));
    e = e(reg) - mean(e(reg));
    sig(i) = sqrt(sum(e.^2) / (numel(e) - (p + 1)));
end
Y = y(p+1:end, :);
X = [];
for l = 1:p, X = [X, y(p-l+1:T-l, :)]; end %#ok<AGROW>
X = [X, ones(T - p, 1)];
if trend, X = [X, (p+1:T)' / T]; end                   % linear trend, scaled to lie between 0 and 1
Y = Y ./ repmat(wr, 1, n); X = X ./ repmat(wr, 1, size(X, 2));
k = size(X, 2); nd = k - n * p;                        % nd deterministic terms: intercept, and trend if any
Yd = [diag(delta .* sig) / lam; zeros(n * (p - 1), n); diag(sig); zeros(nd, n)];
Xd = [kron(diag(1:p), diag(sig)) / lam, zeros(n * p, nd); zeros(n, k); zeros(nd, n * p), epsc * eye(nd)];
Ys = [Y; Yd]; Xs = [X; Xd];
df = size(Ys, 1) - k + 2;
XtXi = inv(Xs' * Xs);
B = XtXi * (Xs' * Ys);
U = Ys - Xs * B;
S = U' * U;
Lx = chol((XtXi + XtXi') / 2, 'lower');
if nargout > 6
    % marginal likelihood of the data given the dummy-observation prior (ratio of the
    % normalising constants of the posterior and of the prior), with the Jacobian of the scaling
    Bd = (Xd' * Xd) \ (Xd' * Yd); Ud = Yd - Xd * Bd; Sd = Ud' * Ud;
    v0 = size(Yd, 1) - k; v1 = size(Ys, 1) - k; Tn = size(Y, 1);
    lg = @(v) sum(gammaln((v + 1 - (1:n)) / 2));
    logml = -n * Tn / 2 * log(pi) + lg(v1) - lg(v0) + n / 2 * (logdet(Xd' * Xd) - logdet(Xs' * Xs)) ...
            + v0 / 2 * logdet(Sd) - v1 / 2 * logdet(S) - n * sum(log(wr));
end
end

function l = logdet(A)
l = 2 * sum(log(diag(chol((A + A') / 2))));
end
