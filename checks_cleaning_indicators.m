%% checks_cleaning_indicators.m  -  Specification checks: cleaning the news variable with indicators
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The baseline cleans the SPF forecast of federal spending growth, F(1,4), of the SPF GDP growth
%  forecast of the same survey and its revision. The checks below clean it instead with variables
%  that forecasters had seen BEFORE answering the survey (around the middle of the quarter's
%  second month), and rerun the two models of the slides (BVAR and FAVAR) with each.
%
%   1. Groups of monthly indicators from FRED-MD            Tables/fredmd_purge_screen.csv, fredmd_purge.csv
%   2. Monthly FRED-MD factors                              Tables/fredmd_factors_purge.csv
%   3. Selected indicators (BIC, LASSO, slack + inflation)  Tables/fredmd_selected_purge.csv
%   4. Search over all subsets of 1 to 6 indicators         Tables/fredmd_combination_search.csv, fredmd_combination_top.csv
%   5. Sentiment, capacity utilisation, fed funds change    Figures/fredmd_three_*.png
%   6. Real-time slack and household sentiment              Tables/two_indicator_cleaning.csv
%   7. Slack paired with a measure of the expected outlook  Tables/slack_outlook_cleaning.csv
%
%  Figures (all responses to a shock) are written to Figures/ with the names given in each section.
%  FRED-MD is the current vintage (revised data); only the financial series, consumer sentiment and
%  the real-time capacity utilisation series are as forecasters saw them.
%
%  Run from the repository root:  >> checks_cleaning_indicators
%  Needs no toolbox. Also runs in GNU Octave. Sections 3 and 4 search over many regressions and
%  take a few minutes. Set the environment variable SLIDES_DRAWS for a quick run with fewer draws,
%  and CHECKS_OUT_DIR to write tables and figures somewhere else.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
cfg = sl_check_config(root);
sl_set_seed(2028);
tab = @(name) fullfile(cfg.tables, name);
fig = @(name) fullfile(cfg.out, name);

BASE = 'baseline: SPF GDP forecast + revision (same survey)';
STD = {'cons_q0', 'cons_q4', 'cons_q4_lo', 'cons_q4_hi', 'cons_q8', 'P_cons_falls_year1', 'P_cons_falls_2y', 'gdp_q0', ...
       'ineq_q0', 'ineq_q0_lo', 'ineq_q4', 'P_ineq_rises_year1', 'P_ffr_rises_year1', 'surprise_ineq_q4', 'P_surprise_ineq_falls_year1'};
r2py = @(e, y) 1 - mean((e - mean(e)).^2) / var(y);     % share of the variance removed, as reported in the tables
rnd2 = @(x) round(100 * x) / 100;

%% Data: the two models and the predetermined regressors
MODELS = {sl_check_model(root, 'bvar'), sl_check_model(root, 'favar')};
d = MODELS{1}.d; F = d.F; T = numel(F); yr = d.YEAR; qt = d.QUARTER;
md = sl_md_monthly(root);
[IND, CAND, TIMELY] = sl_md_indicators(md, yr, qt);        % the 15 indicators, quarters x 15
ind = @(names) IND(:, cellfun(@(s) find(strcmp(CAND, s)), names));

%% 1. Groups of monthly indicators (FRED-MD)
%  Figures: fredmd_purge_<model>_<set>_news.png
scr = cell(1, 15);
for j = 1:15                                              % one indicator at a time
    [e, b, t] = sl_clean(F, IND(:, j)); cc = corrcoef(IND(:, j), d.FY);
    grp = 'slow'; if TIMELY(j), grp = 'timely'; end
    scr{j} = struct('indicator', ['m_' CAND{j}], 'group', grp, 'coef', b(2), 't', t(2), 'R2', r2py(e, F), ...
                    'corr_with_SPF_GDP_forecast', cc(1, 2));
end
fprintf('one indicator at a time: F(1,4) on a constant and the indicator\n');
sl_write_table(tab('fredmd_purge_screen.csv'), scr);

SETS = {BASE, {}; ...
        'labour market', {'UNRATE', 'dUNRATE', 'PAYEMS_g', 'dCLAIMS'}; ...
        'financial and sentiment', {'SPREAD', 'dFEDFUNDS', 'dGS10', 'CREDIT', 'SENT'}; ...
        'real activity', {'INDPRO_g', 'CUMFNS', 'PCE_g'}; ...
        'changes only (no persistent levels)', {'dUNRATE', 'PAYEMS_g', 'dCLAIMS', 'dFEDFUNDS', 'dGS10', 'dSENT', 'INDPRO_g', 'PCE_g'}; ...
        'all indicators', CAND};
SLUG = {'', 'labour_market', 'financial_and_sentiment', 'real_activity', 'changes_only', 'all_indicators'};
rows = {};
for k = 1:2
    M = MODELS{k}; dd = M.d;
    for j = 1:size(SETS, 1)
        if j == 1, X = [dd.FY, dd.nY]; else, X = ind(SETS{j, 2}); end
        e = sl_clean(F, X); dd.F_cl = e; cc = corrcoef(e, d.F_cl);
        [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
        row = struct('model', M.name, 'cleaning', SETS{j, 1}, 'n_regressors', size(X, 2), 'R2', rnd2(r2py(e, F)), ...
                     'corr_with_baseline', rnd2(cc(1, 2)));
        rows{end+1} = sl_md_pick(row, s, STD); %#ok<SAGROW>
        if j > 1, sl_md_full_figure(nw, cols, fig(sprintf('fredmd_purge_%s_%s_news.png', M.tag, SLUG{j}))); end
    end
end
sl_write_table(tab('fredmd_purge.csv'), rows);

%% 2. Monthly FRED-MD factors dated before the survey
%  Monthly factors: FRED-MD series transformed with the McCracken-Ng codes, outliers removed,
%  principal components with the EM algorithm for missing values, 1978M1-2019M12 (the same
%  routine as the FRED-QD factors of the FAVAR). For SPF quarter t the conditioning set is
%   "last month":        the factors in the last month of quarter t-1;
%   "three months":      the factors in each of the three months of quarter t-1;
%   "first month of t":  the factors in the first month of quarter t (NOT strictly predetermined:
%                        several series for that month are released after the survey deadline).
%  Caveats: revised data; loadings estimated on the full sample.
%  Figures: fredmd_factors_purge_<model>_<set>_news.png
use = md.key >= 12 * 1977 + 11 & md.key <= 12 * 2019 + 12;
[mfac, myt] = sl_md_factors(md.x(use, :), md.tcode, 8);
mkey = md.key(use); mkey = mkey(3:end);
K = size(mfac, 2);
share = zeros(1, K);
for k = 1:K
    r2s = nan(1, size(myt, 2));
    for j = 1:size(myt, 2)
        ok = ~isnan(myt(:, j)); cc = corrcoef(mfac(ok, k), myt(ok, j)); r2s(j) = cc(1, 2)^2;
    end
    share(k) = mean(r2s(~isnan(r2s)));
end
fprintf('monthly factors: %d selected by the information criterion; average R2 on the series: %s\n', K, mat2str(round(share * 1000) / 1000));
m1 = 12 * yr + 3 * (qt - 1) + 1;                          % first month of each quarter
lagfac = @(l, nf) mfac(arrayfun(@(v) find(mkey == v), m1 - l), 1:nf);
FSETS = {BASE, [d.FY, d.nY], ''; ...
         '3 factors, last month of t-1', lagfac(1, 3), '3_factors_last_month_of_t1'; ...
         sprintf('%d factors, last month of t-1', K), lagfac(1, K), sprintf('%d_factors_last_month_of_t1', K); ...
         '3 factors, three months of t-1', [lagfac(1, 3), lagfac(2, 3), lagfac(3, 3)], '3_factors_three_months_of_t1'; ...
         sprintf('%d factors, three months of t-1', K), [lagfac(1, K), lagfac(2, K), lagfac(3, K)], sprintf('%d_factors_three_months_of_t1', K); ...
         '3 factors, first month of t', lagfac(0, 3), ''; ...
         sprintf('%d factors, first month of t', K), lagfac(0, K), ''};
rows = {};
for k = 1:2
    M = MODELS{k}; dd = M.d;
    for j = 1:size(FSETS, 1)
        X = FSETS{j, 2}; nx = size(X, 2);
        e = sl_clean(F, X); dd.F_cl = e; cc = corrcoef(e, d.F_cl); r2 = r2py(e, F);
        [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
        row = struct('model', M.name, 'cleaning', FSETS{j, 1}, 'n_regressors', nx, 'R2', rnd2(r2), ...
                     'adj_R2', rnd2(1 - (1 - r2) * (T - 1) / (T - nx - 1)), 'corr_with_baseline', rnd2(cc(1, 2)));
        rows{end+1} = sl_md_pick(row, s, STD); %#ok<SAGROW>
        if ~isempty(FSETS{j, 3}), sl_md_full_figure(nw, cols, fig(sprintf('fredmd_factors_purge_%s_%s_news.png', M.tag, FSETS{j, 3}))); end
    end
end
sl_write_table(tab('fredmd_factors_purge.csv'), rows);

%% 3. Disciplined versions of the "all indicators" cleaning
%   BIC      the subset of the 15 indicators with the lowest BIC (all 32,768 subsets);
%   LASSO    penalty chosen by 10-fold cross-validation, then OLS on the selected indicators;
%   slack and inflation   unemployment, capacity utilisation, 12-month CPI inflation (chosen a priori);
%   cross-fitted          coefficients estimated leaving out the block of years the observation
%                         belongs to (5 blocks), so no observation is cleaned with coefficients fitted to itself.
%  Figures: fredmd_selected_purge_<model>_<set>_{news,surprise}.png
[e, b, t] = sl_clean(F, IND);
fprintf('all 15 indicators:\n');
for j = 1:15, fprintf('  %-10s coef %+.2f  t %+.2f\n', CAND{j}, b(j + 1), t(j + 1)); end
Z1 = [ones(T, 1), IND]; G = Z1' * Z1; g = Z1' * F; best = Inf; bestS = [];
for k = 0:15                                               % subsets by size, as listed by nchoosek
    if k == 0, C = zeros(1, 0); else, C = nchoosek(1:15, k); end
    for i = 1:size(C, 1)
        S = [1, C(i, :) + 1];
        rss = F' * F - g(S)' * (G(S, S) \ g(S));
        bic = T * log(rss / T) + (k + 1) * log(T);
        if bic < best - 1e-9, best = bic; bestS = C(i, :); end
    end
end
BIC = CAND(bestS);
Zs = (IND - repmat(mean(IND, 1), T, 1)) ./ repmat(std(IND, 1, 1), T, 1);
[bl, alpha] = sl_md_lasso_cv(Zs, F, 10);
LASSO = CAND(abs(bl') > 0);
SLACK = {'UNRATE', 'CUMFNS', 'CPI_12'};
PICK = {'BIC', BIC; 'LASSO', LASSO; 'slack and inflation', SLACK};
for j = 1:3
    [e, b, t] = sl_clean(F, ind(PICK{j, 2})); txt = '';
    for v = 1:numel(PICK{j, 2}), txt = [txt, sprintf('%s %+.2f (t %+.1f), ', PICK{j, 2}{v}, b(v + 1), t(v + 1))]; end %#ok<AGROW>
    fprintf('%s: %s\n', PICK{j, 1}, txt(1:end-2));
end
fprintf('LASSO penalty chosen by cross-validation: %.4f\n', alpha);

SSETS = {BASE, {}, false, ''; ...
         'all 15 indicators', CAND, false, ''; 'all 15 indicators, cross-fitted', CAND, true, ''; ...
         'BIC-selected', BIC, false, 'BIC_selected'; 'BIC-selected, cross-fitted', BIC, true, ''; ...
         'post-LASSO', LASSO, false, 'post_LASSO'; 'post-LASSO, cross-fitted', LASSO, true, ''; ...
         'slack and inflation', SLACK, false, 'slack_and_inflation'; 'slack and inflation, cross-fitted', SLACK, true, ''};
SEL = [{'cons_q0', 'cons_q0_lo', 'cons_q0_hi'}, STD(2:8), {'spending_q8'}, STD(9:end)];
blk = floor(T / 5) * ones(1, 5); blk(1:mod(T, 5)) = blk(1:mod(T, 5)) + 1; stop = cumsum(blk); start = stop - blk + 1;
rows = {};
for k = 1:2
    M = MODELS{k}; dd = M.d;
    for j = 1:size(SSETS, 1)
        if j == 1, X = [dd.FY, dd.nY]; else, X = ind(SSETS{j, 2}); end
        if SSETS{j, 3}                                     % cross-fitted residual
            e = nan(T, 1);
            for b5 = 1:5
                hold_ = start(b5):stop(b5); tr = setdiff(1:T, hold_);
                bb = [ones(numel(tr), 1), X(tr, :)] \ F(tr);
                e(hold_) = F(hold_) - [ones(numel(hold_), 1), X(hold_, :)] * bb;
            end
            e = e - mean(e);
        else
            e = sl_clean(F, X);
        end
        dd.F_cl = e; cc = corrcoef(e, d.F_cl);
        [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
        row = struct('model', M.name, 'cleaning', SSETS{j, 1}, 'n_regressors', size(X, 2), 'share_removed', rnd2(r2py(e, F)), ...
                     'corr_with_baseline', rnd2(cc(1, 2)));
        rows{end+1} = sl_md_pick(row, s, SEL); %#ok<SAGROW>
        if ~isempty(SSETS{j, 4})
            sl_md_full_figure(nw, cols, fig(sprintf('fredmd_selected_purge_%s_%s_news.png', M.tag, SSETS{j, 4})));
            sl_md_full_figure(sr, cols, fig(sprintf('fredmd_selected_purge_%s_%s_surprise.png', M.tag, SSETS{j, 4})));
        end
    end
end
sl_write_table(tab('fredmd_selected_purge.csv'), rows);

%% 4. Search over combinations of the 15 indicators
%  Every subset of 1 to 6 indicators is used to clean F(1,4); for each, responses are computed at
%  the posterior mean of the BVAR and of the FAVAR (no simulation). A subset "passes" if, in BOTH
%  models and cumulated over the first year (quarters 0-4):
%    news: consumption < 0, inequality > 0, fed funds rate > 0;   surprise: inequality < 0.
%  Score = the weakest of the four results relative to the baseline cleaning (1 = as strong as
%  the baseline), taking the weaker of the two models. The best three passing subsets of each
%  size are then estimated with the full posterior.
MAXK = 6; TOP = 3; SD = 'C_SD_LNCONS_SA';
Y = cell(1, 2); J = cell(1, 2); base4 = cell(1, 2);
for k = 1:2
    M = MODELS{k}; cols = sl_cols(M.extras, SD, 'F_cl', {}, M.nf);
    y = zeros(T, numel(cols)); for v = 1:numel(cols), y(:, v) = M.d.(cols{v}); end
    pos = @(nm) find(strcmp(cols, nm));
    Y{k} = y; J{k} = [pos('F_cl'), pos('FEDGOV'), pos('C_ndsv'), pos(SD), pos('FED_FUNDS')];
    z = sl_md_point(y, cfg); jj = J{k};
    base4{k} = [-z(jj(3), jj(1)), z(jj(4), jj(1)), z(jj(5), jj(1)), -z(jj(4), jj(2))];   % all four should be positive
end
nsub = 0; for k = 1:MAXK, nsub = nsub + nchoosek(15, k); end
res = zeros(nsub, 8); names = cell(nsub, 1); subs = cell(nsub, 1); r = 0;
for k = 1:MAXK
    C = nchoosek(1:15, k);
    for i = 1:size(C, 1)
        e = sl_clean(F, IND(:, C(i, :))); rel = Inf(1, 4);
        for m = 1:2
            y = Y{m}; jj = J{m}; y(:, jj(1)) = e; z = sl_md_point(y, cfg);
            rel = min(rel, [-z(jj(3), jj(1)), z(jj(4), jj(1)), z(jj(5), jj(1)), -z(jj(4), jj(2))] ./ base4{m});
        end
        r = r + 1; subs{r} = C(i, :); names{r} = strjoin(CAND(C(i, :)), ' ');
        res(r, :) = [k, 1 - var(e, 1) / var(F, 1), all(rel > 0), min(rel), rel];
    end
end
rows = cell(1, nsub); tf = {'False', 'True'};
for r = 1:nsub
    rows{r} = struct('size', res(r, 1), 'indicators', names{r}, 'R2', res(r, 2), 'passes', tf{res(r, 3) + 1}, 'score', res(r, 4), ...
                     'cons', res(r, 5), 'ineq_news', res(r, 6), 'fed_funds', res(r, 7), 'ineq_surprise', res(r, 8));
end
evalc('sl_write_table(tab(''fredmd_combination_search.csv''), rows)');     % written without printing all rows
pass = res(:, 3) == 1;
fprintf('%d subsets; %d pass all four sign checks in both models (%.1f%%)\n', nsub, sum(pass), 100 * mean(pass));
for k = 1:MAXK
    s = res(:, 1) == k;
    fprintf('  size %d: %5d subsets, %4d passing (share %.3f), best score %.3f\n', k, sum(s), sum(s & pass), mean(pass(s)), max(res(s, 4)));
end
fprintf('share of passing subsets that include each indicator (vs share among all subsets):\n');
for j = 1:15
    has = cellfun(@(c) any(c == j), subs);
    fprintf('  %-10s %.2f  (%.2f)\n', CAND{j}, mean(has(pass)), mean(has));
end
fprintf('how often each result fails: consumption %.2f, inequality after news %.2f, fed funds %.2f, inequality after surprise %.2f\n', mean(res(:, 5:8) <= 0, 1));
top = [];
for k = 1:MAXK
    idx = find(pass & res(:, 1) == k); [~, o] = sort(res(idx, 4), 'descend');
    top = [top; idx(o(1:min(TOP, numel(o))))]; %#ok<AGROW>
end
CT = {'cons_q0', 'cons_q4', 'cons_q4_lo', 'cons_q4_hi', 'P_cons_falls_year1', 'ineq_q0', 'P_ineq_rises_year1', 'P_ffr_rises_year1', 'P_surprise_ineq_falls_year1'};
rows = {};
for i = 1:numel(top)
    r = top(i); e = sl_clean(F, IND(:, subs{r}));
    fprintf('best subsets: size %d, %s, score %.2f\n', res(r, 1), names{r}, res(r, 4));
    for k = 1:2
        M = MODELS{k}; dd = M.d; dd.F_cl = e;
        s = sl_md_row(M, dd, 'F_cl', cfg);
        row = struct('model', M.name, 'size', res(r, 1), 'indicators', names{r}, 'R2', rnd2(res(r, 2)));
        rows{end+1} = sl_md_pick(row, s, CT); %#ok<SAGROW>
    end
end
sl_write_table(tab('fredmd_combination_top.csv'), rows);

%% 5. Three indicators: consumer sentiment, capacity utilisation, change in the fed funds rate
%  Sentiment and the three-month change in the fed funds rate for the first month of the
%  quarter; capacity utilisation for the last month of the previous quarter.
%  Figures: fredmd_three_<model>_{news,surprise}.png
THREE = {'SENT', 'CUMFNS', 'dFEDFUNDS'};
[e, b, t] = sl_clean(F, ind(THREE));
fprintf('first stage: SENT %+.2f (t %+.1f), CUMFNS %+.2f (t %+.1f), dFEDFUNDS %+.2f (t %+.1f), R2 %.2f\n', ...
    b(2), t(2), b(3), t(3), b(4), t(4), 1 - var(e, 1) / var(F, 1));
for k = 1:2
    M = MODELS{k}; dd = M.d; dd.F_cl = e;
    [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
    sl_md_full_figure(nw, cols, fig(sprintf('fredmd_three_%s_news.png', M.tag)));
    sl_md_full_figure(sr, cols, fig(sprintf('fredmd_three_%s_surprise.png', M.tag)));
    fprintf('%s\n', M.tag);
    sl_report('news: consumption', sl_get(nw, cols, 'C_ndsv')); sl_report('news: GDP', sl_get(nw, cols, 'GDP'));
    sl_report('news: inequality', sl_get(nw, cols, SD)); sl_report('news: fed funds', sl_get(nw, cols, 'FED_FUNDS'));
    sl_report('surprise: inequality', sl_get(sr, cols, SD));
end

%% 6. Two real-time indicators: economic slack and household sentiment
%  Capacity utilisation in manufacturing for the last month of the previous quarter, as published
%  at the time (Philadelphia Fed real-time data set, vintage of the quarter's first month), and
%  University of Michigan consumer sentiment for the first month of the quarter (never revised).
%  The last two columns count rejections at 10% in the informational sufficiency test of
%  sl_sufficiency.m, the same test as in the slides (28 regressions for the BVAR; 16 for the
%  FAVAR, whose first three factors are in the model). The earlier version of this table used a
%  quicker test that did not match that implementation, so these two columns differ from it.
%  Figures: two_indicator_<model>_{news,surprise}.png
CU_rt = sl_md_capacity(root, yr, qt);
CU_rev = ind({'CUMFNS'}); SENT = ind({'SENT'});
cc = corrcoef(CU_rt, CU_rev);
fprintf('real-time vs revised capacity utilisation: correlation %.2f\n', cc(1, 2));
facq = sl_factors(fullfile(root, 'Data', 'FRED-QD.csv'), 9);
SPECS = {BASE, [d.FY, d.nY], {'FY', 'nY'}; ...
         'slack + sentiment, real time', [CU_rt, SENT], {'CU_rt', 'SENT'}; ...
         'slack + sentiment, revised capacity utilisation', [CU_rev, SENT], {'CU_revised', 'SENT'}; ...
         'slack only, real time', CU_rt, {'CU_rt'}; 'sentiment only', SENT, {'SENT'}};
TWO = {'cons_q0', 'cons_q4', 'cons_q4_lo', 'cons_q4_hi', 'cons_q8', 'cons_q8_lo', 'cons_q8_hi', 'P_cons_falls_year1', 'P_cons_falls_2y', ...
       'gdp_q4', 'ineq_q0', 'ineq_q0_lo', 'ineq_q0_hi', 'ineq_q4', 'P_ineq_rises_year1', 'P_ffr_rises_year1', 'surprise_ineq_q4', ...
       'P_surprise_ineq_falls_year1'};
rows = {};
for k = 1:2
    M = MODELS{k}; dd = M.d;
    for j = 1:size(SPECS, 1)
        [e, b, t, r2] = sl_clean(F, SPECS{j, 2}); dd.F_cl = e; txt = '';
        for v = 1:numel(SPECS{j, 3}), txt = [txt, sprintf('%s %+.2f (t %+.1f), ', SPECS{j, 3}{v}, b(v + 1), t(v + 1))]; end %#ok<AGROW>
        [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
        su = sl_sufficiency(dd, cols, 'F_cl', facq, M.nf, cfg.p);
        row = sl_md_pick(struct('model', M.name, 'cleaning', SPECS{j, 1}, 'first_stage', txt(1:end-2), 'R2', rnd2(r2)), s, TWO);
        row.sufficiency_rejections_news = sum(su.news < 0.10); row.sufficiency_rejections_surprise = sum(su.surprise < 0.10);
        rows{end+1} = row; %#ok<SAGROW>
        if j == 2
            sl_md_full_figure(nw, cols, fig(sprintf('two_indicator_%s_news.png', M.tag)));
            sl_md_full_figure(sr, cols, fig(sprintf('two_indicator_%s_surprise.png', M.tag)));
        end
    end
end
sl_write_table(tab('two_indicator_cleaning.csv'), rows);

%% 7. Current slack paired with a measure of the expected outlook
%  Slack (state of the economy now):
%   CU   capacity utilisation in manufacturing, last month of quarter t-1, real-time vintage;
%   UN   unemployment rate, first month of quarter t (published on the first Friday of the second month).
%  Outlook (expectations formed before the SPF round):
%   GB   Fed staff (Greenbook) GDP growth forecast for t+1..t+4, latest Greenbook before the survey month;
%   BOS  Business Outlook Survey, expected activity six months ahead, first month of quarter t;
%   SENT Michigan consumer sentiment, first month of quarter t;
%   SPF1 the SPF's own GDP growth forecast from the previous round (quarter t-1), and SPF1rev its revision.
%  Figures: slack_outlook_<set>_<model>_{news,surprise}.png
CU = CU_rt; UN = ind({'UNRATE'}); GB = d.FY_gb; SPF1 = d.FY_prev;
BOS = sl_md_bos(root, 'GAF', yr, qt);
G = sl_read_csv(fullfile(root, 'Data', 'csv', 'spf_mean_rgdp_growth.csv'));
g3 = sl_col(G, 'DRGDP3'); g4 = sl_col(G, 'DRGDP4'); g5 = sl_col(G, 'DRGDP5'); g6 = sl_col(G, 'DRGDP6');
nYall = nan(size(g3)); nYall(2:end) = (g3(2:end) + g4(2:end) + g5(2:end)) - (g4(1:end-1) + g5(1:end-1) + g6(1:end-1));
[~, loc] = ismember(4 * yr + qt - 1, 4 * sl_col(G, 'YEAR') + sl_col(G, 'QUARTER'));
SPF1rev = nYall(loc);                                      % the revision made in the previous round
V = [F, d.FY, CU, UN, GB, BOS, SENT, SPF1]; cm = corrcoef(V); vn = {'F', 'FY', 'CU', 'UN', 'GB', 'BOS', 'SENT', 'SPF1'};
fprintf('correlations:\n%6s', ''); fprintf('%7s', vn{:}); fprintf('\n');
for i = 1:8, fprintf('%-6s', vn{i}); fprintf('%7.2f', cm(i, :)); fprintf('\n'); end
OSPECS = {BASE, [d.FY, d.nY], {'FY', 'nY'}, ''; ...
    'Greenbook GDP (robustness 1)', GB, {'GB'}, ''; ...
    'capacity utilisation + Greenbook GDP', [CU, GB], {'CU', 'GB'}, 'cu_greenbook'; ...
    'unemployment + Greenbook GDP', [UN, GB], {'UN', 'GB'}, ''; ...
    'capacity utilisation + unemployment + Greenbook GDP', [CU, UN, GB], {'CU', 'UN', 'GB'}, ''; ...
    'capacity utilisation + BOS expected activity', [CU, BOS], {'CU', 'BOS'}, ''; ...
    'capacity utilisation + previous-round SPF GDP forecast', [CU, SPF1], {'CU', 'SPF1'}, 'cu_spf_lag'; ...
    'unemployment + previous-round SPF GDP forecast', [UN, SPF1], {'UN', 'SPF1'}, 'un_spf_lag'; ...
    'previous-round SPF GDP forecast only', SPF1, {'SPF1'}, 'spf_lag'; ...
    'previous-round SPF GDP forecast + its revision', [SPF1, SPF1rev], {'SPF1', 'SPF1rev'}, ''; ...
    'capacity utilisation + unemployment + previous-round SPF GDP forecast', [CU, UN, SPF1], {'CU', 'UN', 'SPF1'}, 'cu_un_spf_lag'; ...
    'capacity utilisation + unemployment', [CU, UN], {'CU', 'UN'}, 'cu_un'; ...
    'capacity utilisation + consumer sentiment (earlier result)', [CU, SENT], {'CU', 'SENT'}, ''};
rows = {};
for k = 1:2
    M = MODELS{k}; dd = M.d;
    for j = 1:size(OSPECS, 1)
        [e, b, t, r2] = sl_clean(F, OSPECS{j, 2}); dd.F_cl = e; txt = '';
        for v = 1:numel(OSPECS{j, 3}), txt = [txt, sprintf('%s %+.2f (t %+.1f), ', OSPECS{j, 3}{v}, b(v + 1), t(v + 1))]; end %#ok<AGROW>
        [s, nw, sr, cols] = sl_md_row(M, dd, 'F_cl', cfg);
        rows{end+1} = sl_md_pick(struct('model', M.name, 'cleaning', OSPECS{j, 1}, 'first_stage', txt(1:end-2), 'R2', rnd2(r2)), s, STD); %#ok<SAGROW>
        if ~isempty(OSPECS{j, 4})
            sl_md_full_figure(nw, cols, fig(sprintf('slack_outlook_%s_%s_news.png', OSPECS{j, 4}, M.tag)));
            sl_md_full_figure(sr, cols, fig(sprintf('slack_outlook_%s_%s_surprise.png', OSPECS{j, 4}, M.tag)));
        end
    end
end
sl_write_table(tab('slack_outlook_cleaning.csv'), rows);
