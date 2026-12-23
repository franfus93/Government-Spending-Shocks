function R = sl_run_var(root, o, favar, level)
% SL_RUN_VAR  Estimate one version of the model and return the responses to the two shocks.
%   o       settings, as in slides_bvar.m (SAMPLE, MEASURE, ..., EXTRAS, PRIOR, TIGHTNESS, LAGS, TREND)
%           o.BEFORE, optional: cell array of variables ordered after spending and before the news
%           variable, so that the news shock is orthogonal to their innovations (default none)
%   favar   optional, true: FRED-QD factors are added one at a time (up to six) until the model
%           is informationally sufficient, as in slides_favar.m (default false)
%   level   optional, significance level of the sufficiency tests that choose the factors (0.10)
%   R.news, R.sur   cell arrays, one draws x horizons array per variable (factors left out)
%   R.cols, R.label names and labels of those variables;  R.nf  number of factors
%   R.p_fall        P(inequality falls after a surprise shock, cumulated over two years)
%   R.shock         the news shock at the posterior mean, one value per quarter from lag + 1
if nargin < 3 || isempty(favar), favar = false; end
if nargin < 4 || isempty(level), level = 0.10; end
if favar, nload = 6; else, nload = 0; end
before = {}; if isfield(o, 'BEFORE'), before = o.BEFORE; end      % variables ordered between spending and the news variable
[d, cfg, extras, lab] = sl_setup(root, o, nload);
top = getenv('SLIDES_FIGURE_DIR'); if isempty(top), top = fullfile(root, 'Figures'); end
f = cfg.out;                                           % folders made by sl_setup and not used here
while ~strcmp(f, top) && exist(f, 'dir') && numel(dir(f)) == 2, rmdir(f); f = fileparts(f); end
nf = 0;
if favar
    nf = 6;
    for k = 0:6
        cn = sl_cols(extras, 'INEQ', 'F_cl', before, k);
        t = sl_sufficiency(d, cn, 'F_cl', d.FACTORS, k, cfg.p, sl_covid_w(d, sl_matrix(d, cn), cfg), cfg.trend);
        if sum(t.surprise < level) + sum(t.news < level) == 0, nf = k; break; end
    end
    fprintf('factors: %d\n', nf);
end
cols = sl_cols(extras, 'INEQ', 'F_cl', before, nf);
if cfg.optimal
    yy = sl_matrix(d, cols); cfg.w = sl_covid_w(d, yy, cfg);
    cfg.lam = sl_tightness(yy, cfg); cfg = rmfield(cfg, 'w');
end
[news, sur] = sl_irfs(d, cols, 'F_cl', cfg);
keep = find(~strncmp(cols, 'PC', 2));
R.cols = cols(keep); R.nf = nf; R.news = cell(1, numel(keep)); R.sur = R.news; R.label = R.news;
for j = 1:numel(keep)
    R.news{j} = news(:, :, keep(j)); R.sur{j} = sur(:, :, keep(j)); R.label{j} = sl_label(cols{keep(j)});
end
R.label{strcmp(R.cols, 'FEDGOV')} = lab.spending;
R.label{strcmp(R.cols, 'F_cl')} = 'Fiscal News';
yy = sl_matrix(d, cols);
[B, ~, ~, ~, X, Y] = sl_posterior(yy, cfg.p, cfg.lam, sl_covid_w(d, yy, cfg), cfg.trend, cfg.prior);
U = Y - X * B; E = (chol(U' * U / size(U, 1), 'lower') \ U')';
R.shock = E(1:size(yy, 1) - cfg.p, strcmp(cols, 'F_cl'));
zs = R.sur{strcmp(R.cols, 'INEQ')};
R.p_fall = mean(sum(zs(:, 1:9), 2) < 0);
zn = R.news{strcmp(R.cols, 'INEQ')}; q = sl_pctile(zn, [16 50 84]);
fprintf('  news: inequality on impact %+.2f [%+.2f, %+.2f];  surprise: P(inequality falls over two years) %.2f\n', q(2, 1), q(1, 1), q(3, 1), R.p_fall);
end
