function d = sl_load_data(root, nfactors, sample, news)
% SL_LOAD_DATA  Data for slides_bvar.m and slides_favar.m, as a struct of column vectors.
%   d = sl_load_data(root, nfactors, sample, news) reads Data/dataset.csv (build_dataset.m) on
%   sample = [first year, quarter; last year, quarter].
%   Every column of the file becomes a field with the same name (see the list in
%   build_dataset.m). Added to them:
%     FEDGOV    total government spending (GOV_TOTAL): the name the VAR code uses
%     CONF      Michigan consumer sentiment (UMCSENT);  CCI  OECD consumer confidence
%     F, N      the SPF spending forecast and its revision: of federal spending with
%               news = 'federal' (default), of total government spending with news = 'total'
%     F3, FY3   the same forecasts summed over the next three quarters only, F(1,3) (federal
%               spending and GDP; NaN with news = 'total'), read from Data/csv
%     F_cl      fiscal news: F(1,4) cleaned of FY and nY (the baseline)
%     F_gb      F(1,4) cleaned of the Greenbook GDP growth forecast (NaN if the sample goes
%               beyond the Greenbook data, which end in 2019Q4)
%     F_prev    F(1,4) cleaned of the previous round's SPF GDP growth forecast
%     PC1..     FRED-QD factors, if nfactors > 0;  FACTORS  the first nine
%   The inequality series are SD, P9010, P9050, P5010, GINI, GINILN, each also with the suffixes
%   _nodur, _np, _tq (cex_inequality.m).
if nargin < 2 || isempty(nfactors), nfactors = 0; end
if nargin < 3 || isempty(sample), sample = [1981 4; 2019 4]; end
if nargin < 4 || isempty(news), news = 'federal'; end
file = fullfile(root, 'Data', 'dataset.csv');
if ~exist(file, 'file'), error('sl_load_data:dataset', 'Data/dataset.csv not found: run build_dataset first'); end
M = sl_read_csv(file);
key = 4 * sl_col(M, 'YEAR') + sl_col(M, 'QUARTER');
k1 = 4 * sample(1, 1) + sample(1, 2); k2 = 4 * sample(2, 1) + sample(2, 2);
keep = key >= k1 & key <= k2;
if sum(keep) ~= k2 - k1 + 1, error('sl_load_data:sample', 'Data/dataset.csv does not cover the whole sample'); end
d = struct();
for j = 1:numel(M.names), v = M.num(:, j); d.(sl_fieldname(M.names{j})) = v(keep); end
d.FEDGOV = d.GOV_TOTAL; d.CONF = d.UMCSENT; d.CCI = d.CSCICP03USM665S;
fprintf('data: Data/dataset.csv, %dQ%d to %dQ%d\n', sample(1, 1), sample(1, 2), sample(2, 1), sample(2, 2));
need = {'FEDGOV', 'GDP', 'C_ndsv', 'F', 'FY', 'nY', 'SD'};
for j = 1:numel(need)
    if any(isnan(d.(need{j})))
        t = find(isnan(d.(need{j})), 1);
        error('sl_load_data:missing', '%s is missing in %dQ%d: choose a shorter SAMPLE (the inequality series end in 2025Q2, the SPF forecasts start in 1981Q3)', ...
            need{j}, d.YEAR(t), d.QUARTER(t));
    end
end
if strcmp(news, 'total')
    d.F = d.F_TOTAL; d.N = d.N_TOTAL;
    fprintf('news variable: SPF forecast of total government spending (federal plus state and local)\n');
elseif ~strcmp(news, 'federal'), error('sl_load_data:news', 'NEWS must be ''federal'' or ''total''');
end
% the forecasts for the next three quarters: the quarters that the revision N covers
kk = 4 * d.YEAR + d.QUARTER;
d.F3 = three_quarters(fullfile(root, 'Data', 'csv', 'spf_mean_rfedgov_growth.csv'), 'DRFEDGOV', kk);
d.FY3 = three_quarters(fullfile(root, 'Data', 'csv', 'spf_mean_rgdp_growth.csv'), 'DRGDP', kk);
if strcmp(news, 'total'), d.F3 = nan(size(d.F3)); end
d = clean_news(d);
if nfactors > 0
    fac = sl_factors(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'), 9, sample);
    d.FACTORS = fac;
    for j = 1:nfactors, d.(sprintf('PC%d', j)) = fac(:, j); end
end
end

function f = three_quarters(file, stem, key)
% sum of the SPF mean growth forecasts for quarters t+1 to t+3
G = sl_read_csv(file);
f = sl_lookup(key, 4 * sl_col(G, 'YEAR') + sl_col(G, 'QUARTER'), sl_col(G, [stem '3']) + sl_col(G, [stem '4']) + sl_col(G, [stem '5']));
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
