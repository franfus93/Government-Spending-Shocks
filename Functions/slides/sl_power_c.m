function c = sl_power_c(y, p, cfg, vol, om)
% SL_POWER_C  Log normalising constant of the VAR posterior when observation t has weight om(t)
%   (its likelihood raised to the power om(t)), up to terms that depend on the prior only.
%   The difference between two calls with the same prior is a log marginal likelihood:
%   sl_power_c(all the weights) - sl_power_c(recent period left out) is that of the recent period
%   given the first one. vol: volatility scales of the observations (sl_covid_w.m).
n = size(y, 2);
ne = sum(om(p+1:end));                                   % effective number of observations
[~, S, ~, Lx] = sl_posterior(y, p, cfg.lam, vol ./ sqrt(om), cfg.trend, cfg.prior, vol == 1, ne);
v1 = n + ne;                                             % the Minnesota dummies add n degrees of freedom
lg = sum(gammaln((v1 + 1 - (1:n)) / 2));
ldS = 2 * sum(log(diag(chol((S + S') / 2))));
ldX = -2 * sum(log(diag(Lx)));                           % log determinant of X'X (data and dummies)
c = -n * ne / 2 * log(pi) + lg - n / 2 * ldX - v1 / 2 * ldS - n * sum(om(p+1:end) .* log(vol(p+1:end)));
end
