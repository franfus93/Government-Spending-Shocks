function [tq, sur, news] = sl_shock_series(d, cols, opt)
% SL_SHOCK_SERIES  Structural shocks at the posterior mean, in standard deviations.
%   tq  time in years (quarters dated by their last month), sur and news the two shocks
y = zeros(numel(d.YEAR), numel(cols));
for j = 1:numel(cols), y(:, j) = d.(cols{j}); end
prior = 'minnesota'; if isfield(opt, 'prior'), prior = opt.prior; end
[B, S, df, ~, X, Y] = sl_posterior(y, opt.p, opt.lam, sl_covid_w(d, y, opt), isfield(opt, 'trend') && opt.trend, prior);
L = chol(S / (df - numel(cols) - 1), 'lower');
eta = (L \ (Y - X * B)')';
eta = eta ./ repmat(sqrt(mean((eta - repmat(mean(eta, 1), size(eta, 1), 1)).^2, 1)), size(eta, 1), 1);
sur = eta(:, strcmp(cols, 'FEDGOV'));
news = eta(:, strcmp(cols, 'F_cl'));
yy = d.YEAR(opt.p+1:end); qq = d.QUARTER(opt.p+1:end);
tq = yy + (3 * qq - 1) / 12;
end
