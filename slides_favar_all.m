%% slides_favar_all.m  -  FAVAR: all figures of the slides
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The VAR of slides_bvar.m without the 10-year bond yield, augmented with the first three
%  principal components of FRED-QD. Same news variable, identification, prior and sample.
%  Order: government spending, cleaned F(1,4), real GDP, consumption, federal surplus,
%  fed funds rate, consumer confidence, consumption inequality, three factors.
%
%  Figures written to "Slides/Figures Slides/"
%    favar_surprise_inequality.png, favar_news_inequality.png, favar_news_inequality_measures.png
%    favar_news_full.png, favar_surprise_full.png   (factors not shown)
%    favar_news_realrate.png   spending, 1-year and 10-year real rates, inequality (from 1982Q1)
%
%  Settings at the top of the code: INEQUALITY (which inequality series) and SAMPLE (first and
%  last quarter). With INEQUALITY = 'cex' the data come from Data/dataset.csv (build_dataset.m)
%  and, when the sample includes 2020, the volatility of the Covid quarters is scaled as in
%  Lenza and Primiceri (2022). Results for a sample other than 1981Q4-2019Q4 go to a subfolder
%  named after the sample. With INEQUALITY = 'data' the data set of the slides is used.
%
%  Run from the repository root:  >> slides_favar_all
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
EXTRAS = {'SUR', 'FED_FUNDS', 'CONF'};
                                  % the variables between consumption and inequality, in this order (the factors come
                                  % last). Available: see the list in slides_bvar.m. With INEQUALITY = 'data' only SUR,
                                  % x10YBOND, FED_FUNDS and CONF exist and SPENDING must be 'total'.
cfg = sl_config(root, SAMPLE);
sl_set_seed(2027);

NF = 3;
MEASURES = {'Standard Deviation', 'C_SD_LNCONS_SA'; '90-10 Gap', 'C_9010_LNCONS_SA'; 'Gini', 'GINI'};
SD = 'C_SD_LNCONS_SA';
out = @(name) fullfile(cfg.out, name);

d = sl_load_data(root, NF, SAMPLE, NEWS);
fprintf('sample %dQ%d to %dQ%d, %d quarters\n', d.YEAR(1), d.QUARTER(1), d.YEAR(end), d.QUARTER(end), numel(d.YEAR));
GLAB = 'Government Spending';
if strcmp(SPENDING, 'federal')
    if ~isfield(d, 'GOV_FEDERAL'), error('slides_favar_all:spending', 'SPENDING = ''federal'' needs INEQUALITY = ''cex'''); end
    d.FEDGOV = d.GOV_FEDERAL; GLAB = 'Federal Spending';        % the code calls the spending variable FEDGOV
elseif ~strcmp(SPENDING, 'total'), error('slides_favar_all:spending', 'SPENDING must be ''total'' or ''federal''');
end
for j = 1:numel(EXTRAS)
    if ~isfield(d, EXTRAS{j}), error('slides_favar_all:extras', 'EXTRAS: the variable %s is not in the data set', EXTRAS{j}); end
    if any(isnan(d.(EXTRAS{j}))), error('slides_favar_all:extras', 'EXTRAS: %s is not available for the whole sample', EXTRAS{j}); end
end
fprintf('model: %s, news, GDP, consumption, %s, inequality, %d factors\n', lower(GLAB), strjoin(EXTRAS, ', '), NF);

%% 1. Inequality after the two shocks; the three inequality measures after news
res = cell(3, 1); cols = sl_cols(EXTRAS, SD, 'F_cl', {}, NF);
for m = 1:3
    cm = sl_cols(EXTRAS, MEASURES{m, 2}, 'F_cl', {}, NF);
    [nw, sr] = sl_irfs(d, cm, 'F_cl', cfg);
    res{m} = sl_get(nw, cm, MEASURES{m, 2});
    if m == 1, base = nw; base_sur = sr; end
end
fprintf('news shock, baseline model\n');
sl_report('government spending', sl_get(base, cols, 'FEDGOV'));
sl_report('consumption (ND + S)', sl_get(base, cols, 'C_ndsv'));
sl_report_var('fed funds rate', base, cols, 'FED_FUNDS');
for m = 1:3, sl_report(sprintf('inequality (%s)', MEASURES{m, 1}), res{m}); end
fprintf('surprise shock, baseline model\n');
sl_report('government spending', sl_get(base_sur, cols, 'FEDGOV'));
sl_report('consumption (ND + S)', sl_get(base_sur, cols, 'C_ndsv'));
sl_report('inequality (Standard Deviation)', sl_get(base_sur, cols, SD));
sl_figure({sl_get(base_sur, cols, 'FEDGOV'), sl_get(base_sur, cols, SD)}, ...
    {GLAB, 'Consumption Inequality'}, out('favar_surprise_inequality.png'));
sl_figure({sl_get(base, cols, 'FEDGOV'), sl_get(base, cols, SD)}, ...
    {GLAB, 'Consumption Inequality'}, out('favar_news_inequality.png'));
sl_figure(res, MEASURES(:, 1)', out('favar_news_inequality_measures.png'));

%% 2. All responses, news and surprise shocks (factors not shown)
nshow = numel(cols) - NF;
pn = cell(1, nshow); ps = pn; lb = pn;
for j = 1:nshow
    pn{j} = base(:, :, j); ps{j} = base_sur(:, :, j); lb{j} = sl_label(cols{j});
    if j == 1, lb{j} = GLAB; end
end
sl_figure(pn, lb, out('favar_news_full.png'), 4);
sl_figure(ps, lb, out('favar_surprise_full.png'), 4);

%% 3. Real rates after a news shock: Cleveland Fed 1-year and 10-year real rates added, from 1982Q1
dr = sl_subset(d, ~isnan(d.RR10) & ~isnan(d.RR1));
ex_rr = EXTRAS(~strcmp(EXTRAS, 'x10YBOND'));               % the real rates replace the bond yield, if it is in the list
crr = sl_cols([ex_rr, {'RR10', 'RR1'}], SD, 'F_cl', {}, NF);
rr = sl_irfs(dr, crr, 'F_cl', cfg);
fprintf('news shock, model with the real rates, sample %dQ%d to %dQ%d\n', dr.YEAR(1), dr.QUARTER(1), dr.YEAR(end), dr.QUARTER(end));
sl_report('government spending', sl_get(rr, crr, 'FEDGOV'));
sl_report('1-year real rate', sl_get(rr, crr, 'RR1'));
sl_report('10-year real rate', sl_get(rr, crr, 'RR10'));
sl_report('inequality (Standard Deviation)', sl_get(rr, crr, SD));
sl_figure({sl_get(rr, crr, 'FEDGOV'), sl_get(rr, crr, 'RR1'), sl_get(rr, crr, 'RR10'), sl_get(rr, crr, SD)}, ...
    {GLAB, '1-Year Real Rate', '10-Year Real Rate', 'Consumption Inequality'}, ...
    out('favar_news_realrate.png'), 4);

%% 4. Informational sufficiency: the shocks on lags of the factors not in the model (4 to 7)
fprintf('informational sufficiency: rejections at 10%% out of 16 (factors 4 to 7, 1 to 4 lags)\n');
for m = 1:3
    cm = sl_cols(EXTRAS, MEASURES{m, 2}, 'F_cl', {}, NF);
    t = sl_sufficiency(d, cm, 'F_cl', d.FACTORS, NF, cfg.p, sl_covid_w(d, sl_matrix(d, cm), cfg));
    fprintf('  %-20s surprise %d, news %d   (smallest p-value %.3f)\n', MEASURES{m, 1}, ...
        sum(t.surprise < 0.10), sum(t.news < 0.10), min([t.surprise, t.news]));
end
