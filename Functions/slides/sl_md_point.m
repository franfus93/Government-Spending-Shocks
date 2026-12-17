function z = sl_md_point(y, cfg)
% SL_MD_POINT  Recursive (Cholesky) responses at the posterior mean of the slide VAR, cumulated
%   over quarters 0 to 4. z(variable, shock). No simulation.
n = size(y, 2); p = cfg.p;
[B, S, df] = sl_posterior(y, p, cfg.lam);
L = chol(S / (df - n - 1), 'lower');
A = zeros(n * p); A(1:n, :) = B(1:n*p, :)'; A(n+1:end, 1:n*(p-1)) = eye(n * (p - 1));
z = zeros(n); P = eye(n * p);
for h = 1:5, z = z + P(1:n, 1:n) * L; P = P * A; end
end
