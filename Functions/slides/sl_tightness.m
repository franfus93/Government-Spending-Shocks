function lam = sl_tightness(y, opt)
% SL_TIGHTNESS  Overall tightness of the Minnesota prior chosen by the marginal likelihood.
%   y data of the VAR;  opt settings (p, prior, trend; w optional volatility scales)
%   The marginal likelihood is computed on a grid of values and the best one is returned
%   (in the spirit of Giannone, Lenza and Primiceri, 2015, without a hyperprior).
GRID = [0.03 0.05 0.075 0.1 0.15 0.2 0.3 0.4 0.5 0.75 1 1.5 2 5];
w = []; if isfield(opt, 'w'), w = opt.w; end
trend = isfield(opt, 'trend') && opt.trend;
prior = 'minnesota'; if isfield(opt, 'prior'), prior = opt.prior; end
if strcmp(prior, 'flat'), error('sl_tightness:flat', 'TIGHTNESS = ''optimal'' has no meaning with PRIOR = ''flat'''); end
ml = nan(size(GRID));
for i = 1:numel(GRID)
    [~, ~, ~, ~, ~, ~, ml(i)] = sl_posterior(y, opt.p, GRID(i), w, trend, prior);
end
[~, i] = max(ml); lam = GRID(i);
fprintf('tightness chosen by the marginal likelihood: %.3g (log marginal likelihood %.1f; at 0.2: %.1f)\n', lam, ml(i), ml(GRID == 0.2));
if i == 1 || i == numel(GRID), fprintf('  note: this is at the edge of the grid of values tried\n'); end
end
