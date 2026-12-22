%% slides_regime.m  -  Do the responses to fiscal shocks depend on the monetary-fiscal policy mix?
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  The model predicts that the effect of fiscal shocks on consumption inequality depends on the
%  response of monetary policy. This script estimates the model of slides_bvar.m separately for
%  two regimes of the policy mix.
%
%  1. The regimes (REGIMES)
%     'rules'  Markov-switching policy rules, as in Davig and Leeper (2006, 2011): a rule for the
%              federal funds rate (active when it responds strongly to inflation) and a rule for
%              the federal surplus (passive when it rises with debt). The monetary-led mix is
%              active monetary with passive fiscal policy; the fiscal-led mix is passive monetary
%              with active fiscal policy. See sl_policy_regimes.m.
%     'dates'  two periods: before and since REGIME_START.
%  2. The VAR by regime (METHOD = 'var')
%     The VAR is estimated once per regime on the whole sample, each quarter weighted by the
%     probability of the regime, with a floor of FLOOR so that the estimates of a short regime
%     are shrunk towards those of the whole sample. Prior, lags and identification as in
%     slides_bvar.m; the volatility of the Covid quarters is scaled as in Lenza and Primiceri
%     (2022). Figures show the median, the 68% band and, lighter, the 90% band in each regime.
%     METHOD = 'lp', with REGIMES = 'dates' only: local projections on the shocks of the VAR of
%     the whole sample, with a response that differs in the second period (Newey-West standard
%     errors; with NORMALISE the second-period responses are rescaled to the same increase in
%     spending as in the first period).
%
%  The fiscal-led regime is short, so the results are descriptive.
%
%  Output, in Figures/<sample>/ (with settings other than the main ones: regime_dates/ or regime_lp/):
%    regime_probabilities.png   probabilities of the regimes (REGIMES = 'rules')
%    regime_news.png            responses to the news shock in the two regimes
%    regime_surprise.png        responses to the surprise shock
%    regime_news_paper.png, regime_surprise_paper.png
%                               the same for the main variables, one column per regime, in the
%                               style of the figures of the paper (METHOD = 'var')
%  and, printed, the estimated rules, the regime dates and the responses.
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

REGIMES = 'dates';                  % 'dates': before and since REGIME_START (the exercise of the paper). 'rules': regimes from
                                    % Markov-switching policy rules
REGIME_START = [2020 2];            % with REGIMES = 'dates': first quarter of the second period [year quarter]
METHOD = 'var';                     % 'var': the VAR estimated by regime. 'lp': local projections (REGIMES = 'dates' only)
FLOOR = 0.05;                       % with METHOD = 'var': smallest weight of a quarter in the VAR of a regime
HORIZON = 8;                        % with METHOD = 'lp': quarters after the shock
NORMALISE = true;                   % with METHOD = 'lp': second-period responses rescaled to the same increase in spending

sl_set_seed(2028);
if ~any(strcmp(REGIMES, {'rules', 'dates'})), error('slides_regime:regimes', 'REGIMES must be ''rules'' or ''dates'''); end
if ~any(strcmp(METHOD, {'var', 'lp'})), error('slides_regime:method', 'METHOD must be ''var'' or ''lp'''); end
if strcmp(METHOD, 'lp') && ~strcmp(REGIMES, 'dates'), error('slides_regime:method', 'METHOD = ''lp'' needs REGIMES = ''dates'''); end
[d, cfg, extras, lab] = sl_setup(root, o, 0);
if strcmp(REGIMES, 'dates'), cfg.out = fullfile(cfg.out, 'regime_dates'); end
if strcmp(METHOD, 'lp'), cfg.out = fullfile(cfg.out, 'regime_lp'); end
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
out = @(name) fullfile(cfg.out, name);
cols = sl_cols(extras, 'INEQ'); n = numel(cols); p = cfg.p;
y = sl_matrix(d, cols); T = size(y, 1);
shown = find(~strcmp(cols, 'F_cl'));
label = cell(1, n); for j = 1:n, label{j} = sl_label(cols{j}); end
label{1} = lab.spending;
w = sl_covid_w(d, y, cfg);                              % volatility scales of the Covid quarters
if isempty(w), w = ones(T, 1); end

%% 1. The regimes
if strcmp(REGIMES, 'rules')
    [pM, pF, RU] = sl_policy_regimes(root, d);
    NAMES = {'Monetary-led mix', 'Fiscal-led mix'};
    % figure: the probabilities
    tq = d.YEAR + (d.QUARTER - 1) / 4; fig = sl_fig_open(13.8, 4.4, 'regime_probabilities');
    TT = {'Passive monetary policy', 'Active fiscal policy', 'Fiscal-led mix'}; PP = {1 - RU.pAM, 1 - RU.pPF, pF};
    for i = 1:3
        axes('Position', [0.05 + (i - 1) * 0.325, 0.24, 0.27, 0.68]); %#ok<LAXES>
        fill([tq; flipud(tq)], [PP{i}; zeros(T, 1)], [0.82 0.82 0.82], 'EdgeColor', 'none'); hold on;
        plot(tq, PP{i}, 'k-', 'LineWidth', 1.2); hold off;
        axis([tq(1) tq(end) 0 1]); set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'on');
        xlabel(TT{i}, 'FontName', 'Times', 'FontSize', 18);
    end
    sl_fig_save(fig, out('regime_probabilities.png'));
else
    Zd = double(4 * d.YEAR + d.QUARTER >= 4 * REGIME_START(1) + REGIME_START(2));
    if sum(Zd) < 12, error('slides_regime:sample', 'The second period needs at least 12 quarters: extend SAMPLE or move REGIME_START'); end
    pM = 1 - Zd; pF = Zd;
    NAMES = {sprintf('Before %dQ%d', REGIME_START(1), REGIME_START(2)), sprintf('Since %dQ%d', REGIME_START(1), REGIME_START(2))};
    fprintf('first period: %d quarters; second period: %d quarters\n', sum(pM), sum(pF));
end

%% 2. The responses in the two regimes
SHOCK = [find(strcmp(cols, 'F_cl')), 1]; SNAME = {'news', 'surprise'};
if strcmp(METHOD, 'var')
    % the VAR of each regime: quarters weighted by the probability of the regime
    PR = {pM, pF}; IR = cell(1, 2);
    for r = 1:2
        om = FLOOR + (1 - FLOOR) * PR{r};               % weight of each quarter
        opt = cfg; opt.w = w ./ sqrt(om); opt.cal = w == 1; opt.nobs = sum(om(p + 1:end));
        if cfg.optimal, opt.lam = sl_tightness(y, opt); end
        IR{r} = sl_minnesota_irf(y, opt);
        fprintf('%s: effective number of quarters %.0f\n', lower(NAMES{r}), opt.nobs);
    end
    H = min(12, cfg.hor - 1);
    for s = 1:2
        Q = cell(1, 2);
        for r = 1:2
            Q{r} = struct('mid', zeros(H + 1, numel(shown)), 'lo', zeros(H + 1, numel(shown)), 'hi', zeros(H + 1, numel(shown)));
            for i = 1:numel(shown)
                q = sl_pctile(IR{r}(:, 1:H + 1, shown(i), SHOCK(s)), [16 50 84 5 95]);
                Q{r}.lo(:, i) = q(1, :)'; Q{r}.mid(:, i) = q(2, :)'; Q{r}.hi(:, i) = q(3, :)';
                Q{r}.lo90(:, i) = q(4, :)'; Q{r}.hi90(:, i) = q(5, :)';
            end
        end
        fprintf('%s shock: median [68%% band] in the %s | in the %s\n', SNAME{s}, lower(NAMES{1}), lower(NAMES{2}));
        for i = 1:numel(shown)
            fprintf('  %-22s', lower(label{shown(i)}));
            for h = [0 2 4 8], fprintf(' q%d %+.2f [%+.2f,%+.2f] | %+.2f [%+.2f,%+.2f]', h, Q{1}.mid(h + 1, i), Q{1}.lo(h + 1, i), Q{1}.hi(h + 1, i), Q{2}.mid(h + 1, i), Q{2}.lo(h + 1, i), Q{2}.hi(h + 1, i)); end
            fprintf('\n');
        end
        % posterior probability that the response is larger in the first regime (independent draws)
        df = IR{1}(:, :, :, SHOCK(s)) - IR{2}(:, :, :, SHOCK(s)); fprintf('  P(response larger in the %s):', lower(NAMES{1}));
        for i = 1:numel(shown), fprintf(' %s q2 %.2f q4 %.2f;', lower(label{shown(i)}), mean(df(:, 3, shown(i)) > 0), mean(df(:, 5, shown(i)) > 0)); end
        fprintf('\n');
        sl_figure_two(Q{1}, Q{2}, label(shown), NAMES, out(['regime_' SNAME{s} '.png']));
        % the same in the style of the paper: one column per regime, median, 68% and 90% bands
        MAIN = [{'FEDGOV'}, extras(1), {'C_ndsv', 'GDP', 'INEQ'}]; [~, im] = ismember(MAIN, cols);
        A = cell(1, numel(im)); B = A;
        for i = 1:numel(im), A{i} = IR{1}(:, 1:H + 1, im(i), SHOCK(s)); B{i} = IR{2}(:, 1:H + 1, im(i), SHOCK(s)); end
        sl_figure_shocks(A, B, label(im), NAMES, out(['regime_' SNAME{s} '_paper.png']), true, [], sl_shock_colours(SNAME{s}));
    end
else
    % local projections on the shocks of the VAR of the whole sample
    [B, ~, ~, ~, X, Y] = sl_posterior(y, p, cfg.lam, w, cfg.trend, cfg.prior);
    U = Y - X * B;                                      % residuals, divided by the volatility scale
    L = chol(U' * U / size(U, 1), 'lower');
    tt = (p + 1:T)'; wr = w(tt);
    E = (U / L') .* repmat(wr, 1, n);                   % recursive shocks, in the units of normal times
    Z = pF(tt);
    lagsX = zeros(numel(tt), n * p);
    for l = 1:p, lagsX(:, (l - 1) * n + (1:n)) = y(tt - l, :); end
    for s = 1:2
        R = nan(HORIZON + 1, n, 4);                     % response and standard error, first and second period
        for v = shown
            for h = 0:HORIZON
                k = (1:numel(tt) - h)';
                wgt = 1 ./ max(wr(k), wr(k + h));
                [R(h + 1, v, 1), R(h + 1, v, 2), R(h + 1, v, 3), R(h + 1, v, 4)] = ...
                    sl_lp_state(y(tt(k) + h, v), E(k, SHOCK(s)), E(k, SHOCK(3 - s)), Z(k), lagsX(k, :), wgt, h + 1);
            end
        end
        nm2 = NAMES{2};
        if NORMALISE
            if s == 1, ratio = sum(R(:, 1, 1)) / sum(R(:, 1, 3)); how = sprintf('cumulated over %d quarters', HORIZON);
            else, ratio = R(1, 1, 1) / R(1, 1, 3); how = 'on impact';
            end
            fprintf('%s shock: second-period responses multiplied by %.2f, for the same increase in spending %s\n', SNAME{s}, ratio, how);
            R(:, :, 3:4) = R(:, :, 3:4) * abs(ratio); nm2 = [nm2 ', same increase in spending']; %#ok<AGROW>
        end
        fprintf('%s shock: response in the first period | in the second period (standard error)\n', SNAME{s});
        for v = shown
            fprintf('  %-24s', lower(label{v}));
            for h = 0:2:HORIZON, fprintf(' q%d %+.2f | %+.2f (%.2f)', h, R(h + 1, v, 1), R(h + 1, v, 3), R(h + 1, v, 4)); end
            fprintf('\n');
        end
        A1 = struct('mid', R(:, shown, 1), 'lo', R(:, shown, 1) - R(:, shown, 2), 'hi', R(:, shown, 1) + R(:, shown, 2), ...
            'lo90', R(:, shown, 1) - 1.645 * R(:, shown, 2), 'hi90', R(:, shown, 1) + 1.645 * R(:, shown, 2));
        A2 = struct('mid', R(:, shown, 3), 'lo', R(:, shown, 3) - R(:, shown, 4), 'hi', R(:, shown, 3) + R(:, shown, 4), ...
            'lo90', R(:, shown, 3) - 1.645 * R(:, shown, 4), 'hi90', R(:, shown, 3) + 1.645 * R(:, shown, 4));
        sl_figure_two(A1, A2, label(shown), {NAMES{1}, nm2}, out(['regime_' SNAME{s} '.png']));
    end
end
