%% robustness.m  -  The robustness checks of the appendix
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  Each check changes one thing in the model of slides_bvar.m and draws the responses to the
%  news shock (left column) and to the surprise shock (right column), in the style of the
%  main figure of the paper:
%
%    robustness_favar.png     the 1-year rate and the VIX replaced by FRED-QD factors, added one at
%                             a time until the model is informationally sufficient (slides_favar.m)
%    robustness_prior.png     flat prior instead of the Minnesota prior
%    robustness_inequality.png  inequality measured by the 90-10 difference, by its two parts (the
%                             90-50 and the 50-10 difference) and by the Gini: response of
%                             inequality in each of the four models
%    robustness_cleaning_previous.png, robustness_cleaning_greenbook.png
%                             the news variable cleaned in two other ways
%    robustness_cleaning_var.png   F(1,4) not cleaned, GDP growth forecast ordered before it in the VAR
%    robustness_cleaning.png, robustness_cleaning_surprise.png
%                             the news and the surprise shock in these three cases, side by side (the
%                             figures of the paper)
%
%    robustness_durables.png  consumption inequality measured on consumption that includes small durables
%    robustness_sample_2008.png, robustness_sample_long.png
%                             the sample ends in 2008Q4, before the financial crisis and the zero
%                             lower bound; the longest sample (to 2025Q2), with the volatility of
%                             the Covid quarters scaled as in Lenza and Primiceri (2022)
%    robustness_revision.png  the news variable is the revision of the forecasts, n, of Forni and
%                             Gambetti (2016), instead of the cleaned sum of the forecasts; three
%                             further checks on why it differs are printed (no figure)
%    robustness_revision_var.png   the forecast revision, GDP growth forecast ordered before it in the VAR
%    robustness_inflation.png PCE inflation added to the model
%    robustness_greenbook_news.png  news variable built from the Greenbook (Fed staff) forecasts
%  It also prints the informational sufficiency test without the VIX.
%
%  Output in Figures/. The main numbers of each check are printed.
%  Twenty-nine models are estimated: allow some minutes (set the environment variable SLIDES_DRAWS to
%  a smaller number of draws for a quick run).
%
%  Run from the repository root:  >> robustness
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
%  The baseline: keep these equal to the settings of slides_bvar.m
o.SAMPLE = [1981 4; 2019 4];
o.MEASURE = 'sd';
o.SMALL_DURABLES = false;
o.PREVIOUS_QUARTER = true;
o.TRIMMING = 'pooled';
o.SPENDING = 'total';
o.NEWS = 'federal';
o.NEWS_MEASURE = 'cleaned';
o.EXTRAS = {'GS1', 'VIX'};
o.PRIOR = 'minnesota';
o.TIGHTNESS = 0.5;
o.LAGS = 4;
o.TREND = false;
SAME_SCALE = true;              % true: the two panels of a row have the same vertical axis
LAST_QUARTER = [2025 2];        % the end of the longest sample (the inequality series end in 2025Q2)
%% ---------------------------------------------------------------------------

SEED = 2029;                    % every model starts from the same seed, so that its results do not depend on
                                %   the models estimated before it
sl_set_seed(SEED);
cfg = sl_config(root, o.SAMPLE);
out = @(name) fullfile(cfg.out, name);
SHOCKS = {'News shock', 'Surprise shock'};
pick = @(R, names) cellfun(@(n) find(strcmp(R.cols, n)), names);     % positions of the variables shown

%% 1. Factor-augmented VAR
fprintf('\n1. FAVAR\n');
v = o; v.EXTRAS = {};
sl_set_seed(SEED); R = sl_run_var(root, v, true);
k = pick(R, {'FEDGOV', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_favar.png'), SAME_SCALE);

%% 2. Flat prior
fprintf('\n2. Flat prior\n');
v = o; v.PRIOR = 'flat';
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_prior.png'), SAME_SCALE);

%% 3-4. Other measures of inequality, and the two halves of the distribution
M = {'9010', '90-10 Difference'; '9050', '90-50 Difference'; '5010', '50-10 Difference'; 'gini_log', 'Gini Coefficient'};
N = cell(1, 4); S = cell(1, 4);
for i = 1:4
    fprintf('\n3-4. Inequality measured by: %s\n', lower(M{i, 2}));
    v = o; v.MEASURE = M{i, 1};
    sl_set_seed(SEED); R = sl_run_var(root, v);
    N{i} = R.news{pick(R, {'INEQ'})}; S{i} = R.sur{pick(R, {'INEQ'})};
end
sl_figure_shocks(N, S, M(:, 2)', SHOCKS, out('robustness_inequality.png'), SAME_SCALE);

%% 5. Other ways of cleaning the news variable: one figure for each, and (after 5b) one figure with
%%    the responses to the news shock in the three cases side by side
C = {'previous', 'previous survey'; 'greenbook', 'Greenbook'};
CLEAN = cell(1, 3); CLEANS = cell(1, 3);   % responses to the news and to the surprise shock, for the figures with the three cases
for i = 1:size(C, 1)
    fprintf('\n5. News variable cleaned with: %s\n', C{i, 2});
    v = o; v.NEWS_MEASURE = C{i, 1};
    sl_set_seed(SEED); R = sl_run_var(root, v);
    k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
    sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out(['robustness_cleaning_' C{i, 1} '.png']), SAME_SCALE);
    CLEAN{i} = R.news(k); CLEANS{i} = R.sur(k);
end

%% 5b. The outlook for economic activity controlled for within the VAR, in place of the cleaning regression
%  The news variable is F(1,4) as it is, and the SPF forecast of GDP growth is ordered before it: the
%  news shock is then orthogonal, by construction, to the innovation in the outlook.
fprintf('\n5b. F(1,4) not cleaned, with the GDP growth forecast ordered before it in the VAR\n');
v = o; v.NEWS_MEASURE = 'raw'; v.BEFORE = {'FY'};
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_cleaning_var.png'), SAME_SCALE);
CLEAN{3} = R.news(k); CLEANS{3} = R.sur(k);
CNAMES = {'Previous survey', 'Greenbook', 'GDP forecast in the VAR'};
sl_figure_columns(CLEAN, R.label(k), CNAMES, out('robustness_cleaning.png'), SAME_SCALE);
red = sl_shock_colours('surprise');
sl_figure_columns(CLEANS, R.label(k), CNAMES, out('robustness_cleaning_surprise.png'), SAME_SCALE, red(1, :));
zc = R.news{k(3)}(:, 5); qc = sl_pctile(zc, [16 50 84]);
fprintf('  news: consumption after four quarters %+.2f [%+.2f, %+.2f], P(lower) %.2f;  1-year rate after two quarters %+.2f;  spending after two years %+.2f\n', ...
    qc(2), qc(1), qc(3), mean(zc < 0), median(R.news{k(2)}(:, 3)), median(R.news{k(1)}(:, 9)));

%% 6. Consumption with small durables
fprintf('\n6. Inequality of consumption including small durables\n');
v = o; v.SMALL_DURABLES = true;
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_durables.png'), SAME_SCALE);

%% 7. Other samples: before the financial crisis, and the longest one
%  When the sample includes 2020, the volatility of the Covid quarters is scaled as in Lenza and
%  Primiceri (2022) (sl_covid_scale.m).
SAMPLES = {[o.SAMPLE(1, :); 2008 4], 'robustness_sample_2008.png'; [o.SAMPLE(1, :); LAST_QUARTER], 'robustness_sample_long.png'};
for i = 1:size(SAMPLES, 1)
    fprintf('\n7. Sample %dQ%d to %dQ%d\n', SAMPLES{i, 1}');
    v = o; v.SAMPLE = SAMPLES{i, 1};
    sl_set_seed(SEED); R = sl_run_var(root, v);
    k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
    sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out(SAMPLES{i, 2}), SAME_SCALE);
end

%% 8. The forecast revision of Forni and Gambetti (2016) as the news variable
%  n is the change, between two consecutive surveys, in the sum of the forecasts for the same
%  three quarters. It is not cleaned: the forecast of GDP growth and its revision explain none of it.
fprintf('\n8. News variable: the forecast revision n\n');
MAINV = {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'};
v = o; v.NEWS_MEASURE = 'revision';
sl_set_seed(SEED); Rn = sl_run_var(root, v);
k = pick(Rn, MAINV);
sl_figure_shocks(Rn.news(k), Rn.sur(k), Rn.label(k), SHOCKS, out('robustness_revision.png'), SAME_SCALE);
report = @(R) fprintf('  news: P(inequality rises on impact) %.2f;  consumption after four quarters %+.2f, P(lower) %.2f;  spending after two years %+.2f\n', ...
    mean(R.news{strcmp(R.cols, 'INEQ')}(:, 1) > 0), median(R.news{strcmp(R.cols, 'C_ndsv')}(:, 5)), mean(R.news{strcmp(R.cols, 'C_ndsv')}(:, 5) < 0), median(R.news{strcmp(R.cols, 'FEDGOV')}(:, 9)));
report(Rn);

%  Why the revision differs from the baseline (numbers only, no figure)
%  (a) the horizon: the forecasts for the same three quarters, in levels and cleaned as in the baseline
fprintf('\n8a. News variable: F(1,3), cleaned\n');
v = o; v.NEWS_MEASURE = 'three_quarters';
sl_set_seed(SEED); report(sl_run_var(root, v));
%  (b) the response of three forward-looking variables, added to the model one at a time
fprintf('\n8b. Response to the news shock of a variable added to the model: median [68%% band], P(positive)\n');
ADDED = {'FY', 'GDP growth forecast, impact', 1; 'CONF', 'consumer confidence, one quarter', 2; 'SP500', 'real stock prices, impact', 1};
KIND = {'cleaned', 'baseline'; 'raw', 'F not cleaned'; 'revision', 'revision n'};
for a = 1:size(ADDED, 1)
    for i = 1:size(KIND, 1)
        v = o; v.NEWS_MEASURE = KIND{i, 1}; v.EXTRAS = [o.EXTRAS, ADDED(a, 1)];
        sl_set_seed(SEED); R = sl_run_var(root, v);
        z = R.news{strcmp(R.cols, ADDED{a, 1})}(:, ADDED{a, 3}); q = sl_pctile(z, [16 50 84]);
        fprintf('  >> %-34s %-14s %+.2f [%+.2f, %+.2f]  P %.2f\n', ADDED{a, 2}, KIND{i, 2}, q(2), q(1), q(3), mean(z > 0));
    end
end
%  (c) the shock from n regressed on the shocks from the two parts of F(1,4): the part that the
%      cleaning keeps (the baseline news variable) and the part that it removes
fprintf('\n8c. The news shock regressed on the shocks from the kept and the removed part of F(1,4)\n');
sl_set_seed(SEED); v = o; Rk = sl_run_var(root, v);
sl_set_seed(SEED); v = o; v.NEWS_MEASURE = 'removed'; Rr = sl_run_var(root, v);
sl_set_seed(SEED); v = o; v.NEWS_MEASURE = 'raw'; Rw = sl_run_var(root, v);
DEP = {'F not cleaned', Rw.shock; 'revision n', Rn.shock};
for i = 1:2
    Xr = [ones(numel(Rk.shock), 1), Rk.shock, Rr.shock]; b = Xr \ DEP{i, 2}; res = DEP{i, 2} - Xr * b;
    se = sqrt(diag(inv(Xr' * Xr)) * (res' * res) / (numel(res) - 3));
    fprintf('  >> shock from %-14s = %.2f (t %.1f) x kept + %.2f (t %.1f) x removed;  R2 %.2f;  correlation with the baseline shock %.2f\n', ...
        DEP{i, 1}, b(2), b(2) / se(2), b(3), b(3) / se(3), 1 - var(res) / var(DEP{i, 2}), corr(DEP{i, 2}, Rk.shock));
end

%  (d) the outlook controlled for within the VAR: the GDP growth forecast ordered before n, as in 5b
fprintf('\n8d. Forecast revision n, with the GDP growth forecast ordered before it in the VAR\n');
v = o; v.NEWS_MEASURE = 'revision'; v.BEFORE = {'FY'};
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, MAINV);
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_revision_var.png'), SAME_SCALE);
zc = R.news{strcmp(R.cols, 'C_ndsv')}(:, 5); qc = sl_pctile(zc, [16 50 84]); zi = R.news{strcmp(R.cols, 'INEQ')}(:, 1); qi = sl_pctile(zi, [16 50 84]);
fprintf('  news: inequality on impact %+.2f [%+.2f, %+.2f];  consumption after four quarters %+.2f [%+.2f, %+.2f], P(lower) %.2f;  1-year rate after two quarters %+.2f;  spending after two years %+.2f\n', ...
    qi(2), qi(1), qi(3), qc(2), qc(1), qc(3), mean(zc < 0), median(R.news{strcmp(R.cols, 'GS1')}(:, 3)), median(R.news{strcmp(R.cols, 'FEDGOV')}(:, 9)));
zc = Rn.news{strcmp(Rn.cols, 'C_ndsv')}(:, 5); qc = sl_pctile(zc, [16 50 84]);
fprintf('  for comparison, n as in 8: consumption after four quarters %+.2f [%+.2f, %+.2f];  baseline: consumption %+.2f, spending after two years %+.2f\n', ...
    qc(2), qc(1), qc(3), median(Rk.news{strcmp(Rk.cols, 'C_ndsv')}(:, 5)), median(Rk.news{strcmp(Rk.cols, 'FEDGOV')}(:, 9)));

%% 9. Inflation added to the model
fprintf('\n9. Model with PCE inflation\n');
v = o; v.EXTRAS = [o.EXTRAS, {'INFL'}];
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'INFL', 'C_ndsv', 'GDP', 'INEQ'});
lab9 = R.label(k); lab9{3} = 'Inflation';
sl_figure_shocks(R.news(k), R.sur(k), lab9, SHOCKS, out('robustness_inflation.png'), SAME_SCALE);
report(R);
zp = R.news{k(3)}; zq = R.sur{k(3)}; qp = sl_pctile(zp, [16 50 84]); qq = sl_pctile(zq, [16 50 84]);
fprintf('  inflation after news:     impact %+.2f [%+.2f, %+.2f], P(falls) %.2f;  two quarters %+.2f [%+.2f, %+.2f];  two years %+.2f [%+.2f, %+.2f]\n', ...
    qp(2, 1), qp(1, 1), qp(3, 1), mean(zp(:, 1) < 0), qp(2, 3), qp(1, 3), qp(3, 3), qp(2, 9), qp(1, 9), qp(3, 9));
fprintf('  inflation after surprise: impact %+.2f [%+.2f, %+.2f];  two years %+.2f [%+.2f, %+.2f]\n', qq(2, 1), qq(1, 1), qq(3, 1), qq(2, 9), qq(1, 9), qq(3, 9));

%% 10. News variable built from the forecasts of the Federal Reserve staff (Greenbook)
%  The same object as the main news variable, from a different set of forecasters: the Greenbook
%  forecast of federal spending growth over the next four quarters, cleaned of the Greenbook
%  forecast of GDP growth and its revision. The Greenbook used for a quarter is the latest one
%  before SPF forecasters answer (sl_greenbook_gdp.m).
fprintf('\n10. News variable: Greenbook forecasts of federal spending\n');
v = o; v.NEWS_MEASURE = 'greenbook_spending';
sl_set_seed(SEED); R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_greenbook_news.png'), SAME_SCALE);
report(R);
zi = R.news{k(5)}; zc = R.news{k(3)}; zr = R.news{k(2)}; q = sl_pctile(zi(:, 1), [5 16 50 84 95]);
fprintf('  inequality on impact %+.2f, 68%% [%+.2f, %+.2f], 90%% [%+.2f, %+.2f];  after one quarter %+.2f;  1-year rate after two quarters %+.2f\n', ...
    q(3), q(2), q(4), q(1), q(5), median(zi(:, 2)), median(zr(:, 3)));

%% 11. Informational sufficiency without the VIX (no figure)
%  The test of the appendix (sl_sufficiency.m) for the baseline and for the VAR without the VIX.
fprintf('\n11. Informational sufficiency test, with and without the VIX: number of the 28 tests with a p-value below 0.10 and 0.05\n');
SUFF = {o.EXTRAS, 'baseline'; o.EXTRAS(~strcmp(o.EXTRAS, 'VIX')), 'without the VIX'};
for i = 1:size(SUFF, 1)
    v = o; v.EXTRAS = SUFF{i, 1};
    [ds, cs, es] = sl_setup(root, v, 7);
    t = sl_sufficiency(ds, sl_cols(es, 'INEQ', 'F_cl', {}, 0), 'F_cl', ds.FACTORS, 0, cs.p);
    fprintf('  %-16s news: %d and %d, all factors jointly %.2f %.2f %.2f %.2f;  surprise: %d and %d, jointly %.2f %.2f %.2f %.2f\n', SUFF{i, 2}, ...
        sum(t.news(:) < 0.10), sum(t.news(:) < 0.05), t.news_joint, sum(t.surprise(:) < 0.10), sum(t.surprise(:) < 0.05), t.surprise_joint);
end
