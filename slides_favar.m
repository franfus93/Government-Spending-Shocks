%% slides_favar.m  -  FAVAR: responses to the news shock and to the surprise shock
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Model, in this order: government spending, fiscal news, real GDP, consumption (nondurables
%  and services), consumption inequality, and principal components of FRED-QD (the factors).
%  Unlike slides_bvar.m there is no other variable (EXTRAS is empty): the factors take their place.
%  With NF = 'auto' the factors are added one at a time, starting from none, until the model is
%  informationally sufficient: neither the surprise shock nor the news shock is predicted, at the
%  level SUFF_LEVEL, by 1 to 4 lags of any of the factors not in the model (Forni and Gambetti,
%  2014). The search stops at NF_MAX factors. NF can also be set to a number.
%  Fiscal news: F(1,4), the SPF mean forecast of federal spending growth over the next four
%  quarters, cleaned of the SPF mean forecast of GDP growth over the same quarters and of its
%  revision since the previous survey (OLS residual; coefficients printed when the script runs).
%  Recursive identification: surprise = innovation to government spending, ordered first;
%  news = innovation to cleaned F(1,4), ordered second.
%  Bayesian VAR, 4 lags, Minnesota prior with dummy observations (overall tightness 0.5), 5,000
%  posterior draws. Figures show the median, the 68% band and, lighter, the 90% band.
%  Consumption inequality is built by cex_inequality.m from the Consumer Expenditure Survey, as in
%  Coibion et al. (2017) with services counted once and the survey-redesign quarters interpolated.
%  The main measure is the standard deviation of log consumption of nondurables and services.
%
%  Output, in Figures/ (settings other than the main ones go to a subfolder named after them):
%    favar_news.png       responses to the news shock (factors not shown)
%    favar_surprise.png   responses to the surprise shock
%  and, printed, the main numbers and the informational sufficiency tests.
%
%  Run from the repository root:  >> slides_favar
%  Needs no toolbox. Also runs in GNU Octave. Data: Data/dataset.csv (build_dataset.m).

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
o.SAMPLE = [1981 4; 2019 4];        % first and last quarter [year quarter]
                                    %   [1981 4; 2019 4]  the main sample
                                    %   [1981 4; 2023 1]  stops before the 2023 and 2024 changes in the expenditure survey
                                    %   [1981 4; 2025 2]  the longest sample available (the Covid quarters are then
                                    %                     down-weighted as in Lenza and Primiceri, 2022)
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
o.EXTRAS = {};                      % variables between consumption and inequality (none: the factors take their place).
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
NF = 'auto';                        % number of FRED-QD factors: a number (0 to 6), or 'auto' to add factors one at a
                                    % time until the model is informationally sufficient
NF_MAX = 6;                         % with NF = 'auto': the largest number of factors tried
SUFF_LEVEL = 0.10;                  % with NF = 'auto': the model is sufficient when no test rejects at this level

sl_set_seed(2027);
AUTO = ischar(NF);
if AUTO
    if ~strcmp(NF, 'auto'), error('slides_favar:nf', 'NF must be a number or ''auto'''); end
    if NF_MAX < 0 || NF_MAX > 6, error('slides_favar:nf', 'NF_MAX must be between 0 and 6'); end
    nload = NF_MAX;
else
    if NF < 0 || NF > 6 || NF ~= round(NF), error('slides_favar:nf', 'NF must be a whole number between 0 and 6'); end
    nload = NF;
end
[d, cfg, extras, lab] = sl_setup(root, o, nload);
if ~(AUTO && NF_MAX == 6 && SUFF_LEVEL == 0.10), cfg.out = fullfile(cfg.out, sprintf('factors_%s', num2str(NF))); if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end, end
out = @(name) fullfile(cfg.out, name);

%% 0. The number of factors: added one at a time until the model is informationally sufficient
if AUTO
    fprintf('number of factors: rejections at %g%% of the informational sufficiency test (factors not in the model, 1 to 4 lags)\n', 100 * SUFF_LEVEL);
    NF = NF_MAX; found = false;
    for nf = 0:NF_MAX
        cn = sl_cols(extras, 'INEQ', 'F_cl', {}, nf);
        t = sl_sufficiency(d, cn, 'F_cl', d.FACTORS, nf, cfg.p, sl_covid_w(d, sl_matrix(d, cn), cfg), cfg.trend);
        rs = sum(t.surprise < SUFF_LEVEL); rn = sum(t.news < SUFF_LEVEL);
        fprintf('  %d factors: surprise %d, news %d out of %d   (smallest p-value %.3f)\n', nf, rs, rn, 4 * (7 - nf), min([t.surprise, t.news]));
        if rs + rn == 0, NF = nf; found = true; break; end
    end
    if found, fprintf('  informationally sufficient with %d factors\n', NF);
    else, fprintf('  not informationally sufficient with up to %d factors: %d factors used\n', NF_MAX, NF);
    end
end
cols = sl_cols(extras, 'INEQ', 'F_cl', {}, NF);
if isempty(extras), ex = ''; else, ex = [strjoin(extras, ', ') ', ']; end
fprintf('model: %s, news, GDP, consumption, %sinequality, %d factors\n', lower(lab.spending), ex, NF);
fprintf('estimation: prior %s, %d lags\n', o.PRIOR, o.LAGS);

%% 1. The model: responses to the two shocks
if cfg.optimal                                          % tightness chosen by the marginal likelihood of this model
    yy = sl_matrix(d, cols); cfg.w = sl_covid_w(d, yy, cfg);
    cfg.lam = sl_tightness(yy, cfg); cfg = rmfield(cfg, 'w');
end
[news, sur] = sl_irfs(d, cols, 'F_cl', cfg);
name = cell(1, numel(cols));
for j = 1:numel(cols), name{j} = lower(sl_label(cols{j})); end
name{1} = lower(lab.spending);
shown = find(~strncmp(cols, 'PC', 2) & ~strcmp(cols, 'F_cl'));
fprintf('news shock\n');
for j = shown, sl_report(name{j}, news(:, :, j)); end
fprintf('surprise shock\n');
for j = shown, sl_report(name{j}, sur(:, :, j)); end
zs = sl_get(sur, cols, 'INEQ');
fprintf('  P(inequality falls after a surprise shock, cumulated over two years) %.2f\n', mean(sum(zs(:, 1:9), 2) < 0));

%% 2. The two figures (factors not shown)
nshow = numel(cols) - NF;
pn = cell(1, nshow); ps = pn; lb = pn;
for j = 1:nshow
    pn{j} = news(:, :, j); ps{j} = sur(:, :, j); lb{j} = sl_label(cols{j});
    if j == 1, lb{j} = lab.spending; end
    if j == 2, lb{j} = lab.news; end
end
sl_figure(pn, lb, out('favar_news.png'), 3);
sl_figure(ps, lb, out('favar_surprise.png'), 3);

%% 3. Informational sufficiency of the model: the shocks on lags of the factors not in it
fprintf('informational sufficiency of the model: rejections at 10%% out of %d (factors %d to 7, 1 to 4 lags)\n', 4 * (7 - NF), NF + 1);
t = sl_sufficiency(d, cols, 'F_cl', d.FACTORS, NF, cfg.p, sl_covid_w(d, sl_matrix(d, cols), cfg), cfg.trend);
fprintf('  surprise %d, news %d   (smallest p-value %.3f)\n', sum(t.surprise < 0.10), sum(t.news < 0.10), min([t.surprise, t.news]));
