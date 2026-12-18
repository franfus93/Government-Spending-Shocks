function [b, sig, P, ps, ll] = sl_ms_regression(y, X, nstart)
% SL_MS_REGRESSION  Regression with two regimes that follow a Markov chain (Hamilton, 1989):
%       y_t = X_t b(:, s_t) + sig(s_t) e_t,   s_t = 1 or 2,   P(i, j) = Pr(s_t+1 = j | s_t = i).
%   Coefficients and variance all switch. Estimated by maximum likelihood with the EM algorithm
%   (Hamilton, 1990): Hamilton filter and Kim smoother, then weighted least squares by regime.
%   nstart  number of random starting points (default 40); the highest likelihood is kept
%   b       coefficients, one column per regime;  sig  standard deviations;  P  transition matrix
%   ps      T x 2 smoothed probabilities of the regimes;  ll  log likelihood
if nargin < 3 || isempty(nstart), nstart = 40; end
T = numel(y); k = size(X, 2); ll = -Inf;
b0 = X \ y; s0 = std(y - X * b0);
for st = 1:nstart
    bb = [b0 + 0.5 * randn(k, 1) .* abs(b0) * (st > 1), b0 + 0.5 * randn(k, 1) .* abs(b0)];
    sg = s0 * (0.5 + rand(1, 2)); Pm = [0.95 0.05; 0.05 0.95]; lold = -Inf;
    for it = 1:500
        % densities of each observation in each regime
        eta = zeros(T, 2);
        for s = 1:2, e = y - X * bb(:, s); eta(:, s) = exp(-0.5 * (e / sg(s)).^2) / (sqrt(2 * pi) * sg(s)); end
        % Hamilton filter
        xi = zeros(T, 2); pr = [0.5 0.5]; l = 0;
        for t = 1:T
            f = pr .* eta(t, :); c = sum(f);
            if c <= 0, c = realmin; f = pr * c; end
            xi(t, :) = f / c; l = l + log(c); pr = xi(t, :) * Pm;
        end
        % Kim smoother, and the expected number of transitions
        sm = xi; J = zeros(2, 2);
        for t = T-1:-1:1
            r = sm(t + 1, :) ./ max(xi(t, :) * Pm, realmin);
            joint = (xi(t, :)' * r) .* Pm; J = J + joint; sm(t, :) = sum(joint, 2)';
        end
        % weighted least squares by regime
        for s = 1:2
            w = sm(:, s); Xw = X .* repmat(w, 1, k);
            bb(:, s) = (Xw' * X) \ (Xw' * y); e = y - X * bb(:, s);
            sg(s) = max(sqrt(sum(w .* e.^2) / sum(w)), 1e-3 * s0);
        end
        Pm = J ./ repmat(sum(J, 2), 1, 2);
        if abs(l - lold) < 1e-7, break; end
        lold = l;
    end
    if l > ll, ll = l; b = bb; sig = sg; P = Pm; ps = sm; end
end
end
