%% spending_components.m  -  Which part of government spending drives the surprise result?
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  The baseline model (slides_bvar.m) uses total government spending: federal, state and local.
%  This script asks where the fall in inequality after a surprise shock comes from.
%
%  1. One component at a time. The model of slides_bvar.m is estimated five times, with a
%     different measure of government spending ordered first each time: total (the baseline),
%     federal, federal defence, federal non-defence, state and local. The news variable and
%     everything else are unchanged. For each model the script prints the responses of
%     inequality and of the main variables to the surprise shock and to the news shock.
%
%  2. Two components together. Federal spending and state and local spending enter the same
%     VAR, ordered first and second, followed by the news variable and by the other variables
%     of the baseline. The model has three shocks: a surprise in federal spending, a surprise
%     in state and local spending (which does not move federal spending within the quarter)
%     and the news shock (which moves neither within the quarter).
%
%  Output in Figures/:
%    components_inequality.png  model 1: the response of inequality to the news shock (left)
%                               and to the surprise shock (right), one row per measure of spending
%    components_surprise.png    the surprise shock to total spending of the baseline (left) and, from
%                               model 2, the federal surprise (centre) and the state-and-local surprise (right)
%    components_news.png        the news shock in the baseline (left) and in model 2 (right)
%
%  Run from the repository root:  >> spending_components
%  Needs no toolbox. Also runs in GNU Octave. Six models are estimated: allow a few minutes
%  (set the environment variable SLIDES_DRAWS to a smaller number of draws for a quick run).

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

sl_set_seed(2031);
[d, cfg, extras] = sl_setup(root, o, 0);
out = @(name) fullfile(cfg.out, name);
cols = sl_cols(extras, 'INEQ');
med = @(z, h) sl_pctile(z(:, h + 1), [16 50 84]);       % median and 68% band at horizon h
fall = @(z) mean(sum(z(:, 1:9), 2) < 0);                % P(the response cumulated over two years is negative)

%% 1. One component at a time
COMP = {'GOV_TOTAL', 'Total'; 'GOV_FEDERAL', 'Federal'; 'GOV_DEFENCE', 'Federal, Defence'; ...
        'GOV_NONDEFENCE', 'Federal, Non-Defence'; 'GOV_SL', 'State and Local'};
nc = size(COMP, 1); IS = cell(1, nc); IN = cell(1, nc);
fprintf('\n1. One measure of government spending at a time, ordered first\n');
for i = 1:nc
    dd = d; dd.FEDGOV = d.(COMP{i, 1});                  % the code calls the spending variable FEDGOV
    [news, sur] = sl_irfs(dd, cols, 'F_cl', cfg);
    IS{i} = sl_get(sur, cols, 'INEQ'); IN{i} = sl_get(news, cols, 'INEQ');
    a = med(IS{i}, 0); b = med(IS{i}, 1); c = med(IS{i}, 8); e = med(IN{i}, 0);
    fprintf('\n  %s spending\n', lower(COMP{i, 2}));
    fprintf('    surprise: inequality on impact %+.2f [%+.2f, %+.2f], next quarter %+.2f [%+.2f, %+.2f], quarter 8 %+.2f [%+.2f, %+.2f]; P(falls over two years) %.2f\n', ...
        a(2), a(1), a(3), b(2), b(1), b(3), c(2), c(1), c(3), fall(IS{i}));
    g = sl_get(sur, cols, 'GDP'); c4 = sl_get(sur, cols, 'C_ndsv');
    fprintf('              GDP on impact %+.2f, quarter 4 %+.2f, quarter 8 %+.2f; consumption quarter 4 %+.2f, quarter 8 %+.2f\n', ...
        median(g(:, 1)), median(g(:, 5)), median(g(:, 9)), median(c4(:, 5)), median(c4(:, 9)));
    c4 = sl_get(news, cols, 'C_ndsv'); r4 = sl_get(news, cols, 'GS1');
    fprintf('    news:     inequality on impact %+.2f [%+.2f, %+.2f]; consumption quarter 4 %+.2f; 1-year rate quarter 4 %+.2f\n', ...
        e(2), e(1), e(3), median(c4(:, 5)), median(r4(:, 5)));
    if i == 1, BASE = news; BASES = sur; end              % the two shocks of the baseline, for the last figures
end
% news on the left and surprise on the right, as in the other figures; the same vertical axis in
% every panel, so that the rows can be compared
lo = 0; hi = 0;
for i = 1:nc
    qa = sl_pctile(IN{i}, [5 95]); qb = sl_pctile(IS{i}, [5 95]);
    lo = min([lo, min(qa(1, :)), min(qb(1, :))]); hi = max([hi, max(qa(2, :)), max(qb(2, :))]);
end
pad = 0.06 * (hi - lo);
sl_figure_shocks(IN, IS, COMP(:, 2)', {'News shock', 'Surprise shock'}, out('components_inequality.png'), SAME_SCALE, [], [], [lo - pad, hi + pad]);

%% 2. Federal and state-and-local spending in the same model
fprintf('\n2. Federal and state-and-local spending in the same model\n');
d2 = d; d2.FEDGOV = d.GOV_FEDERAL;
cols2 = sl_cols(extras, 'INEQ', 'F_cl', {'GOV_SL'});     % federal, state and local, news, GDP, ...
y = sl_matrix(d2, cols2); opt = cfg; opt.w = sl_covid_w(d2, y, cfg);
irf = sl_minnesota_irf(y, opt);                          % draws x horizons x variables x shocks
SHOCK = {'federal surprise', 'state-and-local surprise', 'news'};
SHOW = {'FEDGOV', 'Federal Spending'; 'GOV_SL', 'State and Local Spending'; 'GDP', 'Real GDP'; ...
        'C_ndsv', 'Consumption'; 'INEQ', 'Consumption Inequality'};
% Total spending is not in this model. Its response is the one implied by those of its two components,
% with the weights of a regression of its growth rate on theirs (the shares of the components in the total).
dT = diff(d.GOV_TOTAL); Xw = [diff(d.GOV_FEDERAL), diff(d.GOV_SL)]; wT = Xw \ dT;
fprintf('  total spending from its components: weights %.2f (federal) and %.2f (state and local), R2 %.3f\n', wT(1), wT(2), 1 - sum((dT - Xw * wT) .^ 2) / sum((dT - mean(dT)) .^ 2));
SHOW = [{'TOTAL', 'Total Spending'}; SHOW];
P = cell(3, size(SHOW, 1));
for s = 1:3
    fprintf('\n  %s\n', SHOCK{s});
    for j = 1:size(SHOW, 1)
        if j == 1
            P{s, j} = wT(1) * irf(:, :, strcmp(cols2, 'FEDGOV'), s) + wT(2) * irf(:, :, strcmp(cols2, 'GOV_SL'), s);
        else
            P{s, j} = irf(:, :, strcmp(cols2, SHOW{j, 1}), s);
        end
        a = med(P{s, j}, 0); b = med(P{s, j}, 4); c = med(P{s, j}, 8);
        fprintf('    %-26s impact %+.2f [%+.2f, %+.2f]   quarter 4 %+.2f [%+.2f, %+.2f]   quarter 8 %+.2f [%+.2f, %+.2f]\n', ...
            lower(SHOW{j, 2}), a(2), a(1), a(3), b(2), b(1), b(3), c(2), c(1), c(3));
    end
    fprintf('    P(inequality falls over two years) %.2f\n', fall(P{s, end}));
end
% Figure: the surprise shock to total spending of the baseline, and the two surprise shocks of this model,
% side by side. Rows as in the main figure; total spending in this model is the implied response.
W = {'FEDGOV', 'Government Spending'; 'GS1', '1-Year Treasury Rate'; 'C_ndsv', 'Consumption'; 'GDP', 'Real GDP'; 'INEQ', 'Consumption Inequality'};
T3 = cell(1, 3); for s = 1:3, T3{s} = cell(1, size(W, 1)); end
for j = 1:size(W, 1)
    T3{1}{j} = sl_get(BASES, cols, W{j, 1});
    for s = 1:2
        if j == 1, T3{s + 1}{j} = P{s, 1}; else, T3{s + 1}{j} = irf(:, :, strcmp(cols2, W{j, 1}), s); end
    end
end
red = sl_shock_colours('surprise');
sl_figure_columns(T3, W(:, 2)', {'Total spending', 'Federal spending', 'State and local spending'}, ...
    out('components_surprise.png'), SAME_SCALE, red(1, :));

%% the news shock: baseline against the model with the two components
V = {'GS1', '1-Year Treasury Rate'; 'C_ndsv', 'Consumption'; 'GDP', 'Real GDP'; 'INEQ', 'Consumption Inequality'};
A = cell(1, size(V, 1)); B = A;
for j = 1:size(V, 1)
    A{j} = sl_get(BASE, cols, V{j, 1}); B{j} = irf(:, :, strcmp(cols2, V{j, 1}), 3);
end
sl_figure_shocks(A, B, V(:, 2)', {'News shock, baseline', 'News shock, two components'}, ...
    out('components_news.png'), SAME_SCALE, [], sl_shock_colours('news'));
