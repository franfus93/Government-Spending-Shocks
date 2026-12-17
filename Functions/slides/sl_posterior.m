function [B, S, df, Lx, X, Y] = sl_posterior(y, p, lam)
% SL_POSTERIOR  Normal-inverse-Wishart posterior of a VAR(p) under a Minnesota prior
%   implemented with dummy observations (Banbura, Giannone and Reichlin, 2010).
%   Prior mean: random walk for persistent series (AR(1) coefficient >= 0.9), white noise
%   otherwise; lag decay 1/l; overall tightness lam; diffuse intercept.
%   B   posterior mean coefficients, (n*p+1) x n, lags first and the intercept last
%   S   posterior scale matrix;  df  degrees of freedom
%   Lx  lower Cholesky factor of inv(X'X) (data and dummies);  X, Y  the data matrices
epsc = 1e-4;
[T, n] = size(y);
delta = zeros(1, n); sig = zeros(1, n);
for i = 1:n
    x = y(:, i) - mean(y(:, i));
    delta(i) = double((x(2:end)' * x(1:end-1)) / (x(1:end-1)' * x(1:end-1)) >= 0.9);
    Xi = ones(T - p, 1);
    for l = 1:p, Xi = [Xi, y(p-l+1:T-l, i)]; end %#ok<AGROW>
    e = y(p+1:end, i) - Xi * (Xi \ y(p+1:end, i));
    e = e - mean(e);
    sig(i) = sqrt(sum(e.^2) / (numel(e) - (p + 1)));
end
Y = y(p+1:end, :);
X = [];
for l = 1:p, X = [X, y(p-l+1:T-l, :)]; end %#ok<AGROW>
X = [X, ones(T - p, 1)];
k = n * p + 1;
Yd = [diag(delta .* sig) / lam; zeros(n * (p - 1), n); diag(sig); zeros(1, n)];
Xd = [kron(diag(1:p), diag(sig)) / lam, zeros(n * p, 1); zeros(n, k); zeros(1, n * p), epsc];
Ys = [Y; Yd]; Xs = [X; Xd];
df = size(Ys, 1) - k + 2;
XtXi = inv(Xs' * Xs);
B = XtXi * (Xs' * Ys);
U = Ys - Xs * B;
S = U' * U;
Lx = chol((XtXi + XtXi') / 2, 'lower');
end
