%% slides_regime.m  -  Do the responses to fiscal shocks change after 2020?
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The model predicts that the effect of fiscal shocks on consumption inequality depends on the
%  response of monetary policy. The years since 2020 are the only candidate in the sample for a
%  period in which monetary policy did not lean against fiscal expansions. This script compares
%  the responses to the two shocks before and since REGIME_START.
%
%  Method
%   1. The news and surprise shocks are the recursive shocks of the model of slides_bvar.m,
%      estimated on the whole sample (posterior mean), with the volatility of the Covid quarters
%      scaled as in Lenza and Primiceri (2022). They are expressed in the units of normal times.
%   2. For each variable and horizon h, a local projection of the variable h quarters ahead on
%      the shock, the shock times a dummy for the second period, the other shock (also times
%      the dummy) and the lags of the VAR. Observations are weighted by the inverse of the
%      volatility scale; Newey-West standard errors.
%   3. The fiscal impulse is not the same in the two periods: government spending rises far more
%      after a news shock since 2020. With NORMALISE = true the responses of the second period
%      are rescaled to the same increase in spending as in the first period: cumulated over the
%      horizon for the news shock, on impact for the surprise shock.
%
%  The second period is short (21 quarters with the settings below), so the estimates are
%  imprecise and the standard errors are probably too small. The results are descriptive.
%
%  Output, in Figures/<sample>/:
%    regime_news.png       responses to the news shock, before and since REGIME_START
%    regime_surprise.png   responses to the surprise shock
%  and, printed, the responses with their standard errors.
%
%  Run from the repository root:  >> slides_regime
%  Needs no toolbox. Also runs in GNU Octave. Data: Data/dataset.csv (build_dataset.m).

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
o.SAMPLE = [1981 4; 2025 2];        % first and last quarter [year quarter]: the sample must include the second period
o.MEASURE = 'sd';                   % the inequality measure:
                                    %   'sd'        standard deviation of log consumption (main)
                                    %   '9010'      gap between the 90th and 10th percentiles of log consumption
                                    %   '9050'      gap between the 90th and 50th percentiles (upper half)
                                    %   '5010'      gap between the 50th and 10th percentiles (lower half)
                                    %   'gini'      Gini of consumption
                                    %   'gini_log'  Gini of log consumption
o.SMALL_DURABLES = false;           % false: consumption is nondurables and services (main). true: small durables
                                    % (furniture and household equipment, entertainment equipment, jewellery) are added.
o.PREVIOUS_QUARTER = true;          % true: each quarter uses the households also observed in the previous quarter, as
                                    % Coibion et al. (2017) do. false: every household with three months in the quarter.
o.TRIMMING = 'pooled';              % how consumption is trimmed at the 1st and 99th percentiles:
                                    %   'pooled'   limits fixed in real terms over the whole sample (Coibion et al.)
                                    %   'quarter'  the percentiles of each quarter
o.SPENDING = 'total';               % government spending: 'total' (federal, state and local) or 'federal'
o.NEWS = 'federal';                 % the SPF forecast behind the news variable: of 'federal' spending or of 'total'
                                    % government spending
o.NEWS_MEASURE = 'cleaned';         % the news variable:
                                    %   'cleaned'           F(1,4) cleaned of the SPF GDP growth forecast and its revision (main)
                                    %   'raw'               F(1,4) as it is
                                    %   'gdp_forecast'      F(1,4) cleaned of the SPF GDP growth forecast only
                                    %   'previous'          F(1,4) cleaned of the previous round's SPF GDP growth forecast
                                    %   'greenbook'         F(1,4) cleaned of the Greenbook GDP growth forecast (to 2019Q4)
                                    %   'revision'          the forecast revision n as it is
                                    %   'revision_cleaned'  n cleaned of the SPF GDP growth forecast and its revision
o.EXTRAS = {'GS1', 'VIX'};           % the variables between consumption and inequality, in this order.
                                    % Available in the data set:
                                    %   GS1 1-year Treasury rate   FED_FUNDS fed funds rate   TB3MS 3-month bill rate
                                    %   x10YBOND 10-year yield     T5YFFM 5-year yield minus fed funds rate
                                    %   UNRATE unemployment rate   VIX                        BAASPREAD Baa spread
                                    %   SUR federal surplus        DEBT federal debt to GDP   TAX federal receipts
                                    %   CONF Michigan sentiment    CCI OECD consumer confidence (ends 2023Q4)
                                    %   HOURS hours worked         RWAGE real compensation    INV investment
                                    %   INFL PCE inflation         SP500 real stock prices    OIL real oil price
                                    % Any other name is looked up in FRED-QD (Data/FRED-QD_2026-11.csv), for example
                                    % 'PRFIx' (residential investment): in logs x 100 where FRED-QD uses logs.
o.PRIOR = 'minnesota';              % the prior on the VAR coefficients:
                                    %   'minnesota'          random walk for persistent series, white noise otherwise (main)
                                    %   'minnesota_soc'      adds the sum-of-coefficients prior (unit roots without drift)
                                    %   'minnesota_soc_dio'  adds also the dummy-initial-observation prior (allows cointegration)
                                    %   'flat'               no prior information: centred on OLS
o.TIGHTNESS = 0.5;                  % overall tightness of the Minnesota prior: smaller is tighter.
                                    %   'optimal' chooses the value with the highest marginal likelihood
o.LAGS = 4;                         % number of lags
o.TREND = false;                    % true: a linear time trend in every equation of the VAR

REGIME_START = [2020 2];            % first quarter of the second period [year quarter]
HORIZON = 8;                        % quarters after the shock. Beyond 8 the second period has too few observations.
NORMALISE = true;                   % true: second-period responses rescaled to the same increase in spending

[d, cfg, extras, lab] = sl_setup(root, o, 0);
if 4 * o.SAMPLE(2, 1) + o.SAMPLE(2, 2) < 4 * REGIME_START(1) + REGIME_START(2) + HORIZON + 4
    error('slides_regime:sample', 'SAMPLE must end well after REGIME_START');
end
out = @(name) fullfile(cfg.out, name);
cols = sl_cols(extras, 'INEQ'); n = numel(cols); p = cfg.p;
y = sl_matrix(d, cols); T = size(y, 1);

%% 1. The two shocks, from the VAR on the whole sample
w = sl_covid_w(d, y, cfg);                              % volatility scales of the Covid quarters
if isempty(w), w = ones(T, 1); end
[B, ~, ~, ~, X, Y] = sl_posterior(y, p, cfg.lam, w, cfg.trend, cfg.prior);
U = Y - X * B;                                          % residuals, divided by the volatility scale
L = chol(U' * U / size(U, 1), 'lower');
tt = (p + 1:T)'; wr = w(tt);
E = (U / L') .* repmat(wr, 1, n);                       % recursive shocks, in the units of normal times
Z = double(4 * d.YEAR(tt) + d.QUARTER(tt) >= 4 * REGIME_START(1) + REGIME_START(2));
lagsX = zeros(numel(tt), n * p);
for l = 1:p, lagsX(:, (l - 1) * n + (1:n)) = y(tt - l, :); end
fprintf('first period: %d quarters; second period, from %dQ%d: %d quarters\n', sum(Z == 0), REGIME_START(1), REGIME_START(2), sum(Z == 1));

%% 2. Local projections, and 3. the same fiscal impulse in the two periods
SHOCK = [find(strcmp(cols, 'F_cl')), 1]; NAME = {'news', 'surprise'};
shown = find(~strcmp(cols, 'F_cl'));
label = cell(1, n); for j = 1:n, label{j} = sl_label(cols{j}); end
label{1} = lab.spending;
for s = 1:2
    R = nan(HORIZON + 1, n, 4);                         % response and standard error, first and second period
    for v = shown
        for h = 0:HORIZON
            k = (1:numel(tt) - h)';
            wgt = 1 ./ max(wr(k), wr(k + h));
            [R(h + 1, v, 1), R(h + 1, v, 2), R(h + 1, v, 3), R(h + 1, v, 4)] = ...
                sl_lp_state(y(tt(k) + h, v), E(k, SHOCK(s)), E(k, SHOCK(3 - s)), Z(k), lagsX(k, :), wgt, h + 1);
        end
    end
    ratio = 1;
    if NORMALISE
        if s == 1, ratio = sum(R(:, 1, 1)) / sum(R(:, 1, 3)); how = sprintf('cumulated over %d quarters', HORIZON);
        else, ratio = R(1, 1, 1) / R(1, 1, 3); how = 'on impact';
        end
        fprintf('%s shock: second-period responses multiplied by %.2f, for the same increase in spending %s\n', NAME{s}, ratio, how);
        R(:, :, 3:4) = R(:, :, 3:4) * abs(ratio);
    end
    fprintf('%s shock: response in the first period | in the second period (standard error)\n', NAME{s});
    for v = shown
        fprintf('  %-24s', lower(label{v}));
        for h = 0:2:HORIZON, fprintf(' q%d %+.2f | %+.2f (%.2f)', h, R(h + 1, v, 1), R(h + 1, v, 3), R(h + 1, v, 4)); end
        fprintf('\n');
    end
    % figure: first period in black with a grey band, second period in red with dashed bands (one standard error)
    np = numel(shown); nc = 3; nr = ceil(np / nc); wd = 4.6 * nc; hg = 4.0 * nr + 0.5;
    fig = sl_fig_open(wd, hg, ['regime_' NAME{s}]);
    ml = 0.70 / wd; mr = 0.15 / wd; mt = 0.60 / hg; gx = 0.70 / wd; gy = 1.15 / hg;
    aw = (1 - ml - mr - (nc - 1) * gx) / nc; ah = (1 - mt - nr * gy) / nr; x = 0:HORIZON; RED = [0.80 0.15 0.15];
    for i = 1:np
        v = shown(i); r = ceil(i / nc); c = i - (r - 1) * nc;
        axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - r * ah - (r - 1) * gy, aw, ah]); %#ok<LAXES>
        a = R(:, v, 1)'; sa = R(:, v, 2)'; b = R(:, v, 3)'; sb = R(:, v, 4)';
        fill([x, fliplr(x)], [a + sa, fliplr(a - sa)], [0.82 0.82 0.82], 'EdgeColor', 'none'); hold on;
        plot(x, a, 'k-', 'LineWidth', 2.0);
        plot(x, b, '-', 'Color', RED, 'LineWidth', 2.0);
        plot(x, b - sb, '--', 'Color', RED, 'LineWidth', 1.0); plot(x, b + sb, '--', 'Color', RED, 'LineWidth', 1.0);
        plot([0 HORIZON], [0 0], 'k:', 'LineWidth', 0.8); hold off;
        xlim([0 HORIZON]); set(gca, 'FontName', 'Times', 'FontSize', 16, 'Box', 'on');
        xlabel(label{v}, 'FontName', 'Times', 'FontSize', 18);
    end
    first = sprintf('Before %dQ%d', REGIME_START(1), REGIME_START(2)); second = sprintf('Since %dQ%d', REGIME_START(1), REGIME_START(2));
    if NORMALISE, second = [second ', same increase in spending']; end %#ok<AGROW>
    sl_legend([0.05, 1 - 0.50 / hg, 0.90, 0.40 / hg], {first, [0 0 0], '-', 2.0; second, RED, '-', 2.0});
    sl_fig_save(fig, out(['regime_' NAME{s} '.png']));
end
