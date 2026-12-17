function [b, alpha, alphas, mse] = sl_md_lasso_cv(Z, y, nfolds)
% SL_MD_LASSO_CV  LASSO with the penalty chosen by K-fold cross-validation.
%   Minimises (1/(2n)) ||y - a - Z b||^2 + alpha ||b||_1 by coordinate descent. Written to follow
%   scikit-learn's LassoCV with its default settings: a grid of 100 penalties, equally spaced
%   in logs between the smallest penalty that sets every coefficient to zero and one
%   thousandth of it (computed on the full sample); folds of consecutive observations (no
%   shuffling; the first folds take the extra observations); the penalty with the lowest mean
%   squared error averaged over folds; then a fit on the full sample.
%   The coordinate descent is iterated to a tighter tolerance than scikit-learn's default.
n = numel(y);
Zc = Z - repmat(mean(Z, 1), n, 1); yc = y - mean(y);
amax = max(abs(Zc' * yc)) / n;
alphas = exp(linspace(log(amax), log(amax * 1e-3), 100));
sizes = floor(n / nfolds) * ones(1, nfolds); sizes(1:mod(n, nfolds)) = sizes(1:mod(n, nfolds)) + 1;
stop = cumsum(sizes); start = stop - sizes + 1;
mse = zeros(nfolds, numel(alphas));
for f = 1:nfolds
    te = start(f):stop(f); tr = setdiff(1:n, te);
    mz = mean(Z(tr, :), 1); my = mean(y(tr));
    path = lasso_path(Z(tr, :) - repmat(mz, numel(tr), 1), y(tr) - my, alphas);
    for a = 1:numel(alphas)
        pred = my + (Z(te, :) - repmat(mz, numel(te), 1)) * path(:, a);
        mse(f, a) = mean((y(te) - pred).^2);
    end
end
[~, k] = min(mean(mse, 1));
alpha = alphas(k);
path = lasso_path(Zc, yc, alphas(1:k));
b = path(:, end);
end

function B = lasso_path(X, y, alphas)
% coefficients for a decreasing sequence of penalties, each started from the previous solution
[n, p] = size(X);
G = X' * X / n; c = X' * y / n;
b = zeros(p, 1); B = zeros(p, numel(alphas));
for a = 1:numel(alphas)
    for it = 1:100000
        chg = 0;
        for j = 1:p
            rho = c(j) - G(j, :) * b + G(j, j) * b(j);
            new = sign(rho) * max(abs(rho) - alphas(a), 0) / G(j, j);
            chg = max(chg, abs(new - b(j)));
            b(j) = new;
        end
        if chg < 1e-10, break; end
    end
    B(:, a) = b;
end
end
