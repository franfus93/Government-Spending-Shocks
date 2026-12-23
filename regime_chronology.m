%% regime_chronology.m  -  Responses to fiscal shocks by policy regime, with regimes dated from outside the model
%
%  "Good News for Whom? Fiscal Foresight and Consumption Inequality" (Dhamija, Fusari and Tara)
%
%  The model predicts that the effect of fiscal news on consumption inequality depends on the
%  monetary-fiscal policy mix. This script estimates the baseline VAR (slides_bvar.m) separately
%  for two groups of quarters, under two definitions of the group in which monetary policy does
%  not lean against fiscal news:
%
%    'dl'   the quarters that Davig and Leeper (2011, Figure 1) classify as passive monetary and
%           active fiscal policy, 1992Q2-1994Q4 and 2002Q2-2008Q4, plus 2020Q1-2021Q4. Their
%           estimates end in 2008Q4: the dates are read off their figure, to about a quarter.
%    'zlb'  the quarters in which the policy rate was at its lower bound: 2008Q4-2015Q4 and
%           2020Q1-2021Q4.
%
%  In both cases the other group is every other quarter of the sample. The VAR is estimated once
%  per group on the whole sample, each quarter of the group with weight one and each other
%  quarter with weight FLOOR, as in slides_regime.m. Prior, lags and identification as in
%  slides_bvar.m; the volatility of the Covid quarters is scaled as in Lenza and Primiceri (2022).
%
%  Output, for each definition, in Figures/ (sample of the paper) and in Figures/1981Q4-2025Q2/:
%    regime_<definition>_news.png, regime_<definition>_surprise.png
%                    responses in the other quarters (left) and in the group (right): median,
%                    68% band and, lighter, 90% band
%    regime_<definition>_news_samples.png, regime_<definition>_surprise_samples.png, in Figures/
%                    the two samples side by side: the other quarters in colour (median, 68% and
%                    90% bands) and the group in black (median and, dashed, 68% band)
%    regime_<definition>.png, in Figures/ (the figure of the paper for 'zlb')
%                    sample of the paper: the news shock (left) and the surprise shock (right) for
%                    the interest rate, GDP and inequality, the other quarters in colour and the
%                    group in black; last two rows, the differences between the two responses of the
%                    interest rate and of inequality
%  and, printed, the responses and the posterior probability that each is larger in the other
%  quarters than in the group.
%
%  The script runs on the sample of the paper, 1981Q4-2019Q4, where the quarters of 2020-21 drop out
%  of both definitions, and on 1981Q4-2025Q2.
%
%  Run from the repository root:  >> regime_chronology
%  Needs no toolbox. Also runs in GNU Octave. Eight models are estimated: allow several minutes.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
SAMPLES = {[1981 4; 2019 4], [1981 4; 2025 2]};   % the sample of the paper, and the sample that includes 2020-21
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
FLOOR = 0.05;                       % weight of the quarters outside a group in the VAR of that group
SEED = 2028;
% the definitions: name, first and last quarter of each period [year quarter year quarter], title
DEF = {'dl',  [1992 2 1994 4; 2002 2 2008 4; 2020 1 2021 4], 'Fiscally-led quarters'; ...
       'zlb', [2008 4 2015 4; 2020 1 2021 4],                'Policy rate at the lower bound'};
%% ---------------------------------------------------------------------------

KEEP = cell(numel(SAMPLES), size(DEF, 1), 2, 2);          % sample, definition, shock, {other quarters, group}
for sm = 1:numel(SAMPLES)
o.SAMPLE = SAMPLES{sm};
[d, cfg, extras, lab] = sl_setup(root, o, 0);
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
out = @(name) fullfile(cfg.out, name);
cols = sl_cols(extras, 'INEQ'); p = cfg.p;
y = sl_matrix(d, cols); T = size(y, 1);
w = sl_covid_w(d, y, cfg); if isempty(w), w = ones(T, 1); end
key = 4 * d.YEAR + d.QUARTER;
MAIN = [{'FEDGOV'}, extras(1), {'C_ndsv', 'GDP', 'INEQ'}]; [~, im] = ismember(MAIN, cols);
label = cell(1, numel(im)); for i = 1:numel(im), label{i} = sl_label(MAIN{i}); end
label{1} = lab.spending;
SHOCK = [find(strcmp(cols, 'F_cl')), 1]; SNAME = {'news', 'surprise'};
H = min(16, cfg.hor - 1);
% the statistics that are printed: name, variable, quarters after the shock
ST = {'1-year rate, quarters 1 to 4', extras{1}, 1:4; 'inequality, impact', 'INEQ', 0; 'inequality, quarters 0 to 2', 'INEQ', 0:2; ...
      'inequality, quarters 0 to 8', 'INEQ', 0:8; 'consumption, quarter 4', 'C_ndsv', 4; 'GDP, quarter 4', 'GDP', 4};

for k = 1:size(DEF, 1)
    Z = zeros(T, 1); per = DEF{k, 2};
    for i = 1:size(per, 1), Z(key >= 4 * per(i, 1) + per(i, 2) & key <= 4 * per(i, 3) + per(i, 4)) = 1; end
    fprintf('\n%s (%s): %d quarters in the group, %d other quarters\n', DEF{k, 3}, DEF{k, 1}, sum(Z), T - sum(Z));
    PR = {1 - Z, Z}; IR = cell(1, 2);
    for r = 1:2
        sl_set_seed(SEED);
        om = FLOOR + (1 - FLOOR) * PR{r};               % weight of each quarter
        opt = cfg; opt.w = w ./ sqrt(om); opt.cal = w == 1; opt.nobs = sum(om(p + 1:end));
        IR{r} = sl_minnesota_irf(y, opt);               % draws x horizons x variables x shocks
    end
    nd = min(size(IR{1}, 1), size(IR{2}, 1));
    for s = 1:2
        fprintf('  %s shock: other quarters | group [68%% band] | P(larger in the other quarters)\n', SNAME{s});
        for j = 1:size(ST, 1)
            v = strcmp(cols, ST{j, 2});
            a = mean(IR{1}(1:nd, ST{j, 3} + 1, v, SHOCK(s)), 2); b = mean(IR{2}(1:nd, ST{j, 3} + 1, v, SHOCK(s)), 2);
            qa = sl_pctile(a, [16 50 84]); qb = sl_pctile(b, [16 50 84]);
            fprintf('    %-30s %+.2f [%+.2f, %+.2f] | %+.2f [%+.2f, %+.2f] | %.2f\n', ST{j, 1}, qa(2), qa(1), qa(3), qb(2), qb(1), qb(3), mean(a > b));
        end
        A = cell(1, numel(im)); B = A;
        for i = 1:numel(im), A{i} = IR{1}(:, 1:H + 1, im(i), SHOCK(s)); B{i} = IR{2}(:, 1:H + 1, im(i), SHOCK(s)); end
        sl_figure_shocks(A, B, label, {'Other quarters', DEF{k, 3}}, out(['regime_' DEF{k, 1} '_' SNAME{s} '.png']), true, [], sl_shock_colours(SNAME{s}));
        KEEP{sm, k, s, 1} = A; KEEP{sm, k, s, 2} = B;
    end
end
end

%% the two samples side by side: the other quarters in colour, the group in black (median and 68% band)
if numel(SAMPLES) == 2
    nm = cell(1, 2); for sm = 1:2, nm{sm} = sprintf('%dQ%d-%dQ%d', SAMPLES{sm}(1, :), SAMPLES{sm}(2, :)); end
    for k = 1:size(DEF, 1)
        for s = 1:2
            c = sl_shock_colours(SNAME{s});
            sl_figure_shocks(KEEP{1, k, s, 1}, KEEP{2, k, s, 1}, label, nm, fullfile(root, 'Figures', ['regime_' DEF{k, 1} '_' SNAME{s} '_samples.png']), ...
                true, [], c, [], [], {KEEP{1, k, s, 2}, KEEP{2, k, s, 2}});
        end
    end
end

%% one figure per definition, sample of the paper: the news shock (left) and the surprise shock (right);
%  the other quarters in colour, the group in black; last two rows, the difference between the two
%  responses of the interest rate and of inequality (other quarters less group)
ROW = [2 4 5];                                          % of MAIN: the interest rate, GDP, inequality
for k = 1:size(DEF, 1)
    P = cell(1, 2); O = cell(1, 2);
    for s = 1:2
        a = KEEP{1, k, s, 1}; b = KEEP{1, k, s, 2}; nd = min(size(a{5}, 1), size(b{5}, 1));
        dr = a{2}(1:nd, :) - b{2}(1:nd, :); di = a{5}(1:nd, :) - b{5}(1:nd, :);
        P{s} = [a(ROW), {dr, di}]; O{s} = [b(ROW), {[], []}];
        m1 = median(dr(:, 1:13)); m2 = median(di(:, 1:13)); [~, h1] = max(abs(m1)); [~, h2] = max(abs(m2));
        fprintf('%s, %s shock: the difference in the interest rate is largest in quarter %d (%+.2f), that in inequality in quarter %d (%+.2f); correlation over quarters 0 to 12, inequality one quarter later: %.2f\n', ...
            DEF{k, 1}, SNAME{s}, h1 - 1, m1(h1), h2 - 1, m2(h2), corr(m1(1:12)', m2(2:13)'));
    end
    sl_figure_shocks(P{1}, P{2}, [label(ROW), {'Difference in Rate', 'Difference in Inequality'}], {'News shock', 'Surprise shock'}, ...
        fullfile(root, 'Figures', ['regime_' DEF{k, 1} '.png']), true, [], [], [], [], O);
end
