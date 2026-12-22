%% regime_methods.m  -  Four ways to compare the responses before and since 2020
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  The model of slides_bvar.m on 1981Q4-2025Q2, with the responses to the news shock allowed to
%  differ between the period before REGIME_START and the period since. Four methods:
%
%  1. Weighted VAR (power prior). The VAR of the recent period uses all the observations, with
%     those of the first period given a weight a < 1. The weight is chosen on a grid as the one
%     with the highest marginal likelihood of the recent period given the first. The VAR of the
%     first period uses the observations of that period only.
%  2. Local projections with a state. The shocks come from the VAR of the whole sample; the
%     response at each horizon differs in the recent period (Newey-West standard errors). The
%     recent responses are rescaled to the same cumulated increase in spending.
%  3. Interacted VAR. One VAR whose coefficients change in the recent period; the change is
%     shrunk towards zero with a tightness chosen by the marginal likelihood (sl_ivar_irf.m).
%  4. Time-varying VAR by local likelihood. The VAR is estimated around each date with kernel
%     weights (Giraitis, Kapetanios and Yates, 2014; Petrova, 2019), so that the coefficients
%     drift over time and no date for the change is imposed.
%
%  In all of them the prior, the lags, the identification and the scaling of the volatility of
%  the Covid quarters (Lenza and Primiceri, 2022) are those of slides_bvar.m.
%
%  Output in Figures/<sample>/regime_methods/: one figure per method with the responses to the
%  news shock before (left) and since (right), and regime_tvp_path.png with the responses over
%  time of method 4. A table that compares the four methods is printed at the end.
%
%  Run from the repository root:  >> regime_methods
%  Needs no toolbox. Also runs in GNU Octave. Allow several minutes.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
o.SAMPLE = [1981 4; 2025 2];
o.MEASURE = 'sd';
o.SMALL_DURABLES = false;
o.PREVIOUS_QUARTER = true;
o.TRIMMING = 'pooled';
o.SPENDING = 'total';
o.NEWS = 'federal';
o.NEWS_MEASURE = 'cleaned';
o.EXTRAS = {'GS1', 'VIX'};
o.PRIOR = 'minnesota';
o.TIGHTNESS = 0.5;
o.LAGS = 4;
o.TREND = false;
REGIME_START = [2020 2];        % first quarter of the recent period
HORIZON = 8;                    % quarters after the shock
GRID_WEIGHT = [0.01 0.02 0.05 0.1 0.2 0.35 0.5 0.75 1];   % method 1: weights tried for the first period
GRID_TAU = [0.005 0.01 0.02 0.05 0.1 0.2 0.5 1];                     % method 3: tightness tried for the change in the coefficients
BANDWIDTH = 16;                 % method 4: standard deviation of the Gaussian kernel, in quarters
TVP_DATES = [1990 1; 1995 1; 2000 1; 2005 1; 2010 1; 2015 1; 2019 1; 2022 4];   % method 4: dates of estimation
TVP_BEFORE = [2005 1]; TVP_SINCE = [2022 4];              % method 4: the two dates compared with the other methods
%% ---------------------------------------------------------------------------

sl_set_seed(2032);
[d, cfg, extras, lab] = sl_setup(root, o, 0);
cfg.out = fullfile(cfg.out, 'regime_methods'); if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
out = @(name) fullfile(cfg.out, name);
cols = sl_cols(extras, 'INEQ'); n = numel(cols); p = cfg.p;
y = sl_matrix(d, cols); T = size(y, 1); H = HORIZON; cfg.hor = H + 1;
vol = sl_covid_w(d, y, cfg); if isempty(vol), vol = ones(T, 1); end
key = 4 * d.YEAR + d.QUARTER;
Z = double(key >= 4 * REGIME_START(1) + REGIME_START(2));
fprintf('first period: %d quarters; recent period: %d quarters\n', sum(1 - Z), sum(Z));
iN = find(strcmp(cols, 'F_cl'));                        % the news shock
MAIN = {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'}; [~, im] = ismember(MAIN, cols);
LABEL = cell(1, numel(im)); for j = 1:numel(im), LABEL{j} = sl_label(MAIN{j}); end
LABEL{1} = lab.spending;
NAMES = {sprintf('Before %dQ%d', REGIME_START), sprintf('Since %dQ%d', REGIME_START)};
BLUE = sl_shock_colours('news');
pick = @(irf) arrayfun(@(v) irf(:, :, v, iN), im, 'UniformOutput', false);   % draws x horizons, one cell per variable
tiny = 1e-8;                                            % weight of the observations left out
RES = struct('name', {}, 'A', {}, 'B', {});             % the four methods, for the table

%% 1. Weighted VAR, with the weight of the first period chosen by the marginal likelihood
fprintf('\n1. Weighted VAR (power prior)\n');
lml = nan(size(GRID_WEIGHT));
for g = 1:numel(GRID_WEIGHT)
    om1 = max(GRID_WEIGHT(g) * (1 - Z), tiny) + Z;       % first period weighted, recent period in full
    om0 = max(GRID_WEIGHT(g) * (1 - Z), tiny) + tiny * Z;   % first period weighted, recent period left out
    lml(g) = sl_power_c(y, p, cfg, vol, om1) - sl_power_c(y, p, cfg, vol, om0);
    fprintf('  weight %.2f: log marginal likelihood of the recent period %.1f\n', GRID_WEIGHT(g), lml(g));
end
[~, g] = max(lml); a = GRID_WEIGHT(g);
fprintf('  chosen weight of the first period: %.2f\n', a);
om = {max(1 - Z, tiny), max(a * (1 - Z), tiny) + Z}; IR = cell(1, 2);
for r = 1:2
    opt = cfg; opt.w = vol ./ sqrt(om{r}); opt.cal = vol == 1; opt.nobs = sum(om{r}(p+1:end));
    IR{r} = sl_minnesota_irf(y, opt);
end
RES(1) = struct('name', sprintf('1. Weighted VAR (weight %.2f)', a), 'A', {pick(IR{1})}, 'B', {pick(IR{2})});
sl_figure_shocks(RES(1).A, RES(1).B, LABEL, NAMES, out('regime_weighted_var.png'), true, [], BLUE);

%% 2. Local projections with a state
fprintf('\n2. Local projections\n');
[B, ~, ~, ~, X, Y] = sl_posterior(y, p, cfg.lam, vol, cfg.trend, cfg.prior);
U = Y - X * B; L = chol(U' * U / size(U, 1), 'lower');
tt = (p + 1:T)'; wr = vol(tt);
E = (U / L') .* repmat(wr, 1, n);                       % recursive shocks, in the units of normal times
Zr = Z(tt); lagsX = zeros(numel(tt), n * p);
for l = 1:p, lagsX(:, (l - 1) * n + (1:n)) = y(tt - l, :); end
R = nan(H + 1, numel(im), 4);
for j = 1:numel(im)
    for h = 0:H
        k = (1:numel(tt) - h)'; wgt = 1 ./ max(wr(k), wr(k + h));
        [R(h + 1, j, 1), R(h + 1, j, 2), R(h + 1, j, 3), R(h + 1, j, 4)] = ...
            sl_lp_state(y(tt(k) + h, im(j)), E(k, iN), E(k, 1), Zr(k), lagsX(k, :), wgt, h + 1);
    end
end
ratio = sum(R(:, 1, 1)) / sum(R(:, 1, 3));
fprintf('  recent responses multiplied by %.2f, for the same increase in spending cumulated over %d quarters\n', ratio, H);
R(:, :, 3:4) = R(:, :, 3:4) * abs(ratio);
nd = 4000; A = cell(1, numel(im)); Bc = A;               % normal draws around the estimates, for the bands
for j = 1:numel(im)
    A{j} = repmat(R(:, j, 1)', nd, 1) + randn(nd, H + 1) .* repmat(R(:, j, 2)', nd, 1);
    Bc{j} = repmat(R(:, j, 3)', nd, 1) + randn(nd, H + 1) .* repmat(R(:, j, 4)', nd, 1);
end
RES(2) = struct('name', '2. Local projections', 'A', {A}, 'B', {Bc});
sl_figure_shocks(A, Bc, LABEL, {NAMES{1}, [NAMES{2} ', same spending']}, out('regime_local_projections.png'), true, [], BLUE);

%% 3. Interacted VAR
fprintf('\n3. Interacted VAR\n');
opt = cfg; opt.w = vol; lml = nan(size(GRID_TAU));
for g = 1:numel(GRID_TAU)
    o1 = opt; o1.draws = 1; [~, ~, lml(g)] = sl_ivar_irf(y, Z, o1, GRID_TAU(g));
    fprintf('  tightness %.3f: log marginal likelihood %.1f\n', GRID_TAU(g), lml(g));
end
[~, g] = max(lml); tau = GRID_TAU(g);
fprintf('  chosen tightness of the change in the coefficients: %.3f\n', tau);
[I1, I2] = sl_ivar_irf(y, Z, opt, tau);
RES(3) = struct('name', sprintf('3. Interacted VAR (tightness %.3f)', tau), 'A', {pick(I1)}, 'B', {pick(I2)});
sl_figure_shocks(RES(3).A, RES(3).B, LABEL, NAMES, out('regime_interacted_var.png'), true, [], BLUE);

%% 4. Time-varying VAR by local likelihood
fprintf('\n4. Time-varying VAR (kernel weights, bandwidth %d quarters)\n', BANDWIDTH);
nt = size(TVP_DATES, 1); TV = cell(1, nt); tk = 4 * TVP_DATES(:, 1) + TVP_DATES(:, 2);
for i = 1:nt
    om = max(exp(-0.5 * ((key - tk(i)) / BANDWIDTH).^2), tiny);
    opt = cfg; opt.draws = min(cfg.draws, 2000); opt.w = vol ./ sqrt(om); opt.cal = vol == 1; opt.nobs = sum(om(p+1:end));
    TV{i} = pick(sl_minnesota_irf(y, opt));
    fprintf('  %dQ%d: effective number of quarters %.0f\n', TVP_DATES(i, :), opt.nobs);
end
ib = find(tk == 4 * TVP_BEFORE(1) + TVP_BEFORE(2)); is = find(tk == 4 * TVP_SINCE(1) + TVP_SINCE(2));
RES(4) = struct('name', sprintf('4. Time-varying VAR (%dQ%d, %dQ%d)', TVP_BEFORE, TVP_SINCE), 'A', {TV{ib}}, 'B', {TV{is}});
sl_figure_shocks(TV{ib}, TV{is}, LABEL, {sprintf('Around %dQ%d', TVP_BEFORE), sprintf('Around %dQ%d', TVP_SINCE)}, out('regime_tvp.png'), true, [], BLUE);
% the responses over time: 1-year rate after two quarters, consumption after four, inequality on impact
SHOWN = {2, 3, 'Rate, 2 quarters'; 3, 5, 'Consumption, 4 quarters'; 5, 1, 'Inequality, impact'};
tq = TVP_DATES(:, 1) + (TVP_DATES(:, 2) - 1) / 4;
f = sl_fig_open(9, 6.6, 'regime_tvp_path');
for r = 1:3
    q = zeros(3, nt);
    q = zeros(5, nt);
    for i = 1:nt, q(:, i) = sl_pctile(TV{i}{SHOWN{r, 1}}(:, SHOWN{r, 2}), [16 50 84 5 95]); end
    axes('Position', [0.14, 0.70 - (r - 1) * 0.31, 0.83, 0.24]); hold on; %#ok<LAXES>
    fill([tq; flipud(tq)]', [q(5, :), fliplr(q(4, :))], BLUE(1, :) + 0.86 * (1 - BLUE(1, :)), 'EdgeColor', 'none');
    fill([tq; flipud(tq)]', [q(3, :), fliplr(q(1, :))], BLUE(1, :) + 0.72 * (1 - BLUE(1, :)), 'EdgeColor', 'none');
    plot([tq(1) tq(end)], [0 0], '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.6);
    plot(tq, q(2, :), '-o', 'Color', BLUE(1, :), 'MarkerFaceColor', BLUE(1, :), 'LineWidth', 2.0, 'MarkerSize', 4); hold off;
    xlim([tq(1) tq(end)]);
    set(gca, 'FontName', 'Times', 'FontSize', 13, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top');
    ylabel(SHOWN{r, 3}, 'FontName', 'Times', 'FontSize', 13);
end
sl_fig_save(f, out('regime_tvp_path.png'));

%% the four methods compared: news shock, median [68% band] before | since, and P(before > since)
fprintf('\nNews shock: before | since (68%% band), and probability that the response was larger before\n');
ROWS = {2, 2, '1-year rate, 2 quarters'; 3, 4, 'consumption, 4 quarters'; 4, 4, 'GDP, 4 quarters'; 5, 0, 'inequality, impact'; 5, 2, 'inequality, 2 quarters'};
for m = 1:numel(RES)
    fprintf('\n%s\n', RES(m).name);
    for r = 1:size(ROWS, 1)
        a1 = RES(m).A{ROWS{r, 1}}(:, ROWS{r, 2} + 1); b1 = RES(m).B{ROWS{r, 1}}(:, ROWS{r, 2} + 1);
        qa = sl_pctile(a1, [16 50 84]); qb = sl_pctile(b1, [16 50 84]); nn = min(numel(a1), numel(b1));
        fprintf('  %-26s %+.2f [%+.2f, %+.2f] | %+.2f [%+.2f, %+.2f]   P %.2f\n', ROWS{r, 3}, qa(2), qa(1), qa(3), qb(2), qb(1), qb(3), mean(a1(1:nn) > b1(1:nn)));
    end
end
