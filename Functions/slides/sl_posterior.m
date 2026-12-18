function [B, S, df, Lx, X, Y, logml] = sl_posterior(y, p, lam, w, trend, prior, cal, nobs)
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
%   cal    optional T x 1 logical: the periods used to calibrate the prior (default: those with
%       scale 1). Needed when w also carries weights, so that no period has scale exactly 1.
%   nobs   optional effective number of observations. When an observation is given weight
%       omega < 1 through w = 1/sqrt(omega), it counts as omega of an observation; nobs is the sum
%       of the weights. Default: every observation counts as one (w is then a volatility scale).
%   prior  optional, the name of the prior (default 'minnesota'):
%       'minnesota'          the prior described above
%       'minnesota_soc'      adds the sum-of-coefficients prior (Doan, Litterman and Sims, 1984):
%                            for the persistent series, a dummy observation equal to the mean of
%                            the first p observations, which favours unit roots without drift
%       'minnesota_soc_dio'  adds also the dummy-initial-observation prior (Sims, 1993), which
%                            allows for cointegration
%       'flat'               no prior information: the posterior is centred on OLS
%       The two additional priors have tightness 1, the usual reference value.
%   logml  log marginal likelihood (used to choose the scales and the tightness; NaN with 'flat')
epsc = 1e-4;
[T, n] = size(y);
if nargin < 4 || isempty(w), w = ones(T, 1); end
w = w(:); wr = w(p+1:end);
if nargin < 5 || isempty(trend), trend = false; end
if nargin < 6 || isempty(prior), prior = 'minnesota'; end
if nargin < 7 || isempty(cal), cal = w == 1; end       % periods on which the prior is calibrated
if nargin < 8, nobs = []; end                           % effective number of observations, if not T - p
cal = cal(:);
delta = zeros(1, n); sig = zeros(1, n);
for i = 1:n
    x = y(:, i) - mean(y(:, i));
    delta(i) = double((x(2:end)' * x(1:end-1)) / (x(1:end-1)' * x(1:end-1)) >= 0.9);
    Xi = ones(T - p, 1);
    for l = 1:p, Xi = [Xi, y(p-l+1:T-l, i)]; end %#ok<AGROW>
    reg = cal(p+1:end);                               % calibrate on the periods with normal volatility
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
switch prior
    case 'minnesota'
    case {'minnesota_soc', 'minnesota_soc_dio'}
        y0 = mean(y(1:p, :), 1);                       % mean of the initial observations
        D = diag(delta .* y0); D = D(delta == 1, :);   % one dummy observation per persistent series
        Yd = [Yd; D]; Xd = [Xd; repmat(D, 1, p), zeros(size(D, 1), nd)];
        if strcmp(prior, 'minnesota_soc_dio')
            Yd = [Yd; y0]; Xd = [Xd; repmat(y0, 1, p), 1, zeros(1, nd - 1)];
        end
    case 'flat'
        Yd = zeros(0, n); Xd = zeros(0, k);
    otherwise
        error('sl_posterior:prior', 'PRIOR must be ''minnesota'', ''minnesota_soc'', ''minnesota_soc_dio'' or ''flat'', not ''%s''', prior);
end
Ys = [Y; Yd]; Xs = [X; Xd];
df = size(Ys, 1) - k + 2;
if ~isempty(nobs), df = round(nobs) + size(Yd, 1) - k + 2; end      % observations weighted below one count for less
XtXi = inv(Xs' * Xs);
B = XtXi * (Xs' * Ys);
U = Ys - Xs * B;
S = U' * U;
Lx = chol((XtXi + XtXi') / 2, 'lower');
if nargout > 6 && strcmp(prior, 'flat')
    logml = NaN;                                       % not defined without a proper prior
elseif nargout > 6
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
