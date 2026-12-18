function [d, cfg, extras, lab] = sl_setup(root, o, nfactors)
% SL_SETUP  Data and settings of slides_bvar.m and slides_favar.m, from the settings at the top
%   of the script.
%   o         struct of the settings: SAMPLE, MEASURE, SMALL_DURABLES, PREVIOUS_QUARTER, TRIMMING,
%             SPENDING, NEWS, NEWS_MEASURE, EXTRAS, PRIOR, TIGHTNESS, LAGS, TREND
%   nfactors  number of FRED-QD factors to load as PC1, PC2, ... (the first nine are always in
%             d.FACTORS, for the informational sufficiency test)
%   d       the data (sl_load_data.m). d.FEDGOV is the spending variable, d.F_cl the news
%           variable and d.INEQ the inequality measure chosen.
%   cfg     estimation settings and the output folder (sl_config.m). Results for settings other
%           than the main ones go to subfolders named after them.
%   extras  o.EXTRAS, with the names under which the variables are in d
%   lab     labels of the spending and of the news variable
cfg = sl_config(root, o.SAMPLE);
cfg.p = o.LAGS; cfg.prior = o.PRIOR; cfg.trend = o.TREND;
if ischar(o.TIGHTNESS)
    if ~strcmp(o.TIGHTNESS, 'optimal'), error('sl_setup:tightness', 'TIGHTNESS must be a number or ''optimal'''); end
    cfg.optimal = true;                                % chosen later, by the marginal likelihood of the model
else, cfg.lam = o.TIGHTNESS; cfg.optimal = false;
end
MEAS = {'sd', 'SD'; '9010', 'P9010'; '9050', 'P9050'; '5010', 'P5010'; 'gini', 'GINI'; 'gini_log', 'GINILN'};
km = find(strcmp(MEAS(:, 1), o.MEASURE));
if isempty(km), error('sl_setup:measure', 'MEASURE must be ''sd'', ''9010'', ''9050'', ''5010'', ''gini'' or ''gini_log'''); end
if ~any(strcmp(o.TRIMMING, {'pooled', 'quarter'})), error('sl_setup:trimming', 'TRIMMING must be ''pooled'' or ''quarter'''); end

% ---- output folder: settings other than the main ones are kept apart
if ~(strcmp(o.PRIOR, 'minnesota') && isequal(o.TIGHTNESS, 0.5) && o.LAGS == 4)
    if ischar(o.TIGHTNESS), tt = 'optimal'; else, tt = strrep(sprintf('%g', o.TIGHTNESS), '.', 'p'); end
    cfg.out = fullfile(cfg.out, sprintf('%s_tight%s_lags%d', o.PRIOR, tt, o.LAGS));
end
if o.TREND, cfg.out = fullfile(cfg.out, 'trend'); end
if o.SMALL_DURABLES, cfg.out = fullfile(cfg.out, 'with_durables'); end
if ~o.PREVIOUS_QUARTER, cfg.out = fullfile(cfg.out, 'all_households'); end
if strcmp(o.TRIMMING, 'quarter'), cfg.out = fullfile(cfg.out, 'trim_by_quarter'); end
if strcmp(o.SPENDING, 'federal'), cfg.out = fullfile(cfg.out, 'federal_spending'); end
if strcmp(o.NEWS, 'total'), cfg.out = fullfile(cfg.out, 'total_news'); end
if ~strcmp(o.NEWS_MEASURE, 'cleaned'), cfg.out = fullfile(cfg.out, ['news_' o.NEWS_MEASURE]); end
if ~strcmp(o.MEASURE, 'sd'), cfg.out = fullfile(cfg.out, ['measure_' o.MEASURE]); end
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end

% ---- data
d = sl_load_data(root, max(nfactors, 1), o.SAMPLE, o.NEWS);
[d, lab.news] = sl_news_measure(d, o.NEWS_MEASURE);          % the chosen news variable, under the name F_cl
fprintf('sample %dQ%d to %dQ%d, %d quarters\n', d.YEAR(1), d.QUARTER(1), d.YEAR(end), d.QUARTER(end), numel(d.YEAR));

% ---- inequality: services counted once, redesign quarters interpolated (cex_inequality.m)
name = MEAS{km, 2};
if ~o.SMALL_DURABLES, name = [name '_nodur']; end
if ~o.PREVIOUS_QUARTER, name = [name '_np']; end
if strcmp(o.TRIMMING, 'quarter'), name = [name '_tq']; end
d.INEQ = d.(name);
if any(isnan(d.INEQ)), error('sl_setup:inequality', 'The inequality series is not available for the whole sample (it ends in 2025Q2)'); end
fprintf('inequality: %s of Data/dataset.csv', name);
if ~o.SMALL_DURABLES, fprintf(', consumption without small durables'); end
if ~o.PREVIOUS_QUARTER, fprintf(', all households'); end
if strcmp(o.TRIMMING, 'quarter'), fprintf(', trimmed within each quarter'); end
fprintf('\n');

% ---- government spending
lab.spending = 'Government Spending';
if strcmp(o.SPENDING, 'federal'), d.FEDGOV = d.GOV_FEDERAL; lab.spending = 'Federal Spending';   % the code calls the spending variable FEDGOV
elseif ~strcmp(o.SPENDING, 'total'), error('sl_setup:spending', 'SPENDING must be ''total'' or ''federal''');
end

% ---- the other variables: from the data set, or from FRED-QD under its own name
extras = o.EXTRAS;
for j = 1:numel(extras)
    if ~isfield(d, extras{j})
        [x, how] = sl_fredqd(root, extras{j}, d);
        if isempty(x), error('sl_setup:extras', 'EXTRAS: the variable %s is neither in the data set nor in FRED-QD', extras{j}); end
        fprintf('%s: taken from FRED-QD (%s)\n', extras{j}, how);
        fn = sl_fieldname(extras{j}); d.(fn) = x; extras{j} = fn;
    end
    if any(isnan(d.(extras{j}))), error('sl_setup:extras', 'EXTRAS: %s is not available for the whole sample', extras{j}); end
end
end
