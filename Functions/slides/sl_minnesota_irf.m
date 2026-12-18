function irf = sl_minnesota_irf(y, opt)
% SL_MINNESOTA_IRF  Posterior draws of recursive (Cholesky) impulse responses.
%   irf(draw, horizon, variable, shock). Explosive draws are discarded.
%   opt.p lags, opt.lam tightness, opt.draws, opt.hor; opt.w optional volatility scales;
%   opt.trend optional, true for a linear trend in the VAR; opt.prior optional, the prior
%   (see sl_posterior.m); opt.cal and opt.nobs optional, for weighted observations (sl_posterior.m)
n = size(y, 2); p = opt.p;
if isfield(opt, 'w'), w = opt.w; else, w = []; end      % optional volatility scales (sl_covid_scale.m)
trend = isfield(opt, 'trend') && opt.trend;             % optional linear trend
prior = 'minnesota'; if isfield(opt, 'prior'), prior = opt.prior; end
cal = []; if isfield(opt, 'cal'), cal = opt.cal; end      % optional: see sl_posterior.m
nobs = []; if isfield(opt, 'nobs'), nobs = opt.nobs; end
[B, S, df, Lx] = sl_posterior(y, p, opt.lam, w, trend, prior, cal, nobs);
k = size(B, 1);
C = chol(inv((S + S') / 2));           % C'*C = inv(S)
irf = zeros(opt.draws, opt.hor, n, n);
i = 0;
while i < opt.draws
    % Sigma ~ inverse Wishart(df, S)
    Z = randn(df, n) * C;
    Sig = inv(Z' * Z);
    [Ls, flag] = chol((Sig + Sig') / 2, 'lower');
    if flag ~= 0, continue; end
    % coefficients ~ matrix normal around the posterior mean
    PI = B + Lx * randn(k, n) * Ls';
    A = zeros(n * p);
    A(1:n, :) = PI(1:n*p, :)';
    A(n+1:end, 1:n*(p-1)) = eye(n * (p - 1));
    if max(abs(eig(A))) >= 1, continue; end
    i = i + 1;
    M = eye(n * p);
    for h = 1:opt.hor
        irf(i, h, :, :) = M(1:n, 1:n) * Ls;
        M = M * A;
    end
end
end
