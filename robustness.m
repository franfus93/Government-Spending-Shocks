%% robustness.m  -  The robustness checks of the appendix
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  Each check changes one thing in the model of slides_bvar.m and draws the responses to the
%  news shock (left column) and to the surprise shock (right column), in the style of the
%  main figure of the paper. One figure per section of the appendix (the last one shows the
%  news shock only, which is the one that the cleaning changes):
%
%    robustness_favar.png     the 1-year rate and the VIX replaced by FRED-QD factors, added one at
%                             a time until the model is informationally sufficient (slides_favar.m)
%    robustness_prior.png     flat prior instead of the Minnesota prior
%    robustness_measures.png  inequality measured by the 90-10 difference and by the Gini:
%                             response of inequality in each of the two models
%    robustness_split.png     the 90-50 and the 50-10 difference: response of inequality
%    robustness_cleaning.png  the news variable cleaned in three other ways: responses of
%                             consumption (left) and of inequality (right) to the news shock
%
%  Output in Figures/. The main numbers of each check are printed.
%  Nine models are estimated: allow some minutes (set the environment variable SLIDES_DRAWS to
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

%% 3. Other measures of inequality, and 4. the two halves of the distribution
M = {'9010', '90-10 Difference'; 'gini', 'Gini Coefficient'; '9050', '90-50 Difference'; '5010', '50-10 Difference'};
N = cell(1, 4); S = cell(1, 4);
for i = 1:4
    fprintf('\n3-4. Inequality measured by: %s\n', lower(M{i, 2}));
    v = o; v.MEASURE = M{i, 1};
    R = sl_run_var(root, v);
    N{i} = R.news{pick(R, {'INEQ'})}; S{i} = R.sur{pick(R, {'INEQ'})};
end
sl_figure_shocks(N(1:2), S(1:2), M(1:2, 2)', SHOCKS, out('robustness_measures.png'), SAME_SCALE);
sl_figure_shocks(N(3:4), S(3:4), M(3:4, 2)', SHOCKS, out('robustness_split.png'), SAME_SCALE);

%% 5. Other ways of cleaning the news variable: responses to the news shock
C = {'previous', 'Previous Survey'; 'greenbook', 'Greenbook'; 'gdp_forecast', 'GDP Forecast Only'};
NC = cell(1, 3); NI = cell(1, 3);
for i = 1:size(C, 1)
    fprintf('\n5. News variable cleaned with: %s\n', lower(C{i, 2}));
    v = o; v.NEWS_MEASURE = C{i, 1};
    R = sl_run_var(root, v);
    NC{i} = R.news{pick(R, {'C_ndsv'})}; NI{i} = R.news{pick(R, {'INEQ'})};
end
sl_figure_shocks(NC, NI, C(:, 2)', {'Consumption', 'Consumption inequality'}, out('robustness_cleaning.png'), false);
