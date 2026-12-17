%% slides_favar.m  -  FAVAR: responses to the news shock and to the surprise shock
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The VAR of slides_bvar.m augmented with the first NF principal components of FRED-QD, ordered
%  last. Order: government spending, cleaned F(1,4), real GDP, consumption, the variables listed
%  in EXTRAS, consumption inequality, the factors. Same news variable, identification and prior.
%
%  Output: two figures, all variables of the model except the factors
%    favar_news_full.png       responses to the news shock
%    favar_surprise_full.png   responses to the surprise shock
%  and, printed, the main numbers and the informational sufficiency test (factors not in the model).
%  The other figures of the slides are in slides_favar_all.m, which has the same settings.
%
%  Settings at the top of the code: INEQUALITY (which inequality series) and SAMPLE (first and
%  last quarter). With INEQUALITY = 'cex' the data come from Data/dataset.csv (build_dataset.m)
%  and, when the sample includes 2020, the volatility of the Covid quarters is scaled as in
%  Lenza and Primiceri (2022). Results for a sample other than 1981Q4-2019Q4 go to a subfolder
%  named after the sample. With INEQUALITY = 'data' the data set of the slides is used.
%
%  Run from the repository root:  >> slides_favar
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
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
EXTRAS = {'SUR', 'FED_FUNDS', 'CONF'};
                                  % the variables between consumption and inequality, in this order (the factors come
                                  % last). Available: see the list in slides_bvar.m. Any other name is looked up in FRED-QD. With INEQUALITY = 'data' only SUR,
                                  % x10YBOND, FED_FUNDS and CONF exist and SPENDING must be 'total'.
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
cfg = sl_config(root, SAMPLE);
cfg.p = LAGS; cfg.prior = PRIOR;
if ischar(TIGHTNESS)
    if ~strcmp(TIGHTNESS, 'optimal'), error('TIGHTNESS must be a number or ''optimal'''); end
else, cfg.lam = TIGHTNESS;
end
if ~(strcmp(PRIOR, 'minnesota') && isequal(TIGHTNESS, 0.2) && LAGS == 4)      % other estimation settings are kept apart
    if ischar(TIGHTNESS), tt = 'optimal'; else, tt = strrep(sprintf('%g', TIGHTNESS), '.', 'p'); end
    cfg.out = fullfile(cfg.out, sprintf('%s_tight%s_lags%d', PRIOR, tt, LAGS));
end
if ~strcmp(NEWS_MEASURE, 'cleaned'), cfg.out = fullfile(cfg.out, ['news_' NEWS_MEASURE]); end   % other news variables are kept apart
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
sl_set_seed(2027);

NF = 3;
SD = 'C_SD_LNCONS_SA';
out = @(name) fullfile(cfg.out, name);

d = sl_load_data(root, NF, SAMPLE, NEWS);
[d, NLAB] = sl_news_measure(d, NEWS_MEASURE);            % the chosen news variable, under the name F_cl
fprintf('sample %dQ%d to %dQ%d, %d quarters\n', d.YEAR(1), d.QUARTER(1), d.YEAR(end), d.QUARTER(end), numel(d.YEAR));
GLAB = 'Government Spending';
if strcmp(SPENDING, 'federal')
    if ~isfield(d, 'GOV_FEDERAL'), error('slides_favar:spending', 'SPENDING = ''federal'' needs INEQUALITY = ''cex'''); end
    d.FEDGOV = d.GOV_FEDERAL; GLAB = 'Federal Spending';        % the code calls the spending variable FEDGOV
elseif ~strcmp(SPENDING, 'total'), error('slides_favar:spending', 'SPENDING must be ''total'' or ''federal''');
end
for j = 1:numel(EXTRAS)
    if ~isfield(d, EXTRAS{j}) && isfield(d, 'GOV_FEDERAL')          % not in the data set: look for it in FRED-QD
        [x, how] = sl_fredqd(root, EXTRAS{j}, d);
        if ~isempty(x)
            fprintf('%s: taken from FRED-QD (%s)\n', EXTRAS{j}, how);
            fn = sl_fieldname(EXTRAS{j}); d.(fn) = x; EXTRAS{j} = fn;
        end
    end
    if ~isfield(d, EXTRAS{j}), error('slides_favar:extras', 'EXTRAS: the variable %s is neither in the data set nor in FRED-QD', EXTRAS{j}); end
    if any(isnan(d.(EXTRAS{j}))), error('slides_favar:extras', 'EXTRAS: %s is not available for the whole sample', EXTRAS{j}); end
end
fprintf('model: %s, news, GDP, consumption, %s, inequality, %d factors\n', lower(GLAB), strjoin(EXTRAS, ', '), NF);
fprintf('estimation: prior %s, %d lags\n', PRIOR, LAGS);

%% 1. The model: responses to the two shocks
cols = sl_cols(EXTRAS, SD, 'F_cl', {}, NF);
if ischar(TIGHTNESS)                                    % tightness chosen by the marginal likelihood of this model
    yy = sl_matrix(d, cols); cfg.w = sl_covid_w(d, yy, cfg);
    cfg.lam = sl_tightness(yy, cfg); cfg = rmfield(cfg, 'w');
end
[base, base_sur] = sl_irfs(d, cols, 'F_cl', cfg);
shown = find(~strncmp(cols, 'PC', 2) & ~strcmp(cols, 'F_cl'));
fprintf('news shock\n');
lab = cell(1, numel(cols));
for j = 1:numel(cols), lab{j} = lower(sl_label(cols{j})); end
lab{1} = lower(GLAB);
for j = shown, sl_report(lab{j}, base(:, :, j)); end
fprintf('surprise shock\n');
for j = shown, sl_report(lab{j}, base_sur(:, :, j)); end
zs = sl_get(base_sur, cols, SD);
fprintf('  P(inequality falls after a surprise shock, cumulated over two years) %.2f\n', mean(sum(zs(:, 1:9), 2) < 0));

%% 2. The two figures (factors not shown)
nshow = numel(cols) - NF;
pn = cell(1, nshow); ps = pn; lb = pn;
for j = 1:nshow
    pn{j} = base(:, :, j); ps{j} = base_sur(:, :, j); lb{j} = sl_label(cols{j});
    if j == 1, lb{j} = GLAB; end
    if j == 2, lb{j} = NLAB; end
end
sl_figure(pn, lb, out('favar_news_full.png'), 4);
sl_figure(ps, lb, out('favar_surprise_full.png'), 4);

%% 3. Informational sufficiency: the shocks on lags of the factors not in the model
fprintf('informational sufficiency: rejections at 10%% out of %d (factors %d to 7, 1 to 4 lags)\n', 4 * (7 - NF), NF + 1);
t = sl_sufficiency(d, cols, 'F_cl', d.FACTORS, NF, cfg.p, sl_covid_w(d, sl_matrix(d, cols), cfg));
fprintf('  surprise %d, news %d   (smallest p-value %.3f)\n', sum(t.surprise < 0.10), sum(t.news < 0.10), min([t.surprise, t.news]));
