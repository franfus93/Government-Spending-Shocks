function d = sl_load_data(root, nfactors)
% SL_LOAD_DATA  Data for the slide models, 1981Q4-2019Q4, as a struct of column vectors.
%   Reads the CSV files in Data/ and Data/csv/ (see Data/csv/README.txt for their origin).
%   Adds: C_ndsv   consumption of nondurables and services, 100 x log (FRED-QD)
%         FY, nY   SPF mean forecast of GDP growth over the next four quarters, and its revision
%         F_cl     fiscal news: F(1,4) cleaned of FY and nY (the baseline)
%         F_gb     F(1,4) cleaned of the Greenbook GDP growth forecast (robustness)
%         F_prev   F(1,4) cleaned of the previous round's SPF GDP growth forecast (robustness)
%         RR10,RR1 Cleveland Fed 10-year and 1-year real rates, last month of each quarter
%         YOY_PCE  year-on-year PCE inflation
%         PC1..    FRED-QD factors, if nfactors > 0
%   The inequality series are those chosen with INEQUALITY in the calling script (sl_inequality_source.m).
if nargin < 2, nfactors = 0; end
dat = fullfile(root, 'Data');
% ---- main data set
M = sl_read_csv(fullfile(dat, 'csv', 'data.csv'));
d = struct();
for j = 1:numel(M.names), d.(sl_fieldname(M.names{j})) = M.num(:, j); end   % e.g. RAMEY.1 -> RAMEY_1
key = 4 * d.YEAR + d.QUARTER;
% ---- inequality series: those of data.csv, or the ones rebuilt by cex_inequality.m
if strcmp(sl_inequality_source(), 'cex')
    X = sl_read_csv(fullfile(root, 'Tables', 'cex_inequality.csv'));
    xkey = 4 * sl_col(X, 'year') + sl_col(X, 'quarter');
    PAIRS = {'C_SD_LNCONS_SA', 'sd_ln_sa'; 'C_9010_LNCONS_SA', 'p9010_ln_sa'; 'C_9050_LNCONS_SA', 'p9050_ln_sa'; ...
             'C_5010_LNCONS_SA', 'p5010_ln_sa'; 'GINI', 'gini_sa'};
    for j = 1:size(PAIRS, 1), d.(PAIRS{j, 1}) = 100 * lookup(key, xkey, sl_col(X, PAIRS{j, 2})); end
    fprintf('inequality series: rebuilt from the Consumer Expenditure Survey (Tables/cex_inequality.csv)\n');
else
    fprintf('inequality series: those of Data/data.xlsx\n');
end
% ---- FRED-QD: consumption of nondurables and services, PCE prices
Q = sl_read_csv(fullfile(dat, 'FRED-QD.csv'));
rows = 3:size(Q.num, 1);                               % skip the "factors" and "transform" rows
[qy, qm] = split_date(Q.text(rows, 1), '/', [3 1]);
qkey = 4 * qy + qm / 3;
cnd = 100 * log(sl_col(Q, 'PCNDx') + sl_col(Q, 'PCESVx')); cnd = cnd(rows);
lp = log(sl_col(Q, 'PCECTPI')); lp = lp(rows);
yoy = nan(size(lp)); yoy(5:end) = 100 * (lp(5:end) - lp(1:end-4));
d.C_ndsv = lookup(key, qkey, cnd);
d.YOY_PCE = lookup(key, qkey, yoy);
% ---- SPF mean forecasts of real GDP growth
G = sl_read_csv(fullfile(dat, 'csv', 'spf_mean_rgdp_growth.csv'));
gkey = 4 * sl_col(G, 'YEAR') + sl_col(G, 'QUARTER');
g3 = sl_col(G, 'DRGDP3'); g4 = sl_col(G, 'DRGDP4'); g5 = sl_col(G, 'DRGDP5'); g6 = sl_col(G, 'DRGDP6');
FY = g3 + g4 + g5 + g6;                               % quarters t+1..t+4, built like F(1,4)
nY = nan(size(FY)); nY(2:end) = (g3(2:end) + g4(2:end) + g5(2:end)) - (g4(1:end-1) + g5(1:end-1) + g6(1:end-1));
FYp = nan(size(FY)); FYp(2:end) = FY(1:end-1);        % the same forecast, made one survey round earlier
d.FY = lookup(key, gkey, FY); d.nY = lookup(key, gkey, nY); d.FY_prev = lookup(key, gkey, FYp);
% ---- Greenbook
[bkey, FYgb] = sl_greenbook_gdp(fullfile(dat, 'csv', 'greenbook_grgdp.csv'));
d.FY_gb = lookup(key, bkey, FYgb);
% ---- Cleveland Fed real rates, monthly: the value for the LAST month of each quarter. SPF forecasts,
%      which date the news, are collected in the middle of the quarter's second month, so the third-month
%      rate is observed after the news is out.
d.RR10 = real_rate(fullfile(dat, 'REAINTRATREARAT10Y_monthly.csv'), key);
d.RR1  = real_rate(fullfile(dat, 'REAINTRATREARAT1YE_monthly.csv'), key);
% ---- sample
keep = key >= 4 * 1981 + 4 & key <= 4 * 2019 + 4;
fn = fieldnames(d);
for j = 1:numel(fn), d.(fn{j}) = d.(fn{j})(keep); end
T = numel(d.YEAR);
% ---- fiscal news: F(1,4) cleaned of the level and the revision of the GDP growth forecast
X = [ones(T, 1), d.FY, d.nY];
b = X \ d.F;
d.F_cl = d.F - X * b;
fprintf('cleaning: F(1,4) = %.2f + %.2f x GDP growth forecast %+.2f x its revision + news measure  (R2 = %.2f)\n', ...
    b(1), b(2), b(3), 1 - var(d.F_cl) / var(d.F));
% ---- robustness: cleaning with forecasts made BEFORE the survey round
pre = {'FY_gb', 'F_gb', 'Greenbook GDP growth forecast'; 'FY_prev', 'F_prev', 'previous-round SPF GDP growth forecast'};
for j = 1:size(pre, 1)
    X = [ones(T, 1), d.(pre{j, 1})];
    b = X \ d.F;
    d.(pre{j, 2}) = d.F - X * b;
    fprintf('cleaning (%s): slope %.2f, R2 = %.2f\n', pre{j, 3}, b(2), 1 - var(d.(pre{j, 2})) / var(d.F));
end
% ---- factors
if nfactors > 0
    fac = sl_factors(fullfile(dat, 'FRED-QD.csv'), 9);
    if size(fac, 1) ~= T, error('sl_load_data:fac', 'Factor sample does not match the data sample'); end
    d.FACTORS = fac;
    for j = 1:nfactors, d.(sprintf('PC%d', j)) = fac(:, j); end
end
end

function v = lookup(key, okey, x)
v = nan(size(key));
[tf, loc] = ismember(key, okey);
v(tf) = x(loc(tf));
end

function [yy, mm] = split_date(txt, sep, pos)
% year and month from date strings; pos = [position of the year, position of the month]
n = numel(txt); yy = nan(n, 1); mm = nan(n, 1);
for i = 1:n
    f = regexp(txt{i}, sep, 'split');
    if numel(f) >= 3, yy(i) = str2double(f{pos(1)}); mm(i) = str2double(f{pos(2)}); end
end
end

function v = real_rate(file, key)
R = sl_read_csv(file);
[yy, mm] = split_date(R.text(:, 1), '-', [1 2]);
x = R.num(:, 2);
ok = mod(mm, 3) == 0 & ~isnan(x);
v = lookup(key, 4 * yy(ok) + mm(ok) / 3, x(ok));
end
