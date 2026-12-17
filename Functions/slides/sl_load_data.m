function d = sl_load_data(root, nfactors, sample, news)
% SL_LOAD_DATA  Data for the VAR scripts, as a struct of column vectors.
%
%   d = sl_load_data(root, nfactors)          the data set of the slides: Data/data.xlsx (CSV
%       copy) and the 2019 vintage of FRED-QD, 1981Q4-2019Q4. With INEQUALITY = 'cex' the
%       inequality series are replaced by the rebuilt ones.
%   d = sl_load_data(root, nfactors, sample)  with INEQUALITY = 'cex': Data/dataset.csv
%       (build_dataset.m) on sample = [first year, quarter; last year, quarter]. Current
%       data vintage, Michigan sentiment as the confidence variable, rebuilt inequality
%       series. With INEQUALITY = 'data' the sample is ignored and the first form is used.
%
%   news (optional, with sample): 'federal' (default) or 'total', the SPF spending forecast
%   behind the news variable. With 'total', F and N are the forecasts for total government
%   spending (federal plus state and local) and F_cl is cleaned from them.
%   The default inequality series count services once. With the third argument the struct
%   also has every version as <measure>_<S1 or S2>[_NODUR][_RD], e.g. SD_S2 (the authors'
%   measure, services twice), SD_S1_NODUR_RD, the series of the slides (Data/data.xlsx, to
%   2019Q4) as <measure>_DATA, e.g. SD_DATA, the same continued to 2025Q2 as <measure>_MM, and
%   their reproduction from the household files as <measure>_REP.
%   With the third argument the struct also has GOV_FEDERAL (federal spending), CCI (OECD
%   consumer confidence, to 2023Q4) and the other variables listed in slides_bvar.m.
%   Fields: FEDGOV (total government spending), GDP, C_ndsv, SUR, x10YBOND, FED_FUNDS, CONF,
%   the inequality series (C_SD_LNCONS_SA, C_9010_LNCONS_SA, GINI), and
%         FY, nY   SPF mean forecast of GDP growth over the next four quarters, and its revision
%         F_cl     fiscal news: F(1,4) cleaned of FY and nY (the baseline)
%         F_gb     F(1,4) cleaned of the Greenbook GDP growth forecast (robustness; NaN if the
%                  sample goes beyond the Greenbook data)
%         F_prev   F(1,4) cleaned of the previous round's SPF GDP growth forecast (robustness)
%         RR10,RR1 Cleveland Fed 10-year and 1-year real rates, last month of each quarter
%         YOY_PCE  year-on-year PCE inflation
%         PC1..    FRED-QD factors, if nfactors > 0;  FACTORS  the first nine
%   The inequality series are those chosen with INEQUALITY in the calling script.
if nargin < 2, nfactors = 0; end
if nargin > 2 && ~isempty(sample) && strcmp(sl_inequality_source(), 'cex')
    if nargin < 4 || isempty(news), news = 'federal'; end
    d = load_dataset(root, nfactors, sample, news);
    return;
end
dat = fullfile(root, 'Data');
% ---- main data set
M = sl_read_csv(fullfile(dat, 'csv', 'data.csv'));
d = struct();
for j = 1:numel(M.names), d.(sl_fieldname(M.names{j})) = M.num(:, j); end   % e.g. RAMEY.1 -> RAMEY_1
key = 4 * d.YEAR + d.QUARTER;
d.CONF = d.CSCICP03USM665S;                             % the confidence series of data.xlsx
% ---- inequality series: those of data.csv, or the ones rebuilt by cex_inequality.m
if strcmp(sl_inequality_source(), 'cex')
    X = sl_read_csv(fullfile(root, 'Tables', 'cex_inequality.csv'));
    xkey = 4 * sl_col(X, 'year') + sl_col(X, 'quarter');
    PAIRS = {'C_SD_LNCONS_SA', 'sd_ln_s1_sa'; 'C_9010_LNCONS_SA', 'p9010_ln_s1_sa'; 'C_9050_LNCONS_SA', 'p9050_ln_s1_sa'; ...
             'C_5010_LNCONS_SA', 'p5010_ln_s1_sa'; 'GINI', 'gini_s1_sa'};   % services counted once
    for j = 1:size(PAIRS, 1), d.(PAIRS{j, 1}) = 100 * lookup(key, xkey, sl_col(X, PAIRS{j, 2})); end
    fprintf('inequality series: rebuilt from the Consumer Expenditure Survey, services counted once (Tables/cex_inequality.csv)\n');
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
d = clean_news(d);
% ---- factors
if nfactors > 0
    fac = sl_factors(fullfile(dat, 'FRED-QD.csv'), 9);
    if size(fac, 1) ~= T, error('sl_load_data:fac', 'Factor sample does not match the data sample'); end
    d.FACTORS = fac;
    for j = 1:nfactors, d.(sprintf('PC%d', j)) = fac(:, j); end
end
end

function d = clean_news(d)
% fiscal news: F(1,4) cleaned of the level and the revision of the GDP growth forecast, and
% the two robustness versions cleaned with forecasts made BEFORE the survey round
T = numel(d.YEAR);
X = [ones(T, 1), d.FY, d.nY];
b = X \ d.F;
d.F_cl = d.F - X * b;
fprintf('cleaning: F(1,4) = %.2f + %.2f x GDP growth forecast %+.2f x its revision + news measure  (R2 = %.2f)\n', ...
    b(1), b(2), b(3), 1 - var(d.F_cl) / var(d.F));
pre = {'FY_gb', 'F_gb', 'Greenbook GDP growth forecast'; 'FY_prev', 'F_prev', 'previous-round SPF GDP growth forecast'};
for j = 1:size(pre, 1)
    if any(isnan(d.(pre{j, 1})))
        d.(pre{j, 2}) = nan(T, 1);
        continue;
    end
    X = [ones(T, 1), d.(pre{j, 1})];
    b = X \ d.F;
    d.(pre{j, 2}) = d.F - X * b;
end
end

function d = load_dataset(root, nfactors, sample, news)
% the data set built by build_dataset.m, on the requested sample
file = fullfile(root, 'Data', 'dataset.csv');
if ~exist(file, 'file'), error('sl_load_data:dataset', 'Data/dataset.csv not found: run build_dataset first'); end
M = sl_read_csv(file);
g = @(n) sl_col(M, n);
key = 4 * g('YEAR') + g('QUARTER');
k1 = 4 * sample(1, 1) + sample(1, 2); k2 = 4 * sample(2, 1) + sample(2, 2);
keep = key >= k1 & key <= k2;
if sum(keep) ~= k2 - k1 + 1, error('sl_load_data:sample', 'Data/dataset.csv does not cover the whole sample'); end
MAP = {'YEAR', 'YEAR'; 'QUARTER', 'QUARTER'; 'FEDGOV', 'GOV_TOTAL'; 'GOV_FEDERAL', 'GOV_FEDERAL'; 'GDP', 'GDP'; 'CONS', 'CONS'; ...
       'C_ndsv', 'C_ndsv'; 'SUR', 'SUR'; 'x10YBOND', 'x10YBOND'; 'FED_FUNDS', 'FED_FUNDS'; 'CONF', 'UMCSENT'; 'YOY_PCE', 'YOY_PCE'; ...
       'F', 'F'; 'N', 'N'; 'F_TOTAL', 'F_TOTAL'; 'N_TOTAL', 'N_TOTAL'; 'FY', 'FY'; 'nY', 'nY'; 'FY_prev', 'FY_prev'; 'FY_gb', 'FY_gb'; 'RR10', 'RR10'; 'RR1', 'RR1'; ...
       'CCI', 'CSCICP03USM665S'; 'UMCSENT', 'UMCSENT'; 'TB3MS', 'TB3MS'; 'BAASPREAD', 'BAASPREAD'; 'T5YFFM', 'T5YFFM'; 'UNRATE', 'UNRATE'; 'DEBT', 'DEBT'; ...
       'HOURS', 'HOURS'; 'INV', 'INV'; 'TAX', 'TAX'; 'RWAGE', 'RWAGE'; 'INFL', 'INFL'; 'SP500', 'SP500'; 'OIL', 'OIL'; ...
       'C_SD_LNCONS_SA', 'SD_s1'; 'C_9010_LNCONS_SA', 'P9010_s1'; 'C_9050_LNCONS_SA', 'P9050_s1'; ...
       'C_5010_LNCONS_SA', 'P5010_s1'; 'GINI', 'GINI_s1'; 'GINILN', 'GINILN_s1'};
d = struct();
for j = 1:size(MAP, 1), v = g(MAP{j, 2}); d.(MAP{j, 1}) = v(keep); end
% every version of the inequality series, under the names <measure>_<S1 or S2>[_NODUR][_RD]:
% S1 services counted once (the default above), S2 twice (the authors' measure); NODUR without
% small durables; RD with the 1996Q1 and 2005Q1 survey-redesign quarters interpolated
MEAS = {'SD', 'P9010', 'P9050', 'P5010', 'GINI', 'GINILN'};   % GINI: Gini of consumption; GINILN: Gini of log consumption
VERS = {'_S2', '_cex'; '_S2_RD', '_cex_rd'; '_S2_NODUR', '_nodur'; '_S2_NODUR_RD', '_nodur_rd'; ...
        '_S1', '_s1'; '_S1_RD', '_s1_rd'; '_S1_NODUR', '_s1_nodur'; '_S1_NODUR_RD', '_s1_nodur_rd'};
% NP: all households, not only those also observed in the previous quarter (in place of RD);
% TQ: trimmed within each quarter. E.g. SD_S1_NP, SD_S1_RD_TQ, SD_S1_NODUR_NP_TQ.
NP = VERS(1:2:end, :); for j = 1:size(NP, 1), NP{j, 1} = [NP{j, 1} '_NP']; NP{j, 2} = [NP{j, 2} '_np']; end
VERS = [VERS; NP]; TQ = VERS; for j = 1:size(TQ, 1), TQ{j, 1} = [TQ{j, 1} '_TQ']; TQ{j, 2} = [TQ{j, 2} '_tq']; end
VERS = [VERS; TQ];
for m = 1:numel(MEAS)
    for j = 1:size(VERS, 1), v = g([MEAS{m} VERS{j, 2}]); d.([MEAS{m} VERS{j, 1}]) = v(keep); end
end
% the inequality series of the slides (Data/data.xlsx, to 2019Q4), under the names <measure>_DATA
for m = 1:numel(MEAS), v = g([MEAS{m} '_data']); d.([MEAS{m} '_DATA']) = v(keep); end
% the same series continued after 2019Q4 (build_dataset.m), as <measure>_MM, and this project's
% reproduction of them from the household files, as <measure>_REP
for m = 1:numel(MEAS), v = g([MEAS{m} '_mm']); d.([MEAS{m} '_MM']) = v(keep); end
for m = 1:numel(MEAS), v = g([MEAS{m} '_rep']); d.([MEAS{m} '_REP']) = v(keep); end
fprintf('data: Data/dataset.csv, %dQ%d to %dQ%d; inequality rebuilt from the Consumer Expenditure Survey (services counted once); confidence: Michigan sentiment\n', ...
    sample(1, 1), sample(1, 2), sample(2, 1), sample(2, 2));
need = {'FEDGOV', 'GDP', 'C_ndsv', 'SUR', 'x10YBOND', 'FED_FUNDS', 'CONF', 'F', 'FY', 'nY', 'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'GINI'};
for j = 1:numel(need)
    if any(isnan(d.(need{j})))
        t = find(isnan(d.(need{j})), 1); 
        error('sl_load_data:missing', '%s is missing in %dQ%d: choose a shorter SAMPLE (the inequality series end in 2025Q2, the SPF forecasts start in 1981Q3)', ...
            need{j}, d.YEAR(t), d.QUARTER(t));
    end
end
d.F_FEDERAL = d.F; d.N_FEDERAL = d.N;
if strcmp(news, 'total')
    d.F = d.F_TOTAL; d.N = d.N_TOTAL;
    fprintf('news variable: SPF forecast of total government spending (federal plus state and local)\n');
elseif ~strcmp(news, 'federal'), error('sl_load_data:news', 'NEWS must be ''federal'' or ''total''');
end
d = clean_news(d);
if nfactors > 0
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'), 9, sample);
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
