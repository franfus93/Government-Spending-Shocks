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
%
%    robustness_durables.png  consumption inequality measured on consumption that includes small durables
%    robustness_sample_2008.png, robustness_sample_long.png
%                             the sample ends in 2008Q4, before the financial crisis and the zero
%                             lower bound; the longest sample (to 2025Q2), with the volatility of
%                             the Covid quarters scaled as in Lenza and Primiceri (2022)
%    robustness_revision.png  the news variable is the revision of the forecasts, n, of Forni and
%                             Gambetti (2016), instead of the cleaned sum of the forecasts
%
%  Output in Figures/. The main numbers of each check are printed.
%  Twelve models are estimated: allow some minutes (set the environment variable SLIDES_DRAWS to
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

sl_set_seed(2029);
cfg = sl_config(root, o.SAMPLE);
out = @(name) fullfile(cfg.out, name);
SHOCKS = {'News shock', 'Surprise shock'};
pick = @(R, names) cellfun(@(n) find(strcmp(R.cols, n)), names);     % positions of the variables shown

%% 1. Factor-augmented VAR
fprintf('\n1. FAVAR\n');
v = o; v.EXTRAS = {};
R = sl_run_var(root, v, true);
k = pick(R, {'FEDGOV', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_favar.png'), SAME_SCALE);

%% 2. Flat prior
fprintf('\n2. Flat prior\n');
v = o; v.PRIOR = 'flat';
R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_prior.png'), SAME_SCALE);

%% 3-4. Other measures of inequality, and the two halves of the distribution
M = {'9010', '90-10 Difference'; '9050', '90-50 Difference'; '5010', '50-10 Difference'; 'gini', 'Gini Coefficient'};
N = cell(1, 4); S = cell(1, 4);
for i = 1:4
    fprintf('\n3-4. Inequality measured by: %s\n', lower(M{i, 2}));
    v = o; v.MEASURE = M{i, 1};
    R = sl_run_var(root, v);
    N{i} = R.news{pick(R, {'INEQ'})}; S{i} = R.sur{pick(R, {'INEQ'})};
end
sl_figure_shocks(N, S, M(:, 2)', SHOCKS, out('robustness_inequality.png'), SAME_SCALE);

%% 5. Other ways of cleaning the news variable: one figure for each
C = {'previous', 'previous survey'; 'greenbook', 'Greenbook'};
for i = 1:size(C, 1)
    fprintf('\n5. News variable cleaned with: %s\n', C{i, 2});
    v = o; v.NEWS_MEASURE = C{i, 1};
    R = sl_run_var(root, v);
    k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
    sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out(['robustness_cleaning_' C{i, 1} '.png']), SAME_SCALE);
end

%% 6. Consumption with small durables
fprintf('\n6. Inequality of consumption including small durables\n');
v = o; v.SMALL_DURABLES = true;
R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_durables.png'), SAME_SCALE);

%% 7. Other samples: before the financial crisis, and the longest one
%  When the sample includes 2020, the volatility of the Covid quarters is scaled as in Lenza and
%  Primiceri (2022) (sl_covid_scale.m).
SAMPLES = {[o.SAMPLE(1, :); 2008 4], 'robustness_sample_2008.png'; [o.SAMPLE(1, :); LAST_QUARTER], 'robustness_sample_long.png'};
for i = 1:size(SAMPLES, 1)
    fprintf('\n7. Sample %dQ%d to %dQ%d\n', SAMPLES{i, 1}');
    v = o; v.SAMPLE = SAMPLES{i, 1};
    R = sl_run_var(root, v);
    k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
    sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out(SAMPLES{i, 2}), SAME_SCALE);
end

%% 8. The forecast revision of Forni and Gambetti (2016) as the news variable
%  n is the change, between two consecutive surveys, in the sum of the forecasts for the same
%  quarters. It is not cleaned: the forecast of GDP growth and its revision explain none of it.
fprintf('\n8. News variable: the forecast revision n\n');
v = o; v.NEWS_MEASURE = 'revision';
R = sl_run_var(root, v);
k = pick(R, {'FEDGOV', 'GS1', 'C_ndsv', 'GDP', 'INEQ'});
sl_figure_shocks(R.news(k), R.sur(k), R.label(k), SHOCKS, out('robustness_revision.png'), SAME_SCALE);
zn = R.news{k(5)}; zc = R.news{k(3)};
fprintf('  news: P(inequality rises on impact) %.2f;  P(consumption lower after four quarters) %.2f\n', mean(zn(:, 1) > 0), mean(zc(:, 5) < 0));
