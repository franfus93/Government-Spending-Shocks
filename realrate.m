%% realrate.m  -  The real interest rate after the two shocks: the model's prediction in the data
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  In the model, the effect of a news shock on inequality has the sign of the cumulated response
%  of the expected real interest rate. This script measures that response in the data.
%
%  The model of slides_bvar.m is estimated with PCE inflation added (ordered after consumption).
%  The real rate is the 1-year Treasury yield less the inflation that the VAR itself expects
%  over the following four quarters: at horizon h, the response of the yield less the average
%  response of inflation at horizons h+1 to h+4. The cumulated real rate is the sum of the
%  responses of the real rate from the impact quarter, divided by four (percentage points
%  over years).
%
%  Output: Figures/realrate_data.png, with the responses to the news shock (left) and to the
%  surprise shock (right) of the 1-year rate, expected inflation, the real rate and the
%  cumulated real rate. The main numbers are printed.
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
%% ---------------------------------------------------------------------------

sl_set_seed(2030);
base = sl_config(root, o.SAMPLE);
o.EXTRAS = [{'INFL'}, o.EXTRAS];                       % inflation, then the baseline variables
[d, cfg, extras] = sl_setup(root, o, 0);
if ~strcmp(cfg.out, base.out) && exist(cfg.out, 'dir') && numel(dir(cfg.out)) == 2, rmdir(cfg.out); end
cfg.hor = HORIZON + 5;                                 % four more quarters, for expected inflation
cols = sl_cols(extras, 'INEQ');
[news, sur] = sl_irfs(d, cols, 'F_cl', cfg);

%% the real rate and its cumulated response, draw by draw
Z = {news, sur}; NAME = {'news', 'surprise'}; H = HORIZON + 1;
P = cell(2, 4);                                        % shock x {1-year rate, expected inflation, real rate, cumulated}
for s = 1:2
    i1 = sl_get(Z{s}, cols, 'GS1'); pi = sl_get(Z{s}, cols, 'INFL'); q = sl_get(Z{s}, cols, 'INEQ');
    epi = zeros(size(i1, 1), H);
    for h = 1:H, epi(:, h) = mean(pi(:, h+1:h+4), 2); end
    rr = i1(:, 1:H) - epi; cum = cumsum(rr, 2) / 4;
    P(s, :) = {i1(:, 1:H), epi, rr, cum};
    fprintf('\n%s shock: inequality on impact %+.2f\n', NAME{s}, median(q(:, 1)));
    for h = [0 2 4 8 12 16]
        if h > HORIZON, continue; end
        a = sl_pctile(rr(:, h+1), [16 50 84]); b = sl_pctile(cum(:, h+1), [16 50 84]);
        fprintf('  quarter %2d: real rate %+.2f [%+.2f, %+.2f];  cumulated %+.2f [%+.2f, %+.2f],  P(cumulated > 0) %.2f\n', ...
            h, a(2), a(1), a(3), b(2), b(1), b(3), mean(cum(:, h+1) > 0));
    end
end

%% the two shocks compared: is the real rate higher after news than after a surprise?
fprintf('\nnews less surprise, cumulated real rate\n');
df = P{1, 4} - P{2, 4};
for h = [2 4 8 12 16]
    if h > HORIZON, continue; end
    b = sl_pctile(df(:, h+1), [16 50 84]);
    fprintf('  quarter %2d: %+.2f [%+.2f, %+.2f],  P(difference > 0) %.2f\n', h, b(2), b(1), b(3), mean(df(:, h+1) > 0));
end

%% figure
LAB = {'1-Year Rate', 'Expected Inflation', 'Real Rate', 'Cumulated Real Rate'};
sl_figure_shocks(P(1, :), P(2, :), LAB, {'News shock', 'Surprise shock'}, fullfile(base.out, 'realrate_data.png'), true);
