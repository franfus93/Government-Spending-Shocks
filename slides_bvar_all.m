%% slides_bvar_all.m  -  Bayesian VAR: all figures and robustness checks of the slides
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Model
%    Order: government spending, cleaned F(1,4), real GDP, consumption (nondurables + services),
%    federal surplus, 10-year bond yield, fed funds rate, consumer confidence, consumption inequality.
%    Fiscal news: F(1,4), the SPF mean forecast of federal spending growth over the next four
%    quarters, cleaned of the SPF mean forecast of GDP growth over the same quarters and of its
%    revision since the previous survey (OLS residual; coefficients printed when the script runs).
%    Recursive identification: surprise = innovation to government spending;
%    news = innovation to cleaned F(1,4).
%    Bayesian VAR, 4 lags, Minnesota prior (overall tightness 0.2) with dummy observations,
%    5,000 posterior draws, 1981Q4-2019Q4. Figures show the median and the 68% band.
%
%  Figures written to "Slides/Figures Slides/"
%    bvar_surprise_inequality.png        spending and inequality, surprise shock
%    bvar_news_inequality.png            the same two panels, news shock
%    bvar_news_inequality_measures.png   inequality after news: standard deviation, 90-10 gap, Gini
%    bvar_news_full.png, bvar_surprise_full.png   all variables
%    bvar_news_realrate.png              spending, 1-year and 10-year real rates, inequality (from 1982Q1)
%    bvar_shock_surprise.png, bvar_shock_news.png the identified shocks, with the episodes on the slide
%    bvar_n_news_inequality.png          robustness: the forecast revision n(1,4) as the news variable
%    bvar_internal_news.png              robustness: unadjusted F(1,4), GDP growth forecast ordered before it
%    bvar_greenbook_news(_full).png      robustness: F(1,4) cleaned with the Greenbook GDP growth forecast
%    bvar_prevspf_news(_full).png        robustness: F(1,4) cleaned with the previous round's SPF forecast
%
%  Also printed: the informational sufficiency test, and the real rate measured as the fed funds
%  rate less year-on-year PCE inflation.
%
%  Settings at the top of the code: INEQUALITY (which inequality series) and SAMPLE (first and
%  last quarter). With INEQUALITY = 'cex' the data come from Data/dataset.csv (build_dataset.m)
%  and, when the sample includes 2020, the volatility of the Covid quarters is scaled as in
%  Lenza and Primiceri (2022). Results for a sample other than 1981Q4-2019Q4 go to a subfolder
%  named after the sample. With INEQUALITY = 'data' the data set of the slides is used.
%
%  Run from the repository root:  >> slides_bvar_all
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
EXTRAS = {'SUR', 'x10YBOND', 'FED_FUNDS', 'CONF'};
                                  % the variables between consumption and inequality, in this order. Available:
                                  %   SUR federal surplus        x10YBOND 10-year yield     FED_FUNDS fed funds rate
                                  %   TB3MS 3-month bill rate    BAASPREAD Baa spread       INFL PCE inflation
                                  %   T5YFFM 5-year yield minus fed funds rate
                                  %   CONF Michigan sentiment    CCI OECD consumer confidence (ends 2023Q4)
                                  %   UNRATE unemployment rate   HOURS hours worked         RWAGE real compensation
                                  %   INV investment             TAX federal receipts       DEBT federal debt to GDP
                                  %   SP500 real stock prices    OIL real oil price
                                  % With INEQUALITY = 'data' only SUR, x10YBOND, FED_FUNDS and CONF exist, SPENDING
                                  % must be 'total', and CONF is the (mis-dated) confidence series of the slides.
cfg = sl_config(root, SAMPLE);
sl_set_seed(2026);

MEASURES = {'Standard Deviation', 'C_SD_LNCONS_SA'; '90-10 Gap', 'C_9010_LNCONS_SA'; 'Gini', 'GINI'};
SD = 'C_SD_LNCONS_SA';
out = @(name) fullfile(cfg.out, name);

d = sl_load_data(root, 0, SAMPLE, NEWS);
fprintf('sample %dQ%d to %dQ%d, %d quarters\n', d.YEAR(1), d.QUARTER(1), d.YEAR(end), d.QUARTER(end), numel(d.YEAR));
GLAB = 'Government Spending';
if strcmp(SPENDING, 'federal')
    if ~isfield(d, 'GOV_FEDERAL'), error('slides_bvar_all:spending', 'SPENDING = ''federal'' needs INEQUALITY = ''cex'''); end
    d.FEDGOV = d.GOV_FEDERAL; GLAB = 'Federal Spending';        % the code calls the spending variable FEDGOV
elseif ~strcmp(SPENDING, 'total'), error('slides_bvar_all:spending', 'SPENDING must be ''total'' or ''federal''');
end
for j = 1:numel(EXTRAS)
    if ~isfield(d, EXTRAS{j}), error('slides_bvar_all:extras', 'EXTRAS: the variable %s is not in the data set', EXTRAS{j}); end
    if any(isnan(d.(EXTRAS{j}))), error('slides_bvar_all:extras', 'EXTRAS: %s is not available for the whole sample', EXTRAS{j}); end
end
fprintf('model: %s, news, GDP, consumption, %s, inequality\n', lower(GLAB), strjoin(EXTRAS, ', '));

%% 1. Inequality after the two shocks; the three inequality measures after news
res = cell(3, 1); cols = sl_cols(EXTRAS, SD);
for m = 1:3
    cm = sl_cols(EXTRAS, MEASURES{m, 2});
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
    {GLAB, 'Consumption Inequality'}, out('bvar_surprise_inequality.png'));
sl_figure({sl_get(base, cols, 'FEDGOV'), sl_get(base, cols, SD)}, ...
    {GLAB, 'Consumption Inequality'}, out('bvar_news_inequality.png'));
sl_figure(res, MEASURES(:, 1)', out('bvar_news_inequality_measures.png'));

%% 2. All responses, news and surprise shocks
pn = cell(1, numel(cols)); ps = pn; lb = pn;
for j = 1:numel(cols)
    pn{j} = base(:, :, j); ps{j} = base_sur(:, :, j); lb{j} = sl_label(cols{j});
    if j == 1, lb{j} = GLAB; end
end
sl_figure(pn, lb, out('bvar_news_full.png'), 5);
sl_figure(ps, lb, out('bvar_surprise_full.png'), 5);

%% 3. Real rates after a news shock: Cleveland Fed 1-year and 10-year real rates, from 1982Q1.
%     The 10-year real rate replaces the 10-year bond yield; the 1-year rate is added.
keep = ~isnan(d.RR10) & ~isnan(d.RR1);
dr = sl_subset(d, keep);
crr = sl_cols([sl_swap(EXTRAS, 'x10YBOND', 'RR10'), {'RR1'}], SD);
rr = sl_irfs(dr, crr, 'F_cl', cfg);
fprintf('news shock, model with the real rates, sample %dQ%d to %dQ%d\n', dr.YEAR(1), dr.QUARTER(1), dr.YEAR(end), dr.QUARTER(end));
sl_report('government spending', sl_get(rr, crr, 'FEDGOV'));
sl_report('1-year real rate', sl_get(rr, crr, 'RR1'));
sl_report('10-year real rate', sl_get(rr, crr, 'RR10'));
sl_report('inequality (Standard Deviation)', sl_get(rr, crr, SD));
sl_figure({sl_get(rr, crr, 'FEDGOV'), sl_get(rr, crr, 'RR1'), sl_get(rr, crr, 'RR10'), sl_get(rr, crr, SD)}, ...
    {GLAB, '1-Year Real Rate', '10-Year Real Rate', 'Consumption Inequality'}, ...
    out('bvar_news_realrate.png'), 4);

%% 4. The identified shock series
[tq, sur, news] = sl_shock_series(d, cols, cfg);
SUR_EVENTS  = {'1', 1983, 4; '2', 1994, 3; '2', 1999, 4};
NEWS_EVENTS = {'1', 1986, 1; '2', 1989, 4; '3', 2001, 4; '4', 2009, 1};
fprintf('shock values at the marked episodes (standard deviations)\n');
fprintf('  surprise:'); for i = 1:size(SUR_EVENTS, 1), fprintf(' %dQ%d %+.2f', SUR_EVENTS{i, 2}, SUR_EVENTS{i, 3}, sl_at(tq, sur, SUR_EVENTS{i, 2}, SUR_EVENTS{i, 3})); end; fprintf('\n');
fprintf('  news:    '); for i = 1:size(NEWS_EVENTS, 1), fprintf(' %dQ%d %+.2f', NEWS_EVENTS{i, 2}, NEWS_EVENTS{i, 3}, sl_at(tq, news, NEWS_EVENTS{i, 2}, NEWS_EVENTS{i, 3})); end; fprintf('\n');
sl_shock_figure(tq, sur, SUR_EVENTS, out('bvar_shock_surprise.png'));
sl_shock_figure(tq, news, NEWS_EVENTS, out('bvar_shock_news.png'));

%% 5. Robustness: the forecast revision n(1,4) as the news variable
cn = sl_cols(EXTRAS, SD, 'N');
nn = sl_irfs(d, cn, 'N', cfg);
fprintf('news shock, revision n(1,4) as the news variable\n');
sl_report('government spending', sl_get(nn, cn, 'FEDGOV'));
sl_report('inequality (Standard Deviation)', sl_get(nn, cn, SD));
sl_figure({sl_get(nn, cn, 'FEDGOV'), sl_get(nn, cn, SD)}, {GLAB, 'Consumption Inequality'}, ...
    out('bvar_n_news_inequality.png'));

%% 6. Robustness: internal correction (unadjusted F(1,4), GDP growth forecast ordered before it)
ci = sl_cols(EXTRAS, SD, 'F', {'FY'});
ic = sl_irfs(d, ci, 'F', cfg);
fprintf('news shock, internal correction\n');
sl_report('government spending', sl_get(ic, ci, 'FEDGOV'));
sl_report('consumption (ND + S)', sl_get(ic, ci, 'C_ndsv'));
sl_report('inequality (Standard Deviation)', sl_get(ic, ci, SD));
sl_figure({sl_get(ic, ci, 'FEDGOV'), sl_get(ic, ci, 'C_ndsv'), sl_get(ic, ci, SD)}, ...
    {GLAB, 'Consumption', 'Consumption Inequality'}, out('bvar_internal_news.png'));

%% 7. Robustness: cleaning with GDP growth forecasts made before the survey round
PRE = {'F_gb', 'greenbook', 'Greenbook GDP growth forecast'; 'F_prev', 'prevspf', 'previous-round SPF GDP growth forecast'};
for j = 1:size(PRE, 1)
    if any(isnan(d.(PRE{j, 1})))
        fprintf('skipped: F(1,4) cleaned of the %s (not available for the whole sample)\n', PRE{j, 3}); continue;
    end
    cp = sl_cols(EXTRAS, SD, PRE{j, 1});
    [rb, rbs] = sl_irfs(d, cp, PRE{j, 1}, cfg);
    fprintf('news shock, F(1,4) cleaned of the %s\n', PRE{j, 3});
    sl_report('government spending', sl_get(rb, cp, 'FEDGOV'));
    sl_report('consumption (ND + S)', sl_get(rb, cp, 'C_ndsv'));
    sl_report_var('fed funds rate', rb, cp, 'FED_FUNDS');
    sl_report('inequality (Standard Deviation)', sl_get(rb, cp, SD));
    sl_report('surprise: inequality', sl_get(rbs, cp, SD));
    sl_figure({sl_get(rb, cp, 'FEDGOV'), sl_get(rb, cp, 'C_ndsv'), sl_get(rb, cp, SD)}, ...
        {GLAB, 'Consumption', 'Consumption Inequality'}, out(sprintf('bvar_%s_news.png', PRE{j, 2})));
    pf = cell(1, numel(cp)); lf = pf;
    for v = 1:numel(cp), pf{v} = rb(:, :, v); lf{v} = sl_label(cp{v}); end
    lf{1} = GLAB;
    sl_figure(pf, lf, out(sprintf('bvar_%s_news_full.png', PRE{j, 2})), 5);
end

%% 8. Informational sufficiency (Forni and Gambetti, 2014): the shocks on lags of FRED-QD factors
if isfield(d, 'GOV_FEDERAL')                           % Data/dataset.csv: factors from the current FRED-QD, on the sample
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'), 9, cfg.sample);
else                                                   % the data set of the slides
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD.csv'), 9);
end
fprintf('informational sufficiency: rejections at 10%% out of 28 (7 factors, 1 to 4 lags)\n');
for m = 1:3
    cm = sl_cols(EXTRAS, MEASURES{m, 2});
    t = sl_sufficiency(d, cm, 'F_cl', fac, 0, cfg.p, sl_covid_w(d, sl_matrix(d, cm), cfg));
    fprintf('  %-20s surprise %d, news %d   (smallest p-value %.3f)\n', MEASURES{m, 1}, ...
        sum(t.surprise < 0.10), sum(t.news < 0.10), min([t.surprise, t.news]));
end

%% 9. Real rate as the fed funds rate less year-on-year PCE inflation (in place of the bond yield)
d.RR_yoy = d.FED_FUNDS - d.YOY_PCE;
dy = sl_subset(d, ~isnan(d.RR_yoy));
cy = sl_cols(sl_swap(EXTRAS, 'x10YBOND', 'RR_yoy'), SD);
ry = sl_irfs(dy, cy, 'F_cl', cfg);
fprintf('news shock, fed funds rate less year-on-year PCE inflation, sample %dQ%d to %dQ%d\n', dy.YEAR(1), dy.QUARTER(1), dy.YEAR(end), dy.QUARTER(end));
sl_report('real rate (fed funds - inflation)', sl_get(ry, cy, 'RR_yoy'));
