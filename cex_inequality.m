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
%   step101  seasonal adjustment: additive X-11 (cx_x11.m), the method that X-12 applies in
%            their EViews program, including the treatment of extreme values
%
%  Inputs, both in Data/cex/ and unpacked automatically on the first run:
%   CGK_Expenditures.zip    five columns of the household file of their replication package
%                           (household, month, weight, consumption, total expenditure, small
%                           durables), to 2011. In Stata:
%                           export delimited NEWIDunique date fwt cons totalexp3 durables
%   CEX_households_raw.zip  the same consumption measure built from the raw survey files for
%                           2006 onwards by cex_build_households.m
%   The series use the first file to 2010Q4 and the second from 2011Q1. The trimming limits are
%   those of the first file, so adding years does not change the earlier values.
%   Set the environment variable CEX_SOURCE_DIR to read the CSV files from another folder.
%
%  The measures are also computed for consumption without the small durables (furniture and
%  household equipment, entertainment equipment, jewellery): columns ending in _nodur.
%  Columns ending in _rd also replace the quarters of the 1996 and 2005 survey redesigns
%  (1996Q1, 2005Q1) by the mean of the adjacent quarters, as the authors do for 1982Q1 and 1986Q1.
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

%% the two household sources: the authors' file (to 2010Q4) and the raw survey files (from 2006)
cx_unpack(src, 'CGK_Expenditures');
[A.hid, A.hq, A.c, A.fw, A.cdur] = cx_quarterly(fullfile(src, 'CGK_Expenditures.csv'));
cx_unpack(src, 'CEX_households_raw');
[B.hid, B.hq, B.c, B.fw, B.cdur] = cx_quarterly(fullfile(src, 'CEX_households_raw.csv'));

%% steps 003 and 101: moments by quarter, splice, seasonal adjustment (cx_series.m)
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero'};
S = cx_series(A, B, 'consumption');
% the same for consumption without the small durables (furniture and household equipment,
% entertainment equipment, jewellery): columns ending in _nodur
A2 = A; A2.c = A.c - A.cdur; B2 = B; B2.c = B.c - B.cdur;
N = cx_series(A2, B2, 'consumption without small durables');
% the same two series with the quarters of the 1996 and 2005 survey redesigns also replaced by the
% mean of the adjacent quarters: columns ending in _rd. In 1996Q1 and 2005Q1 household
% identifiers change, as in 1982Q1 and 1986Q1, and only a fraction of the households can be
% matched to the previous quarter; the authors' code corrects the first two only.
BREAKS = [1982 1; 1986 1; 1996 1; 2005 1];
SR = cx_series(A, B, 'consumption, redesign quarters interpolated', BREAKS);
NR = cx_series(A2, B2, 'consumption without small durables, redesign quarters interpolated', BREAKS);
year = S.year; quarter = S.quarter; nh = S.nh; source = S.source; raw = S.raw; adj = S.adj; T = numel(year);
[tfn, locn] = ismember(S.qs, N.qs);
raw_nd = nan(T, 6); adj_nd = raw_nd; raw_nd(tfn, :) = N.raw(locn(tfn), :); adj_nd(tfn, :) = N.adj(locn(tfn), :);
OTHER = {SR, '_rd'; NR, '_nodur_rd'}; extra = cell(1, 2);
for v = 1:2
    [tfv, locv] = ismember(S.qs, OTHER{v, 1}.qs); e.raw = nan(T, 6); e.adj = nan(T, 6);
    e.raw(tfv, :) = OTHER{v, 1}.raw(locv(tfv), :); e.adj(tfv, :) = OTHER{v, 1}.adj(locv(tfv), :); extra{v} = e;
end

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
    for j = 1:numel(LAB), r.([LAB{j} '_nodur']) = raw_nd(t, j); end
    for j = 1:numel(LAB), r.([LAB{j} '_nodur_sa']) = adj_nd(t, j); end
    for v = 1:2
        for j = 1:numel(LAB), r.([LAB{j} OTHER{v, 2}]) = extra{v}.raw(t, j); end
        for j = 1:numel(LAB), r.([LAB{j} OTHER{v, 2} '_sa']) = extra{v}.adj(t, j); end
    end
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
w_ = 15; h_ = 4.6; f = sl_fig_open(w_, h_, 'cex_inequality');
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
sl_fig_save(f, file);
