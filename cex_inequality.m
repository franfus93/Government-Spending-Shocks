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
%  Input: Data/cex/CGK_Expenditures.zip, unpacked automatically on the first run. It holds five
%   columns of the household expenditure file of their replication package (household, month,
%   weight, consumption, total expenditure). To rebuild it from the original file, in Stata:
%      use CGK_Expenditures, clear
%      export delimited NEWIDunique date fwt cons totalexp3 using CGK_Expenditures.csv
%   Set the environment variable CEX_SOURCE_DIR to read the CSV from another folder.
%
%  Output: Tables/cex_inequality.csv (not adjusted and adjusted series, with the published
%   series of the replication package and the series in Data/csv/data.csv alongside),
%   Figures/cex_inequality.png
%
%  Run from the repository root:  >> cex_inequality
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'), fullfile(root, 'Functions', 'cex'));
cfg = sl_check_config(root);
src = getenv('CEX_SOURCE_DIR'); if isempty(src), src = fullfile(root, 'Data', 'cex'); end
VAR = 'cons';                                   % the spending measure (a column of the CSV)

%% step001: quarterly household consumption
file = fullfile(src, 'CGK_Expenditures.csv');
if ~exist(file, 'file') && exist(fullfile(src, 'CGK_Expenditures.zip'), 'file')
    fprintf('unpacking CGK_Expenditures.zip\n'); unzip(fullfile(src, 'CGK_Expenditures.zip'), src);
end
fid = fopen(file, 'r'); if fid < 0, error('cex_inequality:input', 'Cannot open %s', file); end
names = strsplit(strtrim(fgetl(fid)), ',');
M = textscan(fid, repmat('%f', 1, numel(names)), 'Delimiter', ',', 'CollectOutput', true); fclose(fid);
M = M{1};
col = @(n) M(:, strcmp(names, n));
id = col('NEWIDunique'); qtr = floor(col('date') / 3);     % date: months since 1960m1; qtr: quarters since 1960Q1
x = col(VAR); x(isnan(x)) = 0; w = col('fwt');
fprintf('%d household-months, %dM%d to %dM%d\n', numel(id), 1960 + floor(min(col('date')) / 12), mod(min(col('date')), 12) + 1, ...
    1960 + floor(max(col('date')) / 12), mod(max(col('date')), 12) + 1);
clear M;
[key, ~, g] = unique([id, qtr], 'rows');
c = accumarray(g, x); months = accumarray(g, 1); fw = accumarray(g, w, [], @max);
keep = months == 3;                              % complete calendar quarters only
hid = key(keep, 1); hq = key(keep, 2); c = c(keep); fw = fw(keep);
fprintf('%d household-quarters, %d kept with three months\n', numel(keep), numel(c));

c(c < 0) = NaN;                                  % trim at the pooled 1st and 99th percentiles of positive values
pos = c > 0;
lim = cx_wpctile(c(pos), fw(pos), [1 99]);
c(pos) = min(max(c(pos), lim(1)), lim(2));
lc = nan(size(c)); lc(pos) = log(c(pos));

%% step003: moments by quarter, households also observed in the previous quarter
[~, loc] = ismember([hid, hq - 1], [hid, hq], 'rows');
lag_c = nan(size(c)); lag_c(loc > 0) = c(loc(loc > 0));
lag_lc = nan(size(c)); lag_lc(loc > 0) = lc(loc(loc > 0));
qs = (min(hq):max(hq))'; T = numel(qs);
sd = nan(T, 1); p10 = sd; p50 = sd; p90 = sd; gini = sd; gini2 = sd; nh = zeros(T, 1);
for t = 1:T
    k = hq == qs(t) & ~isnan(lc) & ~isnan(lag_lc);
    nh(t) = sum(k);
    if nh(t) > 1
        m = sum(fw(k) .* lc(k)) / sum(fw(k));
        sd(t) = sqrt(sum(fw(k) .* (lc(k) - m).^2) / (sum(fw(k)) - 1));
        q = cx_wpctile(lc(k), fw(k), [10 50 90]); p10(t) = q(1); p50(t) = q(2); p90(t) = q(3);
    end
    k = hq == qs(t) & ~isnan(c) & ~isnan(lag_c);
    if sum(k) > 1, gini(t) = cx_wgini(c(k), fw(k)); end                     % zeros included
    k = hq == qs(t) & ~isnan(lc) & ~isnan(lag_c);
    if sum(k) > 1, gini2(t) = cx_wgini(c(k), fw(k)); end                    % zeros excluded
end
year = 1960 + floor(qs / 4); quarter = mod(qs, 4) + 1;
raw = [sd, p90 - p10, p90 - p50, p50 - p10, gini, gini2];
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero'};
for t = find((year == 1982 | year == 1986) & quarter == 1)'      % their "time==10 | time==26"
    raw(t, :) = (raw(t - 1, :) + raw(t + 1, :)) / 2;
end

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
    r = struct('year', year(t), 'quarter', quarter(t), 'households', nh(t));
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
    xlim([1980 2009]); set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'on');
    xlabel(ttl{i}, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05 0.89 0.90 0.09], {'Published (CGKS)', [0.6 0.6 0.6], '-', 3.0; 'This script', [0 0 0], '-', 1.2; ...
    'Series in data.csv (divided by 100)', [0.80 0.15 0.15], '--', 1.2});
file = fullfile(cfg.out, 'cex_inequality.png');
print(f, file, '-dpng', '-r150'); close(f); fprintf('saved %s\n', file);
