%% cex_inequality.m  -  Consumption inequality from the Consumer Expenditure Survey
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  MATLAB version of the steps of Coibion, Gorodnichenko, Kueng and Silvia (2017), "Innocent
%  bystanders? Monetary policy and inequality" (replication files in CGSS17/), that build the
%  inequality measures used in the paper:
%     standard deviation of log consumption, 90-10 gap of log consumption, Gini of consumption.
%
%  Steps (the file names are those of their do-files)
%   step001  monthly household spending summed to calendar quarters; households with fewer
%            than three months in the quarter dropped; consumption trimmed to the 1st and 99th
%            percentiles of the pooled sample
%   step003  each quarter, weighted moments across the households also observed in the
%            previous quarter; the two quarters with a break in household identifiers
%            (1982Q1, 1986Q1) replaced by the mean of the adjacent quarters
%   step101  seasonal adjustment (they use X-12 in EViews; here the X-11 filters, cx_x11.m)
%
%  Inputs, both in Data/cex/ and unpacked automatically on the first run:
%   CGK_Expenditures.zip    five columns of the household file of their replication package
%                           (household, month, weight, consumption, total expenditure), to 2011.
%                           In Stata: export delimited NEWIDunique date fwt cons totalexp3
%   CEX_households_raw.zip  the same consumption measure built from the raw survey files for
%                           2006 onwards by cex_build_households.m
%   The series use the first file to 2010Q4 and the second from 2011Q1. The trimming limits are
%   those of the first file, so adding years does not change the earlier values.
%   Set the environment variable CEX_SOURCE_DIR to read the CSV files from another folder.
%
%  Output: Tables/cex_inequality.csv (not adjusted and adjusted series; source 1 = authors'
%   household file, 2 = raw survey files; compared on screen with the published
%   series of the replication package and the series in Data/csv/data.csv alongside),
%   Figures/cex_inequality.png
%
%  Run from the repository root:  >> cex_inequality
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'), fullfile(root, 'Functions', 'cex'));
alt = getenv('CHECKS_OUT_DIR');                  % optional: write the output somewhere else
if isempty(alt), cfg.tables = fullfile(root, 'Tables'); cfg.out = fullfile(root, 'Figures');
else, cfg.tables = alt; cfg.out = alt; if ~exist(alt, 'dir'), mkdir(alt); end
end
src = getenv('CEX_SOURCE_DIR'); if isempty(src), src = fullfile(root, 'Data', 'cex'); end

%% steps 001 and 003 on the authors' household file (to 2010Q4)
cx_unpack(src, 'CGK_Expenditures');
[hid, hq, c, fw] = cx_quarterly(fullfile(src, 'CGK_Expenditures.csv'));
pos = c > 0;
lim = cx_wpctile(c(pos), fw(pos), [1 99]);       % trimming limits: 1st and 99th percentiles of their pooled sample
fprintf('trimming limits (1982-84 dollars per quarter): %.0f and %.0f\n', lim);
[qa, ra, na] = cx_moments(hid, hq, c, fw, lim);

%% the same on the households built from the raw survey files (cex_build_households.m), from 2006
cx_unpack(src, 'CEX_households_raw');
[hid, hq, c, fw] = cx_quarterly(fullfile(src, 'CEX_households_raw.csv'));
[qb, rb, nb] = cx_moments(hid, hq, c, fw, lim);  % same limits, so that the earlier series are unchanged

% how close the two sources are where they overlap (not seasonally adjusted)
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero'};
% (from 2007Q2: in the earlier quarters the raw-file series are higher, for a reason not yet
% identified; those quarters are not used, the splice is in 2011)
[tf, loc] = ismember(qb, qa); ov = tf & ~isnan(rb(:, 1)) & qb >= (2007 - 1960) * 4 + 1; ov(tf) = ov(tf) & ~isnan(ra(loc(tf), 1));
fprintf('\noverlap of the two household files, %dQ%d to %dQ%d, not seasonally adjusted\n', 1960 + floor(min(qb(ov)) / 4), ...
    mod(min(qb(ov)), 4) + 1, 1960 + floor(max(qb(ov)) / 4), mod(max(qb(ov)), 4) + 1);
fprintf('%-14s %-22s %6s %8s %10s %10s\n', 'series', 'compared with', 'obs', 'corr', 'mean gap', 'max gap');
for j = 1:numel(LAB), cx_report(LAB{j}, 'authors'' households', rb(ov, j), ra(loc(ov), j)); end

% splice: the authors' households to 2010Q4, the raw survey files from 2011Q1
SPLICE = (2011 - 1960) * 4;                      % 2011Q1
qs = (min(qa):max(qb))'; keep_b = qb >= SPLICE & nb > 0;
raw = nan(numel(qs), 6); nh = zeros(numel(qs), 1); source = ones(numel(qs), 1);
[~, ia] = ismember(qa(qa < SPLICE), qs); raw(ia, :) = ra(qa < SPLICE, :); nh(ia) = na(qa < SPLICE);
[~, ib] = ismember(qb(keep_b), qs); raw(ib, :) = rb(keep_b, :); nh(ib) = nb(keep_b); source(qs >= SPLICE) = 2;
MINHH = 1000;                                    % the series stop before quarters with fewer households than this
T = find(nh >= MINHH, 1, 'last');                % (2025Q3 and 2025Q4: interviews were suspended in late 2025)
fprintf('series end in %dQ%d; later quarters have fewer than %d households\n', 1960 + floor(qs(T) / 4), mod(qs(T), 4) + 1, MINHH);
qs = qs(1:T); raw = raw(1:T, :); nh = nh(1:T); source = source(1:T);
year = 1960 + floor(qs / 4); quarter = mod(qs, 4) + 1;
for t = find((year == 1982 | year == 1986) & quarter == 1)'      % their "time==10 | time==26"
    raw(t, :) = (raw(t - 1, :) + raw(t + 1, :)) / 2;
end
gap = find(isnan(raw(:, 1)) & (1:T)' > 1 & (1:T)' < T)';         % quarters without interviews (late 2025)
for t = gap, raw(t, :) = (raw(t - 1, :) + raw(t + 1, :)) / 2; fprintf('%dQ%d interpolated: too few households\n', year(t), quarter(t)); end

%% step101: seasonal adjustment
adj = nan(size(raw));
for j = 1:size(raw, 2), adj(:, j) = cx_x11(raw(:, j)); end

%% compare with the published series and with the series used in the paper
pub = sl_read_csv(fullfile(root, 'Data', 'csv', 'cgks_inequality_published.csv'));
dat = sl_read_csv(fullfile(root, 'Data', 'csv', 'data.csv'));
PUB = {'C_SD_LNCONS_SA', 'C_P9010_LNCONS_SA', '', '', 'C_GINI_CONS_SA', 'C_GINI2_CONS_SA'};
OWN = {'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'C_9050_LNCONS_SA', 'C_5010_LNCONS_SA', 'GINI', 'GINI'};
SCALE = [100 100 100 1 100 100];                 % units of the series in data.csv relative to this script
match = @(s, yy, qq) arrayfun(@(a, b) cx_find_row(s, a, b), yy, qq);
ip = match(pub, year, quarter); id_ = match(dat, year, quarter);
rows = cell(T, 1);
for t = 1:T
    r = struct('year', year(t), 'quarter', quarter(t), 'households', nh(t), 'source', source(t));
    for j = 1:numel(LAB), r.(LAB{j}) = raw(t, j); end
    for j = 1:numel(LAB), r.([LAB{j} '_sa']) = adj(t, j); end
    rows{t} = r;
end
cx_write_series(fullfile(cfg.tables, 'cex_inequality.csv'), rows);

fprintf('\n%-14s %-22s %6s %8s %10s %10s\n', 'series', 'compared with', 'obs', 'corr', 'mean gap', 'max gap');
P = nan(T, numel(LAB)); D = P;
for j = 1:numel(LAB)
    if ~isempty(PUB{j}), v = sl_col(pub, PUB{j}); P(ip > 0, j) = v(ip(ip > 0)); end
    v = sl_col(dat, OWN{j}) / SCALE(j); D(id_ > 0, j) = v(id_(id_ > 0));
    cx_report(LAB{j}, 'published (CGKS)', adj(:, j), P(:, j));
    cx_report(LAB{j}, 'series in data.csv', adj(:, j), D(:, j));
end

% figure: the three measures, this script against the published series
tq = year + (quarter - 1) / 4; show = [1 2 5]; ttl = {'Standard Deviation', '90-10 Gap', 'Gini'};
f = figure('Visible', 'off', 'Color', 'w'); w_ = 15; h_ = 4.6;
set(f, 'PaperUnits', 'inches', 'PaperPosition', [0 0 w_ h_], 'PaperSize', [w_ h_]);
for i = 1:3
    axes('Position', [0.05 + (i - 1) * 0.325, 0.24, 0.27, 0.62]); %#ok<LAXES>
    plot(tq, P(:, show(i)), '-', 'Color', [0.6 0.6 0.6], 'LineWidth', 3.0); hold on;
    plot(tq, adj(:, show(i)), 'k-', 'LineWidth', 1.2);
    plot(tq, D(:, show(i)), '--', 'Color', [0.80 0.15 0.15], 'LineWidth', 1.2); hold off;
    xlim([1980 year(end) + 1]); set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'on');
    xlabel(ttl{i}, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05 0.89 0.90 0.09], {'Published (CGKS)', [0.6 0.6 0.6], '-', 3.0; 'This script', [0 0 0], '-', 1.2; ...
    'Series in data.csv (divided by 100)', [0.80 0.15 0.15], '--', 1.2});
file = fullfile(cfg.out, 'cex_inequality.png');
print(f, file, '-dpng', '-r150'); close(f); fprintf('saved %s\n', file);
