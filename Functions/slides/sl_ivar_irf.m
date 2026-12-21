function [irf1, irf2, logml] = sl_ivar_irf(y, D, opt, tau, nu)
% SL_IVAR_IRF  Interacted VAR: the coefficients differ between two periods, and the difference
%   is shrunk towards zero. Posterior draws of the recursive impulse responses in each period.
%     y_t = c + A(L) y_t-1 + D_t [dc + dA(L) y_t-1] + u_t
%   y     T x n data;  D  T x 1, 1 in the second period and 0 in the first
%   opt   opt.p lags, opt.lam tightness of the Minnesota prior on A (as in sl_posterior.m),
%         opt.draws, opt.hor, opt.w optional volatility scales
%   tau   tightness of the prior on dA: same form as the Minnesota prior, centred on zero.
%         Small tau: the two periods share the coefficients. Large tau: separate VARs.
%   nu    weight of the common covariance matrix in that of the second period, in observations
%         (default 20): Sigma_2 = (U_2'U_2 + nu * Sigma) / (T_2 + nu)
%   irf1, irf2  draws x horizons x variables x shocks, first and second period
%   logml       log marginal likelihood, to choose tau
if nargin < 5 || isempty(nu), nu = 20; end
epsc = 1e-4; [T, n] = size(y); p = opt.p; lam = opt.lam;
w = ones(T, 1); if isfield(opt, 'w') && ~isempty(opt.w), w = opt.w(:); end
wr = w(p+1:end); cal = w == 1;
delta = zeros(1, n); sig = zeros(1, n);
for i = 1:n                                             % as in sl_posterior.m
    x = y(:, i) - mean(y(:, i));
    delta(i) = double((x(2:end)' * x(1:end-1)) / (x(1:end-1)' * x(1:end-1)) >= 0.9);
    Xi = ones(T - p, 1);
    for l = 1:p, Xi = [Xi, y(p-l+1:T-l, i)]; end %#ok<AGROW>
    reg = cal(p+1:end);
    e = y(p+1:end, i) - Xi * (Xi(reg, :) \ y([false(p, 1); reg], i));
    e = e(reg) - mean(e(reg));
    sig(i) = sqrt(sum(e.^2) / (numel(e) - (p + 1)));
end
Y = y(p+1:end, :); X = [];
for l = 1:p, X = [X, y(p-l+1:T-l, :)]; end %#ok<AGROW>
X = [X, ones(T - p, 1)]; k = size(X, 2);
Dr = D(p+1:end); Dr = Dr(:);
X = [X, X .* repmat(Dr, 1, k)];                          % coefficients, then their change in the second period
Y = Y ./ repmat(wr, 1, n); X = X ./ repmat(wr, 1, 2 * k);
M = kron(diag(1:p), diag(sig));
Yd = [diag(delta .* sig) / lam; zeros(n * (p - 1), n); diag(sig); zeros(1, n); zeros(n * p + 1, n)];
Xd = [M / lam, zeros(n * p, 1), zeros(n * p, k); zeros(n, 2 * k); zeros(1, n * p), epsc, zeros(1, k); ...
      zeros(n * p, k), M / tau, zeros(n * p, 1); zeros(1, k), zeros(1, n * p), epsc];
Ys = [Y; Yd]; Xs = [X; Xd]; K = 2 * k;
df = size(Ys, 1) - K + 2;
XtXi = inv(Xs' * Xs); B = XtXi * (Xs' * Ys); U = Ys - Xs * B; S = U' * U;
Lx = chol((XtXi + XtXi') / 2, 'lower');
Bd = (Xd' * Xd) \ (Xd' * Yd); Ud = Yd - Xd * Bd; Sd = Ud' * Ud;
v0 = size(Yd, 1) - K; v1 = size(Ys, 1) - K; Tn = size(Y, 1);
lg = @(v) sum(gammaln((v + 1 - (1:n)) / 2));
logml = -n * Tn / 2 * log(pi) + lg(v1) - lg(v0) + n / 2 * (ld(Xd' * Xd) - ld(Xs' * Xs)) ...
        + v0 / 2 * ld(Sd) - v1 / 2 * ld(S) - n * sum(log(wr));
C = chol(inv((S + S') / 2)); T2 = sum(Dr);
irf1 = zeros(opt.draws, opt.hor, n, n); irf2 = irf1; i = 0;
while i < opt.draws
    Z = randn(df, n) * C; Sig = inv(Z' * Z);
    [Ls, flag] = chol((Sig + Sig') / 2, 'lower'); if flag ~= 0, continue; end
    PI = B + Lx * randn(K, n) * Ls';
    P1 = PI(1:k, :); P2 = P1 + PI(k+1:end, :);
    A1 = comp(P1, n, p); A2 = comp(P2, n, p);
    if max(abs(eig(A1))) >= 1 || max(abs(eig(A2))) >= 1, continue; end
    U2 = Y(Dr == 1, :) - X(Dr == 1, :) * PI;             % residuals of the second period (scaled)
    Sig2 = (U2' * U2 + nu * Sig) / (T2 + nu);
    L2 = chol((Sig2 + Sig2') / 2, 'lower');
    i = i + 1; M1 = eye(n * p); M2 = M1;
    for h = 1:opt.hor
        irf1(i, h, :, :) = M1(1:n, 1:n) * Ls; irf2(i, h, :, :) = M2(1:n, 1:n) * L2;
        M1 = M1 * A1; M2 = M2 * A2;
    end
end
end

function A = comp(PI, n, p)
A = zeros(n * p); A(1:n, :) = PI(1:n*p, :)'; A(n+1:end, 1:n*(p-1)) = eye(n * (p - 1));
end

function l = ld(A)
l = 2 * sum(log(diag(chol((A + A') / 2))));
end
