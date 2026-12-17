function [e, b, t, r2] = sl_clean(y, X)
% SL_CLEAN  Residual of an OLS regression of y on a constant and the columns of X.
%   e   residual (the cleaned series)      b  coefficients (constant first)
%   t   t-statistics (homoskedastic)       r2 share of the variance of y removed
T = numel(y); Z = [ones(T, 1), X];
if any(isnan(Z(:))) || any(isnan(y)), error('sl_clean:nan', 'Missing values in the cleaning regression'); end
b = Z \ y; e = y - Z * b;
se = sqrt(diag(inv(Z' * Z)) * (e' * e) / (T - size(Z, 2)));
t = b ./ se; r2 = 1 - var(e) / var(y);
end
