%% cex_inequality.m  -  Consumption inequality from the Consumer Expenditure Survey
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  MATLAB version of the steps of Coibion, Gorodnichenko, Kueng and Silvia (2017), "Innocent
%  bystanders? Monetary policy and inequality" (replication files in CGSS17/), that build the
%  inequality measures used in the paper:
%     standard deviation of log consumption, 90-10 gap of log consumption, Gini of consumption.
%  It also computes the Gini of LOG consumption (gini_ln): this is what the column GINI of
%  Data/data.xlsx (Mangiante and Meichtry) measures.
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
%   CGK_Expenditures.zip    seven columns of the household file of their replication package
%                           (household, month, weight, consumption, services, small
%                           durables, food at home), to 2011. In Stata:
%                           export delimited NEWIDunique date fwt cons services durables foodhome
%   CEX_households_raw.zip  the same consumption measure built from the raw survey files for
%                           2006 onwards by cex_build_households.m
%   The series use the first file to 2010Q4 and the second from 2011Q1. The trimming limits are
%   the 1st and 99th percentiles of all the household-quarters used (both files), so adding years
%   changes the earlier values slightly. With WHOLE = false they are those of the first file only,
%   as in the authors' series, which end in 2008.
%   Set the environment variable CEX_SOURCE_DIR to read the CSV files from another folder.
%
%  The measures are computed for eight versions of consumption: services counted twice (the
%  authors' measure) or once, with or without small durables, and with or without the
%  correction of the 1996 and 2005 survey-redesign quarters. See the list of suffixes below.
%  Each also exists with all households (_np, in place of _rd) and with trimming by quarter (_tq):
%  24 versions in all. A further version (suffix _mm) reproduces the series of Mangiante and Meichtry, used in the slides.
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
[A.hid, A.hq, A.c, A.fw, A.cdur, A.csvc] = cx_quarterly(fullfile(src, 'CGK_Expenditures.csv'));
cx_unpack(src, 'CEX_households_raw');
[B.hid, B.hq, B.c, B.fw, B.cdur, B.csvc] = cx_quarterly(fullfile(src, 'CEX_households_raw.csv'));

%% steps 003 and 101: moments by quarter, splice, seasonal adjustment (cx_series.m), for every
%  version of the consumption measure. The suffix of the columns tells the version:
%    (none)   the authors' measure: nondurables, services and small durables, where their
%             "nondurables" already contains the services items, so services count twice
%    _s1      services counted once
%    _nodur   without the small durables (furniture and household equipment, entertainment
%             equipment, jewellery)
%    _rd      the quarters of the 1996 and 2005 survey redesigns (1996Q1, 2005Q1) also replaced by
%             the mean of the adjacent quarters. Household identifiers change in those quarters,
%             as in 1982Q1 and 1986Q1, and only a fraction of households can be matched to the
%             previous quarter; the authors' code corrects the first two only.
%    _np      every household with three months in the quarter is used, also those not observed in
%             the previous quarter. The authors require the previous quarter; without it there is
%             no break in the quarters where household identifiers change, so _np replaces _rd.
%    _tq      consumption trimmed to the 1st and 99th percentiles of each quarter, instead of
%             limits that are fixed in real terms over the whole sample
%  The suffixes combine, in this order: _s1_nodur_rd_tq or _s1_nodur_np_tq.
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero', 'gini_ln'};
BREAKS = [1982 1; 1986 1; 1996 1; 2005 1];
WHOLE = true;                                    % trimming limits from the whole pooled sample (false: from the authors' file only)
V = struct('suffix', {}, 'S', {});
% rd: 0 = the authors' two break quarters, 1 = the redesign quarters too, 2 = no matching with the
% previous quarter (suffix _np), which needs no break quarter. tq: trimming within each quarter.
for tq = 0:1
    for once = 0:1
        for nodur = 0:1
            for rd = 0:2
                A2 = A; B2 = B; suffix = ''; label = 'consumption';
                if once,  A2.c = A2.c - A.csvc; B2.c = B2.c - B.csvc; suffix = [suffix '_s1']; label = [label ', services once']; end %#ok<AGROW>
                if nodur, A2.c = A2.c - A.cdur; B2.c = B2.c - B.cdur; suffix = [suffix '_nodur']; label = [label ', no small durables']; end %#ok<AGROW>
                opt = struct('previous', rd < 2, 'byquarter', tq == 1); br = [];
                if rd == 1, br = BREAKS; suffix = [suffix '_rd']; label = [label ', redesign quarters interpolated']; end %#ok<AGROW>
                if rd == 2, suffix = [suffix '_np']; label = [label ', all households']; end %#ok<AGROW>
                if tq, suffix = [suffix '_tq']; label = [label ', trimmed by quarter']; end %#ok<AGROW>
                V(end+1) = struct('suffix', suffix, 'S', cx_series(A2, B2, label, br, WHOLE, opt)); %#ok<SAGROW>
            end
        end
    end
end

%% the series of Mangiante and Meichtry (the inequality series of Data/data.xlsx, to 2019Q4)
%  They follow Coibion et al. Four differences from the series above bring this script close to
%  theirs; each was found by comparing the two series quarter by quarter:
%   1. the trimming limits are the 1st and 99th percentiles of the whole pooled sample;
%   2. food at home is scaled up by 13 percent from 1988 to 2007Q1. The authors' household file
%      scales it by that much in 1982-87, when the food question was different; in their series
%      the scaling continues until the question changed again in 2007Q2;
%   3. the spending reported in interviews from April 2010 to the end of the authors' file is
%      counted twice, as when that file and newer survey files that overlap it are added up.
%      With the trimming limits this lowers measured inequality in 2010Q2-Q4;
%   4. the services items whose code was introduced after 2010 (telephone, admissions, child
%      care: about 3.5 percent of consumption) are left out, as with the list of codes of 2010.
%  Suffix of the columns: _mm.
MM_A = struct('food_home', [1.13, (1988 - 1960) * 12, (2007 - 1960) * 12 + 2], 'twice_from', (2010 - 1960) * 12 + 3);
MM_B = struct('drop_new_services', true);
[A3.hid, A3.hq, A3.c, A3.fw] = cx_quarterly(fullfile(src, 'CGK_Expenditures.csv'), MM_A);
[B3.hid, B3.hq, B3.c, B3.fw] = cx_quarterly(fullfile(src, 'CEX_households_raw.csv'), MM_B);
V(end+1) = struct('suffix', '_mm', 'S', cx_series(A3, B3, 'consumption, as Mangiante and Meichtry', [], true));
S = V(1).S;                                      % the authors' measure: sets the dates and is compared below
year = S.year; quarter = S.quarter; nh = S.nh; source = S.source; raw = S.raw; adj = S.adj; T = numel(year);

%% compare with the published series and with the series used in the paper
pub = sl_read_csv(fullfile(root, 'Data', 'csv', 'cgks_inequality_published.csv'));
dat = sl_read_csv(fullfile(root, 'Data', 'csv', 'data.csv'));
PUB = {'C_SD_LNCONS_SA', 'C_P9010_LNCONS_SA', '', '', 'C_GINI_CONS_SA', 'C_GINI2_CONS_SA', ''};
OWN = {'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'C_9050_LNCONS_SA', 'C_5010_LNCONS_SA', 'GINI', 'GINI', 'GINI'};
SCALE = [100 100 100 1 100 100 1000];            % units of the series in data.csv relative to this script
% The column GINI of data.csv is the Gini of LOG consumption times 1000 (level about 46), the last
% measure here (gini_ln). The Gini of consumption (gini) is about 0.34 and is a different measure.
match = @(s, yy, qq) arrayfun(@(a, b) cx_find_row(s, a, b), yy, qq);
ip = match(pub, year, quarter); id_ = match(dat, year, quarter);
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

fprintf('\n%-14s %-22s %6s %8s %10s %10s\n', 'series', 'compared with', 'obs', 'corr', 'mean gap', 'max gap');
P = nan(T, numel(LAB)); D = P;
for j = 1:numel(LAB)
    if ~isempty(PUB{j}), v = sl_col(pub, PUB{j}); P(ip > 0, j) = v(ip(ip > 0)); end
    v = sl_col(dat, OWN{j}) / SCALE(j); D(id_ > 0, j) = v(id_(id_ > 0));
    cx_report(LAB{j}, 'published (CGKS)', adj(:, j), P(:, j));
    cx_report(LAB{j}, 'series in data.csv', adj(:, j), D(:, j));
    k = find(strcmp({V.suffix}, '_mm')); [tf, loc] = ismember(S.qs, V(k).S.qs); R = nan(T, 1); R(tf) = V(k).S.adj(loc(tf), j);
    cx_report([LAB{j} '_mm'], 'series in data.csv', R, D(:, j));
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
