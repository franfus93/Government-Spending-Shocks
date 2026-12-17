%% build_dataset.m  -  One quarterly data set for the VAR scripts, from the source files in Data/
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Writes Data/dataset.csv, 1980Q1 to the latest quarter in the sources. Every VAR script reads
%  this file (Functions/slides/sl_load_data.m). Rerun it after updating a source file.
%
%  Column                 Content                                                    Source file in Data/
%  GOV_TOTAL              real government consumption and investment, 100 x log     FRED-QD_2026-11.csv (GCEC1)
%  GOV_FEDERAL            real federal consumption and investment, 100 x log of     bea_table_1_1_3_... (line 23)
%                         the quantity index
%  GDP, CONS, C_ndsv      real GDP, consumption, consumption of nondurables and     FRED-QD (GDPC1, PCECC96,
%                         services, 100 x log                                       PCNDx + PCESVx)
%  SUR                    federal net lending (+) or borrowing (-), % of GDP        bea_table_3_2_... (line 49),
%                                                                                   nominal GDP from FRED-QD
%  x10YBOND, FED_FUNDS    10-year Treasury yield, federal funds rate                FRED-QD (GS10, FEDFUNDS)
%  CSCICP03USM665S        OECD consumer confidence (ends 2023Q4, discontinued)      CSCICP03USM665S.csv
%  CONF_data              the column with that name in Data/data.xlsx. It is mis-   csv/data.csv
%                         dated: MONTHLY values for October 1981 to June 1994, one
%                         per quarterly row. Kept only to reproduce the slides.
%  UMCSENT                Michigan consumer sentiment                               FRED-QD (UMCSENTx)
%  YOY_PCE                year-on-year PCE inflation                                FRED-QD (PCECTPI)
%  TB3MS, BAASPREAD       3-month Treasury bill rate; Baa yield less 10-year yield  FRED-QD (TB3MS, BAA10YM)
%  T5YFFM                 5-year Treasury yield less the federal funds rate         FRED-QD (T5YFFM)
%  UNRATE, DEBT           unemployment rate; federal debt, % of GDP                 FRED-QD (UNRATE, GFDEGDQ188S)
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
%  FY_gb                  Greenbook forecast of GDP growth, same horizon (to 2019)  csv/greenbook_grgdp.csv
%  RR10, RR1              Cleveland Fed 10-year and 1-year real rates, last month   REAINTRATREARAT*_monthly.csv
%                         of the quarter
%  SD_s1, P9010_s1,       consumption inequality rebuilt by cex_inequality.m, times   Tables/cex_inequality.csv
%  P9050_s1, P5010_s1,    100 (to 2025Q2), with services counted once: the series
%  GINI_s1                the VAR scripts use
%  ..._cex                the same with the authors' consumption measure, in which
%                         services count twice
%  ..._nodur              without small durables (furniture and household equipment,
%                         entertainment equipment, jewellery)
%  ..._rd                 with the survey-redesign quarters 1996Q1 and 2005Q1 also
%                         replaced by the mean of their neighbours
%                         (the suffixes combine, e.g. SD_s1_nodur_rd, SD_nodur_rd)
%  ..._np                 all households with three months in the quarter, also those not
%                         observed in the previous quarter (in place of _rd)
%  ..._tq                 trimmed to the 1st and 99th percentiles of each quarter
%                         (e.g. SD_s1_np, SD_s1_rd_tq, SD_s1_np_tq)
%  SD_data, P9010_data,   the inequality series of Data/data.xlsx (to 2019Q4)       csv/data.csv
%  P9050_data, P5010_data,
%  GINI_data              (GINI_data is the Gini of LOG consumption times 1000)
%  GINILN_...             the Gini of LOG consumption times 1000, for every series above:      Tables/cex_inequality.csv,
%                         GINILN_s1, GINILN_cex, ..., GINILN_data, GINILN_mm, GINILN_rep       csv/data.csv
%  SD_rep, P9010_rep, ...  the series of Mangiante and Meichtry (those of data.xlsx)    Tables/cex_inequality.csv
%                         reproduced from the household files, to 2025Q2             (columns _mm)
%  SD_mm, P9010_mm, ...   the series of data.xlsx to 2019Q4, continued to 2025Q2 with   csv/data.csv,
%                         the reproduction shifted by the mean gap between the two      Tables/cex_inequality.csv
%                         over 2013Q2-2019Q4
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
lp = log(fq('PCECTPI')); yoy = nan(size(lp)); yoy(7:end) = 100 * (lp(7:end) - lp(3:end-4));
d.YOY_PCE = get(qkey, yoy);
d.TB3MS = get(qkey, fq('TB3MS')); d.BAASPREAD = get(qkey, fq('BAA10YM')); d.T5YFFM = get(qkey, fq('T5YFFM'));
d.UNRATE = get(qkey, fq('UNRATE')); d.DEBT = get(qkey, fq('GFDEGDQ188S'));
d.HOURS = get(qkey, 100 * log(fq('HOANBS'))); d.INV = get(qkey, 100 * log(fq('GPDIC1')));
d.TAX = get(qkey, 100 * log(fq('FGRECPTx'))); d.RWAGE = get(qkey, 100 * log(fq('COMPRNFB')));
qinf = nan(size(lp)); qinf(4:end) = 400 * (lp(4:end) - lp(3:end-1)); d.INFL = get(qkey, qinf);
d.SP500 = get(qkey, 100 * log(fq('S&P 500') ./ fq('PCECTPI'))); d.OIL = get(qkey, 100 * log(fq('OILPRICEx') ./ fq('PCECTPI')));
ngdp = fq('GDPC1') .* fq('GDPCTPI') / 100;                % nominal GDP, billions of dollars at annual rates

% ---- BEA: federal spending (quantity index) and the federal balance
[bk, bl, bv] = sl_bea_table(fullfile(dat, 'bea_table_1_1_3_real_gdp_quantity_indexes.csv'));
d.GOV_FEDERAL = get(bk(:), 100 * log(bv(bl == 23, :))');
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
[gk, gb] = sl_greenbook_gdp(fullfile(dat, 'csv', 'greenbook_grgdp.csv'));
d.FY_gb = get(gk, gb);

% ---- Cleveland Fed real rates: the value for the LAST month of each quarter. SPF forecasts, which
%      date the news, are collected in the middle of the quarter's second month, so the third-month
%      rate is observed after the news is out.
d.RR10 = sl_real_rate(fullfile(dat, 'REAINTRATREARAT10Y_monthly.csv'), key);
d.RR1  = sl_real_rate(fullfile(dat, 'REAINTRATREARAT1YE_monthly.csv'), key);

% ---- consumption inequality: rebuilt series (x 100) and the series of data.xlsx
X = sl_read_csv(fullfile(root, 'Tables', 'cex_inequality.csv'));
xk = 4 * sl_col(X, 'year') + sl_col(X, 'quarter');
O = sl_read_csv(fullfile(dat, 'csv', 'data.csv'));
ok = 4 * sl_col(O, 'YEAR') + sl_col(O, 'QUARTER');
P = {'SD', 'sd_ln_sa', 'C_SD_LNCONS_SA'; 'P9010', 'p9010_ln_sa', 'C_9010_LNCONS_SA'; 'P9050', 'p9050_ln_sa', 'C_9050_LNCONS_SA'; ...
     'P5010', 'p5010_ln_sa', 'C_5010_LNCONS_SA'; 'GINI', 'gini_sa', 'GINI'};
% the eight versions of the rebuilt series: column suffix in the table, suffix in the data set
VERS = {'', '_cex'; '_rd', '_cex_rd'; '_nodur', '_nodur'; '_nodur_rd', '_nodur_rd'; ...
        '_s1', '_s1'; '_s1_rd', '_s1_rd'; '_s1_nodur', '_s1_nodur'; '_s1_nodur_rd', '_s1_nodur_rd'};
% all households instead of those also observed in the previous quarter (_np, in place of _rd),
% and trimming within each quarter (_tq)
NP = VERS(1:2:end, :); for v = 1:size(NP, 1), NP{v, 1} = [NP{v, 1} '_np']; NP{v, 2} = [NP{v, 2} '_np']; end
VERS = [VERS; NP]; TQ = VERS; for v = 1:size(TQ, 1), TQ{v, 1} = [TQ{v, 1} '_tq']; TQ{v, 2} = [TQ{v, 2} '_tq']; end
VERS = [VERS; TQ];
for v = 1:size(VERS, 1)
    for j = 1:size(P, 1), d.([P{j, 1} VERS{v, 2}]) = 100 * get(xk, sl_col(X, strrep(P{j, 2}, '_sa', [VERS{v, 1} '_sa']))); end
end
for j = 1:size(P, 1), d.([P{j, 1} '_data']) = get(ok, sl_col(O, P{j, 3})); end
d.CONF_data = get(ok, sl_col(O, 'CSCICP03USM665S'));

% ---- the series of Mangiante and Meichtry (those of data.xlsx, to 2019Q4)
%      _rep: this project's reproduction of them from the household files (cex_inequality.m,
%            columns _mm), to 2025Q2.
%      _mm:  the series of data.xlsx to 2019Q4, continued with the reproduction, shifted by the
%            mean gap between the two over 2013Q2-2019Q4 so that there is no jump in 2020Q1.
UNIT = [1 1 1 0.01 1];                          % units of the data.xlsx series relative to the rebuilt ones
for j = 1:size(P, 1), d.([P{j, 1} '_rep']) = UNIT(j) * 100 * get(xk, sl_col(X, strrep(P{j, 2}, '_sa', '_mm_sa'))); end
% the Gini of data.xlsx is the Gini of LOG consumption times 1000. It is compared and continued
% with the same measure of the reproduction; GINI_rep is set back to the Gini of consumption below
d.GINI_rep = 1000 * get(xk, sl_col(X, 'gini_ln_mm_sa'));
CHAIN = [4 * 2013 + 2, 4 * 2019 + 4];           % quarters over which the gap is measured
fprintf('series of data.xlsx and their reproduction, 1981Q4-2019Q4; gap over 2013Q2-2019Q4 used to continue them\n');
for j = 1:size(P, 1)
    old = d.([P{j, 1} '_data']); new = d.([P{j, 1} '_rep']);
    both = ~isnan(old) & ~isnan(new); ca = corrcoef(old(both), new(both));
    w = key >= CHAIN(1) & key <= CHAIN(2);
    gap = mean(old(w) - new(w)); res = old(w) - new(w) - gap;
    mm = old; ext = key > CHAIN(2) & ~isnan(new); mm(ext) = new(ext) + gap;
    d.([P{j, 1} '_mm']) = mm;
    fprintf('  %-6s correlation %.3f, mean gap %+.3f | 2013Q2-2019Q4: gap %+.3f (standard deviation %.3f)\n', P{j, 1}, ca(1, 2), mean(old(both) - new(both)), gap, std(res));
end

% ---- the Gini of LOG consumption (times 1000) under its own name, GINILN, for every series:
%      the eight rebuilt versions, the series of data.xlsx (its column GINI is this measure), the
%      same continued after 2019Q4, and the reproduction. GINI_rep becomes the Gini of consumption
%      of the reproduction (times 100), so that GINI_<version> is always the Gini of consumption,
%      except GINI_data and GINI_mm, which keep the content of data.xlsx.
for v = 1:size(VERS, 1), d.(['GINILN' VERS{v, 2}]) = 1000 * get(xk, sl_col(X, ['gini_ln' VERS{v, 1} '_sa'])); end
d.GINILN_data = d.GINI_data; d.GINILN_mm = d.GINI_mm; d.GINILN_rep = d.GINI_rep;
d.GINI_rep = 100 * get(xk, sl_col(X, 'gini_mm_sa'));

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

% ---- compare with the earlier data file on its sample (1981Q4-2019Q4)
fprintf('\ncompared with Data/csv/data.csv, 1981Q4-2019Q4 (correlation, largest gap after removing the mean gap)\n');
CMP = {'GOV_TOTAL', 'FEDGOV'; 'GDP', 'GDP'; 'CONS', 'CONS'; 'SUR', 'SUR'; 'x10YBOND', 'x10YBOND'; 'FED_FUNDS', 'FED_FUNDS'; ...
       'CSCICP03USM665S', 'CSCICP03USM665S'; 'F', 'F'; 'N', 'N'};
for j = 1:size(CMP, 1)
    a = d.(CMP{j, 1}); b = get(ok, sl_col(O, CMP{j, 2})); k = ~isnan(a) & ~isnan(b);
    cc = corrcoef(a(k), b(k)); g = a(k) - b(k);
    fprintf('  %-18s %.6f   %.4f   (mean gap %+.4f)\n', CMP{j, 1}, cc(1, 2), max(abs(g - mean(g))), mean(g));
end
