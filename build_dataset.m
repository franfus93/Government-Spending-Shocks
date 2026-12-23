%% build_dataset.m  -  One quarterly data set for the VAR scripts, from the source files in Data/
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Writes Data/dataset.csv, 1980Q1 to the latest quarter in the sources. slides_bvar.m and slides_favar.m read
%  this file (Functions/slides/sl_load_data.m). Rerun it after updating a source file.
%
%  Column                 Content                                                    Source file in Data/
%  GOV_TOTAL              real government consumption and investment, 100 x log     FRED-QD_2026-11.csv (GCEC1)
%  GOV_FEDERAL            real federal consumption and investment, 100 x log of     bea_table_1_1_3_... (line 23)
%                         the quantity index
%  GOV_DEFENCE,           the same for federal defence, federal non-defence and     bea_table_1_1_3_... (lines 24,
%  GOV_NONDEFENCE, GOV_SL state and local consumption and investment                25 and 26)
%  GDP, CONS, C_ndsv      real GDP, consumption, consumption of nondurables and     FRED-QD (GDPC1, PCECC96,
%                         services, 100 x log                                       PCNDx + PCESVx)
%  SUR                    federal net lending (+) or borrowing (-), % of GDP        bea_table_3_2_... (line 49),
%                                                                                   nominal GDP from FRED-QD
%  x10YBOND, FED_FUNDS    10-year Treasury yield, federal funds rate                FRED-QD (GS10, FEDFUNDS)
%  CSCICP03USM665S        OECD consumer confidence (ends 2023Q4, discontinued)      CSCICP03USM665S.csv
%  UMCSENT                Michigan consumer sentiment                               FRED-QD (UMCSENTx)
%  TB3MS, BAASPREAD       3-month Treasury bill rate; Baa yield less 10-year yield  FRED-QD (TB3MS, BAA10YM)
%  T5YFFM                 5-year Treasury yield less the federal funds rate         FRED-QD (T5YFFM)
%  UNRATE, DEBT           unemployment rate; federal debt, % of GDP                 FRED-QD (UNRATE, GFDEGDQ188S)
%  GS1, VIX               1-year Treasury yield; VIX                                FRED-QD (GS1, VIXCLSx)
%  RR10                   Cleveland Fed 10-year real interest rate, last month of   REAINTRATREARAT10Y_monthly.csv
%                         the quarter (from 1982Q1)                                 (FRED: REAINTRATREARAT10Y)
%  HOURS, INV, TAX,       hours worked, investment, real federal receipts, real    FRED-QD (HOANBS, GPDIC1,
%  RWAGE                  compensation per hour, 100 x log                          FGRECPTx, COMPRNFB)
%  INFL                   quarterly PCE inflation, annualised                       FRED-QD (PCECTPI)
%  SP500, OIL             S&P 500 and oil price over the PCE deflator, 100 x log    FRED-QD (S&P 500, OILPRICEx)
%  F, N                   SPF mean forecast of federal spending growth over the     csv/spf_mean_rfedgov_growth.csv
%                         next four quarters, and its revision
%  F_TOTAL, N_TOTAL       the same for total government spending: growth of the     csv/spf_mean_rfedgov_level.csv,
%                         sum of the SPF mean level forecasts of federal and of     csv/spf_mean_rslgov_level.csv
%                         state and local spending
%  FY, nY, FY_prev        the same for real GDP growth; FY_prev is FY of the        csv/spf_mean_rgdp_growth.csv
%                         previous survey round
%  FY_gb, nY_gb           Greenbook forecast of GDP growth, same horizon, and its   csv/greenbook_grgdp.csv
%                         revision (to 2019)
%  F_GB                   Greenbook forecast of federal spending growth over the    csv/greenbook_grgovf.csv
%                         next four quarters (to 2019)
%  SD, P9010, P9050,      consumption inequality built by cex_inequality.m, times 100      Tables/cex_inequality.csv
%  P5010, GINI            (to 2025Q2): standard deviation of log consumption, 90-10, 90-50
%                         and 50-10 gaps of log consumption, Gini of consumption.
%  GINILN                 Gini of log consumption, times 1000
%  ..._nodur              the same without small durables (furniture and household
%                         equipment, entertainment equipment, jewellery)
%  ..._np                 with all the households that have three months in the quarter,
%                         also those not observed in the previous quarter
%  ..._tq                 with consumption trimmed to the 1st and 99th percentiles of each
%                         quarter (the suffixes combine: SD_nodur_np_tq)
%
%  Run from the repository root:  >> build_dataset
%  Needs no toolbox. Also runs in GNU Octave.

clear;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
dat = fullfile(root, 'Data');
FIRST = 4 * 1980 + 1;

% ---- FRED-QD (current vintage): sets the time span
Q = sl_read_csv(fullfile(dat, 'FRED-QD_2026-11.csv'));
qkey = nan(size(Q.num, 1), 1);
for i = 3:size(Q.num, 1)                                  % rows 1-2 are "factors" and "transform"
    f = regexp(Q.text{i, 1}, '/', 'split');
    if numel(f) == 3, qkey(i) = 4 * str2double(f{3}) + str2double(f{1}) / 3; end
end
fq = @(name) sl_col(Q, name);
key = (FIRST:max(qkey(~isnan(fq('GDPC1')))))';
get = @(okey, x) sl_lookup(key, okey, x);
d = struct();
d.YEAR = floor((key - 1) / 4); d.QUARTER = key - 4 * d.YEAR;
d.GOV_TOTAL = get(qkey, 100 * log(fq('GCEC1')));
d.GDP = get(qkey, 100 * log(fq('GDPC1')));
d.CONS = get(qkey, 100 * log(fq('PCECC96')));
d.C_ndsv = get(qkey, 100 * log(fq('PCNDx') + fq('PCESVx')));
d.x10YBOND = get(qkey, fq('GS10'));
d.FED_FUNDS = get(qkey, fq('FEDFUNDS'));
d.UMCSENT = get(qkey, fq('UMCSENTx'));
lp = log(fq('PCECTPI'));
d.TB3MS = get(qkey, fq('TB3MS')); d.BAASPREAD = get(qkey, fq('BAA10YM')); d.T5YFFM = get(qkey, fq('T5YFFM'));
d.UNRATE = get(qkey, fq('UNRATE')); d.DEBT = get(qkey, fq('GFDEGDQ188S'));
d.GS1 = get(qkey, fq('GS1')); d.VIX = get(qkey, fq('VIXCLSx'));
% Cleveland Fed 10-year real rate: the value for the last month of each quarter. The SPF forecasts,
% which date the news, are collected in the middle of the second month, so the third-month rate
% is observed after the news is out. Starts in 1982Q1.
d.RR10 = sl_real_rate(fullfile(dat, 'REAINTRATREARAT10Y_monthly.csv'), key);
d.HOURS = get(qkey, 100 * log(fq('HOANBS'))); d.INV = get(qkey, 100 * log(fq('GPDIC1')));
d.TAX = get(qkey, 100 * log(fq('FGRECPTx'))); d.RWAGE = get(qkey, 100 * log(fq('COMPRNFB')));
qinf = nan(size(lp)); qinf(4:end) = 400 * (lp(4:end) - lp(3:end-1)); d.INFL = get(qkey, qinf);
d.SP500 = get(qkey, 100 * log(fq('S&P 500') ./ fq('PCECTPI'))); d.OIL = get(qkey, 100 * log(fq('OILPRICEx') ./ fq('PCECTPI')));
ngdp = fq('GDPC1') .* fq('GDPCTPI') / 100;                % nominal GDP, billions of dollars at annual rates

% ---- BEA: federal spending (quantity index) and the federal balance
[bk, bl, bv] = sl_bea_table(fullfile(dat, 'bea_table_1_1_3_real_gdp_quantity_indexes.csv'));
d.GOV_FEDERAL = get(bk(:), 100 * log(bv(bl == 23, :))');
d.GOV_DEFENCE = get(bk(:), 100 * log(bv(bl == 24, :))');
d.GOV_NONDEFENCE = get(bk(:), 100 * log(bv(bl == 25, :))');
d.GOV_SL = get(bk(:), 100 * log(bv(bl == 26, :))');
[bk, bl, bv] = sl_bea_table(fullfile(dat, 'bea_table_3_2_federal_government_accounts.csv'));
d.SUR = 100 * get(bk(:), bv(bl == 49, :)') ./ get(qkey, ngdp);

% ---- OECD consumer confidence (quarterly file)
C = sl_read_csv(fullfile(dat, 'CSCICP03USM665S.csv'));
ck = nan(size(C.num, 1), 1);
for i = 1:size(C.num, 1)
    f = regexp(C.text{i, 1}, '-', 'split');
    if numel(f) == 3, ck(i) = 4 * str2double(f{1}) + (str2double(f{2}) + 2) / 3; end
end
d.CSCICP03USM665S = get(ck, C.num(:, 2));

% ---- SPF mean forecasts: federal spending growth and GDP growth over quarters t+1..t+4
[d.F, d.N] = sl_spf_sums(fullfile(dat, 'csv', 'spf_mean_rfedgov_growth.csv'), 'DRFEDGOV', key);
% total government spending: the SPF asks for federal and for state and local spending separately.
% The forecast of the total is the growth of the sum of the two mean level forecasts (annualised
% quarterly growth, as the SPF computes its growth forecasts). Chained-dollar levels are not exactly
% additive, so this is an approximation.
LF = sl_read_csv(fullfile(dat, 'csv', 'spf_mean_rfedgov_level.csv')); LS = sl_read_csv(fullfile(dat, 'csv', 'spf_mean_rslgov_level.csv'));
lk = 4 * sl_col(LF, 'YEAR') + sl_col(LF, 'QUARTER');
if ~isequal(lk, 4 * sl_col(LS, 'YEAR') + sl_col(LS, 'QUARTER')), error('build_dataset:spf', 'The two SPF level files do not have the same dates'); end
gt = nan(numel(lk), 6);                                   % column h: growth in the quarter of horizon h (2 = current quarter)
for h = 2:6
    tot1 = sl_col(LF, sprintf('RFEDGOV%d', h)) + sl_col(LS, sprintf('RSLGOV%d', h));
    tot0 = sl_col(LF, sprintf('RFEDGOV%d', h - 1)) + sl_col(LS, sprintf('RSLGOV%d', h - 1));
    gt(:, h) = 100 * ((tot1 ./ tot0).^4 - 1);
end
ft = sum(gt(:, 3:6), 2);
nt = nan(size(ft)); nt(2:end) = sum(gt(2:end, 3:5), 2) - sum(gt(1:end-1, 4:6), 2);
d.F_TOTAL = get(lk, ft); d.N_TOTAL = get(lk, nt);
[d.FY, d.nY, d.FY_prev] = sl_spf_sums(fullfile(dat, 'csv', 'spf_mean_rgdp_growth.csv'), 'DRGDP', key);

% ---- Greenbook forecast of GDP growth
[gk, gb, gr] = sl_greenbook_gdp(fullfile(dat, 'csv', 'greenbook_grgdp.csv'));
d.FY_gb = get(gk, gb); d.nY_gb = get(gk, gr);
% ---- Greenbook forecast of federal spending growth: the news variable of the Fed staff
[gk, gb] = sl_greenbook_gdp(fullfile(dat, 'csv', 'greenbook_grgovf.csv'), 'gRGOVF');
d.F_GB = get(gk, gb);

% ---- consumption inequality (cex_inequality.m): every version, under the suffix of the table
X = sl_read_csv(fullfile(root, 'Tables', 'cex_inequality.csv'));
xk = 4 * sl_col(X, 'year') + sl_col(X, 'quarter');
P = {'SD', 'sd_ln', 100; 'P9010', 'p9010_ln', 100; 'P9050', 'p9050_ln', 100; 'P5010', 'p5010_ln', 100; 'GINI', 'gini', 100; 'GINILN', 'gini_ln', 1000};
VERS = {''; '_nodur'; '_np'; '_nodur_np'; '_tq'; '_nodur_tq'; '_np_tq'; '_nodur_np_tq'};
for v = 1:numel(VERS)
    for j = 1:size(P, 1), d.([P{j, 1} VERS{v}]) = P{j, 3} * get(xk, sl_col(X, [P{j, 2} VERS{v} '_sa'])); end
end

% ---- write, and report the span of each series
names = fieldnames(d); T = numel(key);
out = fullfile(dat, 'dataset.csv');
fid = fopen(out, 'w'); fprintf(fid, '%s\n', strjoin(names', ','));
for t = 1:T
    c = cell(1, numel(names));
    for j = 1:numel(names)
        v = d.(names{j})(t);
        if isnan(v), c{j} = ''; else, c{j} = sprintf('%.10g', v); end
    end
    fprintf(fid, '%s\n', strjoin(c, ','));
end
fclose(fid);
fprintf('written: %s (%d quarters)\n', out, T);
for j = 3:numel(names)
    k = find(~isnan(d.(names{j})));
    fprintf('  %-18s %dQ%d to %dQ%d\n', names{j}, d.YEAR(k(1)), d.QUARTER(k(1)), d.YEAR(k(end)), d.QUARTER(k(end)));
end
