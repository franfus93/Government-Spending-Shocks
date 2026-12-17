%% slides_bvar.m  -  Bayesian VAR: responses to the news shock and to the surprise shock
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Model
%    Order: government spending, cleaned F(1,4), real GDP, consumption (nondurables + services),
%    the variables listed in EXTRAS, consumption inequality (standard deviation of logs).
%    Fiscal news: F(1,4), the SPF mean forecast of spending growth over the next four quarters,
%    cleaned of the SPF mean forecast of GDP growth over the same quarters and of its revision
%    since the previous survey (OLS residual; coefficients printed when the script runs).
%    Recursive identification: surprise = innovation to government spending;
%    news = innovation to cleaned F(1,4).
%    Bayesian VAR, 4 lags, Minnesota prior (overall tightness 0.2) with dummy observations,
%    5,000 posterior draws. Figures show the median and the 68% band. PRIOR, TIGHTNESS and LAGS
%    change these settings; the results then go to a subfolder named after them.
%    SMALL_DURABLES = false uses the inequality of consumption without small durables; the
%    results then go to a subfolder named no_durables.
%    TREND = true adds a linear time trend to every equation (diffuse prior on its coefficient);
%    the results then go to a subfolder named trend.
%
%  Output: two figures, all variables of the model in each
%    bvar_news_full.png       responses to the news shock
%    bvar_surprise_full.png   responses to the surprise shock
%  and, printed, the main numbers and the informational sufficiency test.
%  The robustness checks and the other figures of the slides are in slides_bvar_all.m, which has
%  the same settings.
%
%  Settings at the top of the code: INEQUALITY (which inequality series) and SAMPLE (first and
%  last quarter). With INEQUALITY = 'cex' the data come from Data/dataset.csv (build_dataset.m)
%  and, when the sample includes 2020, the volatility of the Covid quarters is scaled as in
%  Lenza and Primiceri (2022). Results for a sample other than 1981Q4-2019Q4 go to a subfolder
%  named after the sample. With INEQUALITY = 'data' the data set of the slides is used.
%
%  Run from the repository root:  >> slides_bvar
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
MEASURE = 'sd';                   % the inequality measure in the model:
                                  %   'sd'    standard deviation of log consumption (main)
                                  %   '9010'  gap between the 90th and 10th percentiles of log consumption
                                  %   '9050'  gap between the 90th and 50th percentiles (upper half)
                                  %   '5010'  gap between the 50th and 10th percentiles (lower half)
                                  %   'gini'      Gini of consumption. The series of Mangiante and Meichtry have none:
                                  %               with SLIDES_INEQUALITY = true or 'replica' it is that of the reproduction
                                  %   'gini_log'  Gini of LOG consumption: the "Gini" of Mangiante and Meichtry. It moves
                                  %               like 'sd'. Needs INEQUALITY = 'cex'.
                                  % Results for a measure other than 'sd' go to a subfolder named after it.
SAMPLE = [1981 4; 2025 2];        % first and last quarter [year quarter]. Used with INEQUALITY = 'cex' only.
                                  %   [1981 4; 2019 4]  the sample of the slides
                                  %   [1981 4; 2023 1]  stops before the 2023 and 2024 changes in the expenditure survey
                                  %   [1981 4; 2025 2]  the longest sample available
SPENDING = 'total';               % government spending: 'total' (federal, state and local: the slides) or 'federal'
NEWS = 'federal';                 % the SPF forecast behind the news variable: 'federal' spending (the slides) or 'total'
                                  % government spending (federal plus state and local). Used with INEQUALITY = 'cex' only.
NEWS_MEASURE = 'cleaned';         % the news variable:
                                  %   'cleaned'           F(1,4) cleaned of the SPF GDP growth forecast and its revision (main)
                                  %   'raw'               F(1,4) as it is
                                  %   'gdp_forecast'      F(1,4) cleaned of the SPF GDP growth forecast only
                                  %   'previous'          F(1,4) cleaned of the previous round's SPF GDP growth forecast
                                  %   'greenbook'         F(1,4) cleaned of the Greenbook GDP growth forecast (to 2019Q4)
                                  %   'revision'          the forecast revision n as it is
                                  %   'revision_cleaned'  n cleaned of the SPF GDP growth forecast and its revision
                                  % Results for a choice other than 'cleaned' go to a subfolder named after it.
EXTRAS = {'SUR', 'x10YBOND', 'FED_FUNDS', 'CONF'};
                                  % the variables between consumption and inequality, in this order. Available:
                                  %   SUR federal surplus        x10YBOND 10-year yield     FED_FUNDS fed funds rate
                                  %   TB3MS 3-month bill rate    BAASPREAD Baa spread       INFL PCE inflation
                                  %   T5YFFM 5-year yield minus fed funds rate
                                  %   CONF Michigan sentiment    CCI OECD consumer confidence (ends 2023Q4)
                                  %   UNRATE unemployment rate   HOURS hours worked         RWAGE real compensation
                                  %   INV investment             TAX federal receipts       DEBT federal debt to GDP
                                  %   SP500 real stock prices    OIL real oil price
                                  % Any other name is looked up in FRED-QD (Data/FRED-QD_2026-11.csv), for example
                                  % 'AWHMAN' (weekly hours in manufacturing): in logs x 100 where FRED-QD uses logs.
                                  % With INEQUALITY = 'data' only SUR, x10YBOND, FED_FUNDS and CONF exist, SPENDING
                                  % must be 'total', and CONF is the (mis-dated) confidence series of the slides.
PRIOR = 'minnesota';              % the prior on the VAR coefficients:
                                  %   'minnesota'          random walk for persistent series, white noise otherwise (main)
                                  %   'minnesota_soc'      adds the sum-of-coefficients prior (unit roots without drift)
                                  %   'minnesota_soc_dio'  adds also the dummy-initial-observation prior (allows cointegration)
                                  %   'flat'               no prior information: centred on OLS
                                  % (The Covid volatility scales, when the sample includes 2020, are always chosen
                                  % under the Minnesota prior.)
TIGHTNESS = 0.2;                  % overall tightness of the Minnesota prior: smaller is tighter (0.2 is the main value).
                                  %   'optimal' chooses the value with the highest marginal likelihood
LAGS = 4;                         % number of lags
TREND = false;                    % true: add a linear time trend to every equation of the VAR
SERVICES_ONCE = true;             % true: services counted once in consumption. false: the measure of Coibion et al.
                                  % (2017), in which the services items count twice. Needs INEQUALITY = 'cex'.
SMALL_DURABLES = true;            % false: inequality of consumption WITHOUT small durables (furniture and household
                                  % equipment, entertainment equipment, jewellery). Needs INEQUALITY = 'cex'.
REDESIGN_FIX = false;             % true: the inequality series with the survey-redesign quarters 1996Q1 and 2005Q1
                                  % replaced by the mean of their neighbours (as the authors do for 1982Q1 and 1986Q1).
                                  % Needs INEQUALITY = 'cex'.
PREVIOUS_QUARTER = true;          % true: each quarter uses the households also observed in the previous quarter, as
                                  % Coibion et al. do. false: every household with three months in the quarter. The
                                  % breaks in household identifiers then do not matter and REDESIGN_FIX is not used.
TRIMMING = 'pooled';              % how consumption is trimmed at the 1st and 99th percentiles:
                                  %   'pooled'   limits fixed in real terms over the whole sample (Coibion et al.)
                                  %   'quarter'  the percentiles of each quarter
                                  % Both need INEQUALITY = 'cex' and SLIDES_INEQUALITY = false.
SLIDES_INEQUALITY = false;        % the inequality series of the slides (Mangiante and Meichtry) with the corrected data set:
                                  %   true       their series (those of Data/data.xlsx), continued after 2019Q4, where
                                  %              they end, with the reproduction below
                                  %   'replica'  this project's reproduction of their series from the household
                                  %              files, for the whole sample (cex_inequality.m, columns _mm)
                                  %   false      the rebuilt series, chosen with the three settings above
                                  % With true or 'replica', SERVICES_ONCE, SMALL_DURABLES and REDESIGN_FIX are not
                                  % used. Needs INEQUALITY = 'cex'.
cfg = sl_config(root, SAMPLE);
cfg.trend = TREND;
cfg.p = LAGS; cfg.prior = PRIOR;
if ischar(TIGHTNESS)
    if ~strcmp(TIGHTNESS, 'optimal'), error('TIGHTNESS must be a number or ''optimal'''); end
else, cfg.lam = TIGHTNESS;
end
if ~(strcmp(PRIOR, 'minnesota') && isequal(TIGHTNESS, 0.2) && LAGS == 4)      % other estimation settings are kept apart
    if ischar(TIGHTNESS), tt = 'optimal'; else, tt = strrep(sprintf('%g', TIGHTNESS), '.', 'p'); end
    cfg.out = fullfile(cfg.out, sprintf('%s_tight%s_lags%d', PRIOR, tt, LAGS));
end
if TREND, cfg.out = fullfile(cfg.out, 'trend'); end                    % results with a trend are kept apart,
REPLICA = ischar(SLIDES_INEQUALITY);
if REPLICA
    if ~strcmp(SLIDES_INEQUALITY, 'replica'), error('SLIDES_INEQUALITY must be true, false or ''replica'''); end
    SLIDES_INEQUALITY = true;
end
if SLIDES_INEQUALITY && ~REPLICA, cfg.out = fullfile(cfg.out, 'slides_inequality'); end   % the series of the slides are kept apart,
if REPLICA, cfg.out = fullfile(cfg.out, 'slides_inequality_replica'); end                % and so is their reproduction
if ~SLIDES_INEQUALITY && ~SERVICES_ONCE, cfg.out = fullfile(cfg.out, 'services_twice'); end
if ~SLIDES_INEQUALITY && ~SMALL_DURABLES, cfg.out = fullfile(cfg.out, 'no_durables'); end    % and so are those without small durables
if ~SLIDES_INEQUALITY && REDESIGN_FIX && PREVIOUS_QUARTER, cfg.out = fullfile(cfg.out, 'redesign_fix'); end
if ~SLIDES_INEQUALITY && ~PREVIOUS_QUARTER, cfg.out = fullfile(cfg.out, 'all_households'); end
if ~any(strcmp(TRIMMING, {'pooled', 'quarter'})), error('slides_bvar:trimming', 'TRIMMING must be ''pooled'' or ''quarter'''); end
if ~SLIDES_INEQUALITY && strcmp(TRIMMING, 'quarter'), cfg.out = fullfile(cfg.out, 'trim_by_quarter'); end
if ~strcmp(NEWS_MEASURE, 'cleaned'), cfg.out = fullfile(cfg.out, ['news_' NEWS_MEASURE]); end   % and those with another news variable
if ~strcmp(MEASURE, 'sd'), cfg.out = fullfile(cfg.out, ['measure_' MEASURE]); end        % other inequality measures are kept apart
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
sl_set_seed(2026);

MEAS = {'sd', 'C_SD_LNCONS_SA'; '9010', 'C_9010_LNCONS_SA'; '9050', 'C_9050_LNCONS_SA'; '5010', 'C_5010_LNCONS_SA'; 'gini', 'GINI'; 'gini_log', 'GINILN'};
km = find(strcmp(MEAS(:, 1), MEASURE));
if isempty(km), error('slides_bvar:measure', 'MEASURE must be ''sd'', ''9010'', ''9050'', ''5010'', ''gini'' or ''gini_log'''); end
SD = MEAS{km, 2};                                       % the inequality variable of the model (the code calls it SD)
out = @(name) fullfile(cfg.out, name);

d = sl_load_data(root, 0, SAMPLE, NEWS);
[d, NLAB] = sl_news_measure(d, NEWS_MEASURE);            % the chosen news variable, under the name F_cl
fprintf('sample %dQ%d to %dQ%d, %d quarters\n', d.YEAR(1), d.QUARTER(1), d.YEAR(end), d.QUARTER(end), numel(d.YEAR));
if SLIDES_INEQUALITY                                    % the inequality series of the slides, with the corrected data set
    if ~isfield(d, 'SD_MM'), error('slides_bvar:inequality', 'SLIDES_INEQUALITY = true needs INEQUALITY = ''cex'''); end
    tag = '_MM'; if REPLICA, tag = '_REP'; end
    d.C_SD_LNCONS_SA = d.(['SD' tag]); d.C_9010_LNCONS_SA = d.(['P9010' tag]); d.C_9050_LNCONS_SA = d.(['P9050' tag]);
    d.C_5010_LNCONS_SA = 100 * d.(['P5010' tag]);       % their 50-10 gap is in units 100 times smaller
    d.GINILN = d.(['GINILN' tag]);                      % their Gini is the Gini of log consumption
    d.GINI = d.GINI_REP;                                % Gini of consumption: only the reproduction has it
    if strcmp(MEASURE, 'gini') && ~REPLICA, fprintf('note: the series of the slides have no Gini of consumption; that of their reproduction is used\n'); end
    if REPLICA, fprintf('inequality: reproduction of the series of the slides from the household files\n');
    else
        fprintf('inequality: the series of the slides (Data/data.xlsx)');
        if 4 * d.YEAR(end) + d.QUARTER(end) > 4 * 2019 + 4, fprintf(', continued after 2019Q4 with their reproduction'); end
        fprintf('\n');
    end
elseif isfield(d, 'SD_S1')                              % the chosen version of the rebuilt inequality series
    tag = '_S1'; if ~SERVICES_ONCE, tag = '_S2'; end
    if ~SMALL_DURABLES, tag = [tag '_NODUR']; end
    if ~PREVIOUS_QUARTER, tag = [tag '_NP']; elseif REDESIGN_FIX, tag = [tag '_RD']; end
    if strcmp(TRIMMING, 'quarter'), tag = [tag '_TQ']; end
    d.C_SD_LNCONS_SA = d.(['SD' tag]); d.C_9010_LNCONS_SA = d.(['P9010' tag]); d.C_9050_LNCONS_SA = d.(['P9050' tag]);
    d.C_5010_LNCONS_SA = d.(['P5010' tag]); d.GINI = d.(['GINI' tag]); d.GINILN = d.(['GINILN' tag]);
    if ~SERVICES_ONCE, fprintf('inequality: services counted twice (the measure of Coibion et al.)\n'); end
    if ~SMALL_DURABLES, fprintf('inequality: consumption without small durables\n'); end
    if REDESIGN_FIX && PREVIOUS_QUARTER, fprintf('inequality: survey-redesign quarters 1996Q1 and 2005Q1 interpolated\n'); end
    if ~PREVIOUS_QUARTER, fprintf('inequality: all households with three months in the quarter\n'); end
    if strcmp(TRIMMING, 'quarter'), fprintf('inequality: consumption trimmed within each quarter\n'); end
elseif ~SERVICES_ONCE || ~SMALL_DURABLES || REDESIGN_FIX
    fprintf('note: SERVICES_ONCE, SMALL_DURABLES and REDESIGN_FIX only apply with INEQUALITY = ''cex''\n');
end
if ~isfield(d, SD), error('slides_bvar:measure', 'MEASURE = ''%s'' needs INEQUALITY = ''cex''', MEASURE); end
GLAB = 'Government Spending';
if strcmp(SPENDING, 'federal')
    if ~isfield(d, 'GOV_FEDERAL'), error('slides_bvar:spending', 'SPENDING = ''federal'' needs INEQUALITY = ''cex'''); end
    d.FEDGOV = d.GOV_FEDERAL; GLAB = 'Federal Spending';        % the code calls the spending variable FEDGOV
elseif ~strcmp(SPENDING, 'total'), error('slides_bvar:spending', 'SPENDING must be ''total'' or ''federal''');
end
for j = 1:numel(EXTRAS)
    if ~isfield(d, EXTRAS{j}) && isfield(d, 'GOV_FEDERAL')          % not in the data set: look for it in FRED-QD
        [x, how] = sl_fredqd(root, EXTRAS{j}, d);
        if ~isempty(x)
            fprintf('%s: taken from FRED-QD (%s)\n', EXTRAS{j}, how);
            fn = sl_fieldname(EXTRAS{j}); d.(fn) = x; EXTRAS{j} = fn;
        end
    end
    if ~isfield(d, EXTRAS{j}), error('slides_bvar:extras', 'EXTRAS: the variable %s is neither in the data set nor in FRED-QD', EXTRAS{j}); end
    if any(isnan(d.(EXTRAS{j}))), error('slides_bvar:extras', 'EXTRAS: %s is not available for the whole sample', EXTRAS{j}); end
end
fprintf('model: %s, news, GDP, consumption, %s, inequality\n', lower(GLAB), strjoin(EXTRAS, ', '));
if TREND, fprintf('with a linear time trend\n'); end
fprintf('estimation: prior %s, %d lags\n', PRIOR, LAGS);

%% 1. The model: responses to the two shocks
cols = sl_cols(EXTRAS, SD);
if ischar(TIGHTNESS)                                    % tightness chosen by the marginal likelihood of this model
    yy = sl_matrix(d, cols); cfg.w = sl_covid_w(d, yy, cfg);
    cfg.lam = sl_tightness(yy, cfg); cfg = rmfield(cfg, 'w');
end
[base, base_sur] = sl_irfs(d, cols, 'F_cl', cfg);
fprintf('news shock\n');
lab = cell(1, numel(cols));
for j = 1:numel(cols), lab{j} = lower(sl_label(cols{j})); end
lab{1} = lower(GLAB);
for j = find(~strcmp(cols, 'F_cl')), sl_report(lab{j}, base(:, :, j)); end
fprintf('surprise shock\n');
for j = find(~strcmp(cols, 'F_cl')), sl_report(lab{j}, base_sur(:, :, j)); end
zs = sl_get(base_sur, cols, SD);
fprintf('  P(inequality falls after a surprise shock, cumulated over two years) %.2f\n', mean(sum(zs(:, 1:9), 2) < 0));

%% 2. The two figures
pn = cell(1, numel(cols)); ps = pn; lb = pn;
for j = 1:numel(cols)
    pn{j} = base(:, :, j); ps{j} = base_sur(:, :, j); lb{j} = sl_label(cols{j});
    if j == 1, lb{j} = GLAB; end
    if j == 2, lb{j} = NLAB; end
end
sl_figure(pn, lb, out('bvar_news_full.png'), 5);
sl_figure(ps, lb, out('bvar_surprise_full.png'), 5);

%% 3. Informational sufficiency (Forni and Gambetti, 2014): the shocks on lags of FRED-QD factors
if isfield(d, 'GOV_FEDERAL')                           % Data/dataset.csv: factors from the current FRED-QD, on the sample
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'), 9, cfg.sample);
else                                                   % the data set of the slides
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD.csv'), 9);
end
fprintf('informational sufficiency: rejections at 10%% out of 28 (7 factors, 1 to 4 lags)\n');
t = sl_sufficiency(d, cols, 'F_cl', fac, 0, cfg.p, sl_covid_w(d, sl_matrix(d, cols), cfg), cfg.trend);
fprintf('  surprise %d, news %d   (smallest p-value %.3f)\n', sum(t.surprise < 0.10), sum(t.news < 0.10), min([t.surprise, t.news]));
