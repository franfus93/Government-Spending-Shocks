function ir = sl_point_irf(y, opt, shock, hor)
% SL_POINT_IRF  Impulse responses at the posterior mean (no simulation): hor x n responses of
%   the variables in y to the recursive shock number shock. Used to screen many specifications.
if isfield(opt, 'w'), w = opt.w; else, w = []; end
n = size(y, 2); p = opt.p;
prior = 'minnesota'; if isfield(opt, 'prior'), prior = opt.prior; end
[B, S, df] = sl_posterior(y, p, opt.lam, w, isfield(opt, 'trend') && opt.trend, prior);
Ls = chol(S / (df - n - 1), 'lower');
A = zeros(n * p); A(1:n, :) = B(1:n*p, :)'; A(n+1:end, 1:n*(p-1)) = eye(n * (p - 1));
M = eye(n * p); ir = zeros(hor, n);
for h = 1:hor
    r = M(1:n, 1:n) * Ls; ir(h, :) = r(:, shock)'; M = M * A;
end
end
