%% sufficiency_search.m  -  An informationally sufficient VAR with federal spending and no confidence measure
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The VAR always contains: real federal spending, the cleaned news variable F(1,4), real GDP,
%  consumption of nondurables and services, and consumption inequality (last). The search adds
%  every subset of 2 to 5 variables from the list CAND below (no consumer confidence measure)
%  between consumption and inequality, and runs the test of Forni and Gambetti (2014) on each:
%  the surprise and the news shock are regressed on 1 to 4 lags of each of the first seven
%  FRED-QD factors (28 regressions per shock), for the three inequality measures. A VAR is
%  informationally sufficient when no factor predicts its shocks.
%
%  Output: Tables/cex/sufficiency_search.csv (all specifications, fewest rejections first) and,
%  for the specifications in CHOSEN, the impulse responses (printed, and figures in Figures/cex/).
%
%  Data: Data/dataset.csv (build_dataset.m) and Data/FRED-QD_2026-11.csv, rebuilt inequality series.
%  Run from the repository root:  >> sufficiency_search
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
sl_inequality_source('cex');
SAMPLE = [1981 4; 2019 4];        % first and last quarter [year quarter]
MAXSIZE = 5;                      % largest number of added variables
% specifications for which the impulse responses are estimated after the search: the baseline
% of the slides with consumer confidence replaced by the Baa spread and hours worked (no
% rejection on any of the three samples tried), and with the Baa spread only
CHOSEN = {{'SUR', 'x10YBOND', 'FED_FUNDS', 'BAASPREAD', 'HOURS'}, {'SUR', 'x10YBOND', 'FED_FUNDS', 'BAASPREAD'}};
cfg = sl_check_config(root);
sl_set_seed(2032);

d = sl_load_data(root, 0, SAMPLE);
key = 4 * d.YEAR + d.QUARTER;
fac = sl_factors(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'), 9, SAMPLE);

% ---- candidates: name, label, source column in FRED-QD ('' = already in the data set), transformation
CAND = {'SUR',       'Federal Surplus',        '',            ''; ...
        'x10YBOND',  'Bond Yield',             '',            ''; ...
        'FED_FUNDS', 'Fed Funds Rate',         '',            ''; ...
        'TB3MS',     '3-Month T-Bill Rate',    'TB3MS',       'level'; ...
        'BAASPREAD', 'Baa Spread',             'BAA10YM',     'level'; ...
        'UNRATE',    'Unemployment Rate',      'UNRATE',      'level'; ...
        'HOURS',     'Hours Worked',           'HOANBS',      'log'; ...
        'INV',       'Investment',             'GPDIC1',      'log'; ...
        'TAX',       'Federal Receipts',       'FGRECPTx',    'log'; ...
        'DEBT',      'Federal Debt to GDP',    'GFDEGDQ188S', 'level'; ...
        'INFL',      'PCE Inflation',          'PCECTPI',     'growth'; ...
        'RWAGE',     'Real Compensation',      'COMPRNFB',    'log'; ...
        'SP500',     'S&P 500 (real)',         'S&P 500',     'reallog'; ...
        'OIL',       'Oil Price (real)',       'OILPRICEx',   'reallog'};
Q = sl_read_csv(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'));
qk = nan(size(Q.num, 1), 1);
for i = 3:size(Q.num, 1)
    f = regexp(Q.text{i, 1}, '/', 'split');
    if numel(f) == 3, qk(i) = 4 * str2double(f{3}) + str2double(f{1}) / 3; end
end
pce = sl_col(Q, 'PCECTPI');
for c = 1:size(CAND, 1)
    if isempty(CAND{c, 3}), continue; end
    x = sl_col(Q, CAND{c, 3});
    switch CAND{c, 4}
        case 'log',     x = 100 * log(x);
        case 'reallog', x = 100 * log(x ./ pce);
        case 'growth',  g = nan(size(x)); g(4:end) = 400 * (log(x(4:end)) - log(x(3:end-1))); x = g;
    end
    d.(CAND{c, 1}) = sl_lookup(key, qk, x);
    if any(isnan(d.(CAND{c, 1}))), error('sufficiency_search:missing', '%s is not available for the whole sample', CAND{c, 1}); end
end
d.FEDGOV = d.GOV_FEDERAL;         % federal spending in place of total government spending

MEAS = {'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'GINI'};
core = @(extras, ineq) [{'FEDGOV', 'F_cl', 'GDP', 'C_ndsv'}, extras, {ineq}];
w = sl_covid_w(d, sl_matrix(d, core({'SUR', 'FED_FUNDS'}, MEAS{1})), cfg);     % Covid scales, if 2020 is in the sample

% ---- the search
names = CAND(:, 1)'; nC = numel(names);
rows = {}; nspec = 0;
for sz = 2:MAXSIZE
    sets = nchoosek(1:nC, sz);
    for s = 1:size(sets, 1)
        extras = names(sets(s, :));
        if all(ismember({'x10YBOND', 'FED_FUNDS', 'TB3MS'}, extras)), continue; end      % three interest rates: skip
        rej = zeros(1, 6); pmin = 1;
        for m = 1:3
            t = sl_sufficiency(d, core(extras, MEAS{m}), 'F_cl', fac, 0, cfg.p, w);
            rej(2 * m - 1) = sum(t.surprise < 0.10); rej(2 * m) = sum(t.news < 0.10);
            pmin = min([pmin, t.surprise, t.news]);
        end
        r = struct('variables', strjoin(extras, ' '), 'added', sz, 'rejections_total', sum(rej), ...
            'sd_surprise', rej(1), 'sd_news', rej(2), 'p9010_surprise', rej(3), 'p9010_news', rej(4), ...
            'gini_surprise', rej(5), 'gini_news', rej(6), 'smallest_pvalue', pmin);
        rows{end+1} = r; nspec = nspec + 1; %#ok<SAGROW>
    end
    fprintf('%d added variables: %d specifications so far\n', sz, nspec);
end
R = [rows{:}];
[~, o] = sortrows([[R.rejections_total]', [R.added]', -[R.smallest_pvalue]']);
R = R(o);
sl_write_csv(fullfile(cfg.tables, 'sufficiency_search.csv'), R);
tot = [R.rejections_total];
fprintf('\n%d specifications; %d with no rejection out of 168 tests; %d with at most 2\n', numel(R), sum(tot == 0), sum(tot <= 2));
fprintf('reference, no added variable beyond surplus, bond yield and fed funds rate: ');
k = find(strcmp({R.variables}, 'SUR x10YBOND FED_FUNDS'), 1); fprintf('%d rejections\n', R(k).rejections_total);
fprintf('\nbest specifications (added variables | rejections | smallest p-value)\n');
for i = 1:min(15, numel(R)), fprintf('  %-48s %3d   %.3f\n', R(i).variables, R(i).rejections_total, R(i).smallest_pvalue); end

% ---- impulse responses for the chosen specifications
for i = 1:numel(CHOSEN)
    extras = CHOSEN{i};
    cols = core(extras, MEAS{1});
    k = find(strcmp({R.variables}, strjoin(names(ismember(names, extras)), ' ')), 1);
    [nw, sr] = sl_irfs(d, cols, 'F_cl', cfg);
    fprintf('\nfederal spending, news, GDP, consumption, %s, inequality   (%d rejections out of 168)\n', strjoin(extras, ', '), R(k).rejections_total);
    fprintf(' news shock\n');
    sl_report('federal spending', sl_get(nw, cols, 'FEDGOV'));
    sl_report('consumption (ND + S)', sl_get(nw, cols, 'C_ndsv'));
    sl_report('fed funds rate', sl_get(nw, cols, 'FED_FUNDS'));
    sl_report('bond yield', sl_get(nw, cols, 'x10YBOND'));
    sl_report('inequality (Standard Deviation)', sl_get(nw, cols, MEAS{1}));
    fprintf(' surprise shock\n');
    sl_report('inequality (Standard Deviation)', sl_get(sr, cols, MEAS{1}));
    pn = cell(1, numel(cols)); ps = pn; lb = pn;
    for j = 1:numel(cols)
        pn{j} = nw(:, :, j); ps{j} = sr(:, :, j); lb{j} = sl_label(cols{j});
        kc = find(strcmp(CAND(:, 1), cols{j}), 1); if ~isempty(kc), lb{j} = CAND{kc, 2}; end
    end
    lb{1} = 'Federal Spending';
    sl_figure(pn, lb, fullfile(cfg.out, sprintf('sufficiency_search_%d_news.png', i)), 5);
    sl_figure(ps, lb, fullfile(cfg.out, sprintf('sufficiency_search_%d_surprise.png', i)), 5);
end
