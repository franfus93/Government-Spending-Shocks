%% cex_inequality.m  -  Consumption inequality from the Consumer Expenditure Survey
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Builds the inequality measures of the paper, following the steps of Coibion, Gorodnichenko,
%  Kueng and Silvia (2017), "Innocent bystanders? Monetary policy and inequality" (replication
%  files in CGSS17/):
%     standard deviation of log consumption, 90-10, 90-50 and 50-10 gaps of log consumption,
%     Gini of consumption, Gini of log consumption.
%
%  Steps (the file names are those of their do-files)
%   step001  monthly household spending summed to calendar quarters; households with fewer
%            than three months in the quarter dropped; consumption trimmed to the 1st and 99th
%            percentiles of the pooled sample
%   step003  each quarter, weighted moments across the households also observed in the
%            previous quarter; the quarters with a break in household identifiers replaced by
%            the mean of the adjacent quarters
%   step101  seasonal adjustment: additive X-11 (cx_x11.m), the method that X-12 applies in
%            their EViews program, including the treatment of extreme values
%
%  Two differences from Coibion et al., both fixed here:
%   - services are counted once. In their consumption measure "nondurables" already contains
%     the services items, so that services count twice;
%   - the quarters of the 1996 and 2005 survey redesigns (1996Q1, 2005Q1) are replaced by the
%     mean of the adjacent quarters, as they do for 1982Q1 and 1986Q1. Household identifiers
%     change in those quarters too and fewer than half the households can be matched to the
%     previous quarter.
%
%  Inputs, both in Data/cex/ and unpacked automatically on the first run:
%   CGK_Expenditures.zip    columns of the household file of their replication package
%                           (household, month, weight, consumption, services, small durables), to 2011
%   CEX_households_raw.zip  the same consumption measure built from the raw survey files for
%                           2006 onwards by cex_build_households.m
%   The series use the first file to 2010Q4 and the second from 2011Q1. The trimming limits are
%   the 1st and 99th percentiles of all the household-quarters used (both files).
%   Set the environment variable CEX_SOURCE_DIR to read the CSV files from another folder.
%
%  The measures are computed for eight versions; the suffix of the columns tells the version:
%    (none)   the benchmark: nondurables, services and small durables
%    _nodur   without the small durables (furniture and household equipment, entertainment
%             equipment, jewellery)
%    _np      every household with three months in the quarter is used, also those not observed in
%             the previous quarter. No quarter then has a break in identifiers.
%    _tq      consumption trimmed to the 1st and 99th percentiles of each quarter, instead of
%             limits that are fixed in real terms over the whole sample
%  The suffixes combine, in this order: _nodur_np_tq.
%
%  Output: Tables/cex_inequality.csv (not adjusted and adjusted series; source 1 = authors'
%   household file, 2 = raw survey files), Figures/cex_inequality.png
%
%  Run from the repository root:  >> cex_inequality
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'), fullfile(root, 'Functions', 'cex'));
alt = getenv('CHECKS_OUT_DIR');                  % optional: write the output somewhere else
if isempty(alt), cfg.tables = fullfile(root, 'Tables'); cfg.out = fullfile(root, 'Figures');
else, cfg.tables = alt; cfg.out = alt;
end
if ~exist(cfg.tables, 'dir'), mkdir(cfg.tables); end
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
src = getenv('CEX_SOURCE_DIR'); if isempty(src), src = fullfile(root, 'Data', 'cex'); end

%% the two household sources: the authors' file (to 2010Q4) and the raw survey files (from 2006)
cx_unpack(src, 'CGK_Expenditures');
[A.hid, A.hq, A.c, A.fw, A.cdur, A.csvc] = cx_quarterly(fullfile(src, 'CGK_Expenditures.csv'));
cx_unpack(src, 'CEX_households_raw');
[B.hid, B.hq, B.c, B.fw, B.cdur, B.csvc] = cx_quarterly(fullfile(src, 'CEX_households_raw.csv'));

A.c = A.c - A.csvc; B.c = B.c - B.csvc;          % services counted once

%% steps 003 and 101: moments by quarter, splice, seasonal adjustment (cx_series.m), for every version
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero', 'gini_ln'};
BREAKS = [1982 1; 1986 1; 1996 1; 2005 1];       % quarters with a break in household identifiers
V = struct('suffix', {}, 'S', {});
for tq = 0:1
    for np = 0:1
        for nodur = 0:1
            A2 = A; B2 = B; suffix = ''; label = 'consumption';
            if nodur, A2.c = A2.c - A.cdur; B2.c = B2.c - B.cdur; suffix = [suffix '_nodur']; label = [label ', no small durables']; end %#ok<AGROW>
            if np, suffix = [suffix '_np']; label = [label ', all households']; end %#ok<AGROW>
            if tq, suffix = [suffix '_tq']; label = [label ', trimmed by quarter']; end %#ok<AGROW>
            opt = struct('previous', ~np, 'byquarter', tq == 1);
            V(end+1) = struct('suffix', suffix, 'S', cx_series(A2, B2, label, BREAKS, true, opt)); %#ok<SAGROW>
        end
    end
end
S = V(1).S;                                      % the benchmark: sets the dates and is compared below
year = S.year; quarter = S.quarter; nh = S.nh; source = S.source; adj = S.adj; T = numel(year);

%% write the table
rows = cell(T, 1);
for t = 1:T
    r = struct('year', year(t), 'quarter', quarter(t), 'households', nh(t), 'source', source(t));
    for v = 1:numel(V)
        k = find(V(v).S.qs == S.qs(t), 1);
        for j = 1:numel(LAB)
            if isempty(k), r.([LAB{j} V(v).suffix]) = NaN; else, r.([LAB{j} V(v).suffix]) = V(v).S.raw(k, j); end
        end
        for j = 1:numel(LAB)
            if isempty(k), r.([LAB{j} V(v).suffix '_sa']) = NaN; else, r.([LAB{j} V(v).suffix '_sa']) = V(v).S.adj(k, j); end
        end
    end
    rows{t} = r;
end
cx_write_series(fullfile(cfg.tables, 'cex_inequality.csv'), rows);

%% compare the benchmark with the published series of Coibion et al. (which end in 2008 and count
%  services twice, so the levels differ)
pub = sl_read_csv(fullfile(root, 'Data', 'csv', 'cgks_inequality_published.csv'));
PUB = {'C_SD_LNCONS_SA', 'C_P9010_LNCONS_SA', '', '', 'C_GINI_CONS_SA', 'C_GINI2_CONS_SA', ''};
ip = arrayfun(@(a, b) cx_find_row(pub, a, b), year, quarter);
fprintf('\n%-14s %-22s %6s %8s %10s %10s\n', 'series', 'compared with', 'obs', 'corr', 'mean gap', 'max gap');
P = nan(T, numel(LAB));
for j = 1:numel(LAB)
    if isempty(PUB{j}), continue; end
    v = sl_col(pub, PUB{j}); P(ip > 0, j) = v(ip(ip > 0));
    cx_report(LAB{j}, 'published (CGKS)', adj(:, j), P(:, j));
end

% figure: three measures, this script against the published series
tq = year + (quarter - 1) / 4; show = [1 2 5]; ttl = {'Standard Deviation', '90-10 Gap', 'Gini'};
w_ = 15; h_ = 4.6; f = sl_fig_open(w_, h_, 'cex_inequality');
for i = 1:3
    axes('Position', [0.05 + (i - 1) * 0.325, 0.24, 0.27, 0.62]); %#ok<LAXES>
    plot(tq, P(:, show(i)), '-', 'Color', [0.6 0.6 0.6], 'LineWidth', 3.0); hold on;
    plot(tq, adj(:, show(i)), 'k-', 'LineWidth', 1.2); hold off;
    xlim([1980 year(end) + 1]); set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'on');
    xlabel(ttl{i}, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05 0.89 0.90 0.09], {'Coibion et al. (2017), services counted twice', [0.6 0.6 0.6], '-', 3.0; 'This script', [0 0 0], '-', 1.2});
file = fullfile(cfg.out, 'cex_inequality.png');
sl_fig_save(f, file);
