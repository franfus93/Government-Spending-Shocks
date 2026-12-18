%% realrate.m  -  The real interest rate after the two shocks: the model's prediction in the data
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  In the model, the effect of a news shock on inequality has the sign of the cumulated response
%  of the expected real interest rate. This script measures that response in the data.
%
%  The model of slides_bvar.m is estimated with the 10-year real interest rate of the Federal
%  Reserve Bank of Cleveland in place of the 1-year Treasury yield. The series starts in 1982,
%  so the sample starts in 1982Q1. A 10-year real rate is the average of the short-term real
%  rates expected over the next ten years (plus a term premium): its response is therefore
%  already a measure of the cumulated expected real rate of the model.
%
%  With REAL_RATE = 'var' the real rate is instead built inside the VAR: PCE inflation is
%  added to the baseline model, and the real rate is the 1-year Treasury yield less the
%  inflation that the VAR itself expects over the following four quarters.
%
%  Output: Figures/realrate_data.png, with the responses to the news shock (left) and to the
%  surprise shock (right) of the real rate and of consumption inequality. The main numbers
%  are printed (also the cumulated response of the real rate, which is not drawn).
%
%  Run from the repository root:  >> realrate
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
%  The baseline: keep these equal to the settings of slides_bvar.m (inflation is added below)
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
HORIZON = 16;                   % quarters shown (0 to HORIZON)
REAL_RATE = 'cleveland';        % 'cleveland': the Cleveland Fed 10-year real rate replaces the 1-year yield
                                % 'var':       1-year yield less the inflation expected by the VAR
%% ---------------------------------------------------------------------------

sl_set_seed(2030);
base = sl_config(root, o.SAMPLE);
switch REAL_RATE
    case 'cleveland'
        if 4 * o.SAMPLE(1, 1) + o.SAMPLE(1, 2) < 4 * 1982 + 1, o.SAMPLE(1, :) = [1982 1]; end   % the series starts in 1982Q1
        o.EXTRAS(strcmp(o.EXTRAS, 'GS1')) = {'RR10'};
    case 'var'
        o.EXTRAS = [{'INFL'}, o.EXTRAS];                       % inflation, then the baseline variables
    otherwise, error('realrate:option', 'REAL_RATE must be ''cleveland'' or ''var''');
end
[d, cfg, extras] = sl_setup(root, o, 0);
if ~strcmp(cfg.out, base.out) && exist(cfg.out, 'dir') && numel(dir(cfg.out)) == 2, rmdir(cfg.out); end
cfg.hor = HORIZON + 5;                                 % four more quarters, for expected inflation
cols = sl_cols(extras, 'INEQ');
[news, sur] = sl_irfs(d, cols, 'F_cl', cfg);

%% the real rate and its cumulated response, draw by draw
Z = {news, sur}; NAME = {'news', 'surprise'}; H = HORIZON + 1;
P = cell(2, 3);                                        % shock x {real rate, cumulated, inequality}
for s = 1:2
    q = sl_get(Z{s}, cols, 'INEQ');
    if strcmp(REAL_RATE, 'cleveland')
        rr = sl_get(Z{s}, cols, 'RR10'); rr = rr(:, 1:H);
    else
        i1 = sl_get(Z{s}, cols, 'GS1'); pi = sl_get(Z{s}, cols, 'INFL'); epi = zeros(size(i1, 1), H);
        for h = 1:H, epi(:, h) = mean(pi(:, h+1:h+4), 2); end
        rr = i1(:, 1:H) - epi;
    end
    cum = cumsum(rr, 2) / 4;
    P(s, :) = {rr, cum, q(:, 1:H)};
    fprintf('\n%s shock: inequality on impact %+.2f\n', NAME{s}, median(q(:, 1)));
    for h = [0 1 2 4 8 12 16]
        if h > HORIZON, continue; end
        a = sl_pctile(rr(:, h+1), [16 50 84]); b = sl_pctile(cum(:, h+1), [16 50 84]);
        fprintf('  quarter %2d: real rate %+.2f [%+.2f, %+.2f];  cumulated %+.2f [%+.2f, %+.2f],  P(cumulated > 0) %.2f\n', ...
            h, a(2), a(1), a(3), b(2), b(1), b(3), mean(cum(:, h+1) > 0));
    end
end

%% the two shocks compared: is the real rate higher after news than after a surprise?
fprintf('\nnews less surprise, cumulated real rate\n');
df = P{1, 2} - P{2, 2};
for h = [2 4 8 12 16]
    if h > HORIZON, continue; end
    b = sl_pctile(df(:, h+1), [16 50 84]);
    fprintf('  quarter %2d: %+.2f [%+.2f, %+.2f],  P(difference > 0) %.2f\n', h, b(2), b(1), b(3), mean(df(:, h+1) > 0));
end

%% figure
%  The 10-year real rate is already an average of the real rates expected over ten years, so it
%  is shown as it is. The 1-year rate built in the VAR is shown with its cumulated value too.
if strcmp(REAL_RATE, 'cleveland'), LAB = {'10-Year Real Rate', 'Consumption Inequality'}; k = [1 3];
else, LAB = {'Real 1-Year Rate', 'Cumulated Real Rate', 'Consumption Inequality'}; k = [1 2 3];
end
sl_figure_shocks(P(1, k), P(2, k), LAB, {'News shock', 'Surprise shock'}, fullfile(base.out, 'realrate_data.png'), true);
