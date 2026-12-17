%% checks_real_rate.m  -  Specification checks: the real interest rate after a news shock
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Alternative measures of the real rate in the BVAR of slides_bvar.m (same news variable,
%  identification, prior and sample unless stated). One section per check:
%
%   1. Counterparts of the model's cumulative expected real rate: the short real rate built
%      from the responses of the fed funds rate and inflation, and SPF expected real rates.
%        Tables/real_rate_support.csv, Figures/real_rate_support_*.png
%   2. The Cleveland Fed 10-year real rate with PCE inflation added to the VAR.
%        Figures/real_rate_best_plot.png
%   3. Within-quarter timing of the monthly 10-year real rate (average, second, third month).
%        Tables/real_rate_monthly_timing.csv, Figures/real_rate_monthly_*.png
%   4. Short and long real rates: Cleveland Fed 1-year and 10-year rates, and their model
%      counterparts.  Tables/real_rate_term_structure.csv, Figures/real_rate_term_structure.png
%   5. The real rate as the fed funds rate less inflation.
%        Tables/real_rate_ffr_inflation.csv, Figures/real_rate_ffr_inflation.png
%   6. The model-implied 10-year real rate against the data.  Figures/model_long_rate.png
%
%  Run from the repository root:  >> checks_real_rate
%  Needs no toolbox. Also runs in GNU Octave. Set the environment variable CHECKS_OUT_DIR to
%  write the tables and figures somewhere else, and SLIDES_DRAWS for a quick run.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
cfg = sl_check_config(root);
sl_set_seed(2026);

SD = 'C_SD_LNCONS_SA';
M = sl_check_model(root, 'bvar');
EXTRAS = M.extras;                                     % SUR, x10YBOND, FED_FUNDS, CSCICP03USM665S
swap = @(v) [EXTRAS(1), {v}, EXTRAS(3:4)];             % v in place of the 10-year Treasury rate
out = @(name) fullfile(cfg.out, name);
tab = @(name) fullfile(cfg.tables, name);
r2 = @(x) round(x * 100) / 100;                       % probabilities to two decimals

% ---- data used by several sections
d = sl_rr_fredqd(root, M.d, {'PCE', 'PCECTPI'; 'CPI', 'CPIAUCSL'; 'GDP', 'GDPCTPI'; 'CORE', 'CPILFESL'});
d.INF = d.INF_PCE;
tb = sl_rr_spf(fullfile(root, 'Data', 'csv', 'spf_median_tbill_level.csv'), d);
cp = sl_rr_spf(fullfile(root, 'Data', 'csv', 'spf_median_cpi_level.csv'), d);
d.RR_now = tb.TBILL2 - cp.CPI2;                        % SPF: T-bill rate less CPI inflation, current quarter
d.RR_1y  = (tb.TBILL3 + tb.TBILL4 + tb.TBILL5 + tb.TBILL6) / 4 - (cp.CPI3 + cp.CPI4 + cp.CPI5 + cp.CPI6) / 4;
d.RR_fwd = tb.TBILL6 - cp.CPI6;                        % quarter t+4
d.EPI = (cp.CPI3 + cp.CPI4 + cp.CPI5 + cp.CPI6) / 4;   % SPF expected CPI inflation, next four quarters
d.RR_yoy = d.FED_FUNDS - d.YOY_PCE; d.RR_spf = d.FED_FUNDS - d.EPI;
m10 = sl_rr_monthly(fullfile(root, 'Data', 'REAINTRATREARAT10Y_monthly.csv'), d);
m1  = sl_rr_monthly(fullfile(root, 'Data', 'REAINTRATREARAT1YE_monthly.csv'), d);
d.RR_avg = m10.avg; d.RR_m1 = m10.m1; d.RR_m2 = m10.m2; d.RR_m3 = m10.m3;
d.RR1_avg = m1.avg; d.RR1_m3 = m1.m3;
mod = sl_read_csv(fullfile(root, 'Tables', 'model_regimeM_real_rate_news.csv'));
rmod = [sl_col(mod, 'real_rate'); zeros(40, 1)];       % model short real rate; zero after the last period
mod1 = zeros(1, 17); mod10 = zeros(1, 17);
for h = 1:17, mod1(h) = mean(rmod(h:h+3)); mod10(h) = mean(rmod(h:h+39)); end

%% 1. Counterparts of the model's cumulative expected real rate
%  A. Inside the VAR, with inflation added: the ex-ante short real rate at horizon h is the
%     fed funds response at h less the inflation response at h+1. Rates are annualised, so the
%     running sum is divided by 4 (quarterly units, as in the model).
rows = {};
long = cfg; long.hor = 42;
INFL = {'INF_PCE', 'INF_CPI', 'INF_GDP'};
for j = 1:3
    cols = sl_cols([EXTRAS, INFL(j)], SD);
    news = sl_irfs(d, cols, 'F_cl', long);
    i = sl_get(news, cols, 'FED_FUNDS'); p = sl_get(news, cols, INFL{j});
    r = i(:, 1:41) - p(:, 2:42); cum = cumsum(r, 2) / 4;
    for h = [0 1 2 4 8], rows{end+1} = sl_rr_row('A in-VAR', INFL{j}, sprintf('real rate, quarter %d', h), r(:, h+1)); end %#ok<SAGROW>
    for h = [4 8 16 40], rows{end+1} = sl_rr_row('A in-VAR', INFL{j}, sprintf('running sum to quarter %d', h), cum(:, h+1)); end %#ok<SAGROW>
    for h = [0 2 4], rows{end+1} = sl_rr_row('A in-VAR', INFL{j}, sprintf('fed funds, quarter %d', h), i(:, h+1)); end %#ok<SAGROW>
    for h = [0 2 4], rows{end+1} = sl_rr_row('A in-VAR', INFL{j}, sprintf('inflation, quarter %d', h), p(:, h+1)); end %#ok<SAGROW>
    c = sl_get(news, cols, SD);
    rows{end+1} = sl_rr_row('A in-VAR', INFL{j}, 'inequality, impact', c(:, 1)); %#ok<SAGROW>
    if j == 1
        sl_figure({i(:, 1:41), p(:, 1:41), r, cum}, {'Fed Funds Rate', 'Inflation', 'Short Real Rate', ...
            'Running Sum of the Real Rate'}, out('real_rate_support_invar.png'), 4);
    end
end
%  B. SPF expected real rates, each in place of the 10-year Treasury rate
SPF = {'RR_now', 'SPF real rate, current quarter'; 'RR_1y', 'SPF expected real rate, next 4 quarters'; ...
       'RR_fwd', 'SPF expected real rate, 4 quarters ahead'};
for j = 1:3
    cols = sl_cols(swap(SPF{j, 1}), SD);
    news = sl_irfs(d, cols, 'F_cl', cfg);
    z = sl_get(news, cols, SPF{j, 1}); c = sl_get(news, cols, SD);
    for h = [0 1 2 4 8], rows{end+1} = sl_rr_row('B SPF', SPF{j, 2}, sprintf('quarter %d', h), z(:, h+1)); end %#ok<SAGROW>
    s = sum(z(:, 1:5), 2);
    row = sl_rr_row('B SPF', SPF{j, 2}, 'sum over first year', s); row.lo = NaN; row.hi = NaN;
    rows{end+1} = row; %#ok<SAGROW>
    rows{end+1} = sl_rr_row('B SPF', SPF{j, 2}, 'inequality, impact', c(:, 1)); %#ok<SAGROW>
    sl_figure({sl_get(news, cols, 'FEDGOV'), z, c}, {'Government Spending', 'Expected Real Rate', ...
        'Consumption Inequality'}, out(sprintf('real_rate_support_spf_%s.png', SPF{j, 1})));
end
sl_write_table(tab('real_rate_support.csv'), rows);

%% 2. The Cleveland Fed 10-year real rate (last month of the quarter), with PCE inflation added
dr = sl_subset(d, ~isnan(d.RR10));
SPECS = {'real rate only (current slide)', swap('RR10'); 'real rate + inflation', [swap('RR10'), {'INF'}]};
for j = 1:2
    cols = sl_cols(SPECS{j, 2}, SD);
    news = sl_irfs(dr, cols, 'F_cl', cfg);
    fprintf('%s\n', SPECS{j, 1});
    sl_report('10-year real rate', sl_get(news, cols, 'RR10'));
    sl_report('fed funds', sl_get(news, cols, 'FED_FUNDS'));
    sl_report('consumption', sl_get(news, cols, 'C_ndsv'));
    sl_report('inequality', sl_get(news, cols, SD));
    if j == 2
        sl_report('inflation', sl_get(news, cols, 'INF'));
        sl_figure({sl_get(news, cols, 'FEDGOV'), sl_get(news, cols, 'INF'), sl_get(news, cols, 'RR10'), sl_get(news, cols, SD)}, ...
            {'Government Spending', 'Inflation', '10-Year Real Rate', 'Consumption Inequality'}, out('real_rate_best_plot.png'), 4);
    end
end

%% 3. Within-quarter timing of the monthly 10-year real rate
%  SPF forecasts (which date the news) are collected around the middle of the quarter's second
%  month. PCE inflation is in the VAR; 1982Q1-2019Q4.
dr = sl_subset(d, ~isnan(d.RR_avg));
fprintf('sample %dQ%d to %dQ%d\n', dr.YEAR(1), dr.QUARTER(1), dr.YEAR(end), dr.QUARTER(end));
TIMING = {'RR_avg', 'quarterly average'; 'RR_m2', 'second month (survey month)'; 'RR_m3', 'third month (after the survey)'};
rows = {};
for j = 1:3
    cols = sl_cols([swap(TIMING{j, 1}), {'INF'}], SD);
    [news, sur] = sl_irfs(dr, cols, 'F_cl', cfg);
    z = sl_get(news, cols, TIMING{j, 1}); c = sl_get(news, cols, SD); p = sl_get(news, cols, 'INF');
    r = struct('real_rate', TIMING{j, 2});
    for h = [0 1 2 4 8]
        [s, pp] = sl_rr_band(z(:, h+1)); r.(sprintf('q%d', h)) = s; r.(sprintf('P_q%d', h)) = r2(pp);
    end
    r.P_first_year = r2(mean(sum(z(:, 1:5), 2) > 0));
    r.ineq_q0 = sl_pctile(c(:, 1), 50); r.P_ineq_year1 = r2(mean(sum(c(:, 1:5), 2) > 0));
    r.infl_q0 = sl_pctile(p(:, 1), 50);
    cc = sl_get(news, cols, 'C_ndsv'); r.P_cons_falls_year1 = r2(mean(sum(cc(:, 1:5), 2) < 0));
    ss = sl_get(sur, cols, SD); r.P_surprise_ineq_falls = r2(mean(sum(ss(:, 1:5), 2) < 0));
    rows{end+1} = r; %#ok<SAGROW>
    sl_figure({sl_get(news, cols, 'FEDGOV'), p, z, c}, {'Government Spending', 'Inflation', '10-Year Real Rate', ...
        'Consumption Inequality'}, out(sprintf('real_rate_monthly_%s.png', TIMING{j, 1})), 4);
end
sl_write_table(tab('real_rate_monthly_timing.csv'), rows);

%% 4. Short and long real rates: Cleveland Fed 1-year and 10-year rates
%  Model counterparts: the average of the model's short real rates over the next 4 quarters
%  (1-year) and the next 40 quarters (10-year).
dr = sl_subset(d, ~isnan(d.RR10) & ~isnan(d.RR1_m3));
fprintf('sample %dQ%d to %dQ%d; std of quarterly change: 1-year (last month) %.2f, 1-year (average) %.2f, 10-year %.2f\n', ...
    dr.YEAR(1), dr.QUARTER(1), dr.YEAR(end), dr.QUARTER(end), std(diff(dr.RR1_m3)), std(diff(dr.RR1_avg)), std(diff(dr.RR10)));
fprintf('model-implied 1-year real rate : %s\n', mat2str(round(mod1 * 1e4) / 1e4));
TS = {'1-year (last month) replaces bond yield', {'RR1_m3'}; '1-year (quarterly average) replaces bond yield', {'RR1_avg'}; ...
      '1-year and 10-year (last month) together', {'RR10', 'RR1_m3'}; '1-year and 10-year (1-year averaged)', {'RR10', 'RR1_avg'}};
rows = {}; keep = struct();
for j = 1:4
    rr = TS{j, 2};
    cols = sl_cols([swap(rr{1}), rr(2:end)], SD);
    news = sl_irfs(dr, cols, 'F_cl', cfg);
    c = sl_get(news, cols, SD);
    for k = 1:numel(rr)
        z = sl_get(news, cols, rr{k}); r = struct('spec', TS{j, 1}, 'rate', rr{k});
        for h = [0 1 2 3 4 6 8]
            [s, pp] = sl_rr_band(z(:, h+1)); r.(sprintf('q%d', h)) = s; r.(sprintf('P%d', h)) = r2(pp);
        end
        r.P_ineq_year1 = r2(mean(sum(c(:, 1:5), 2) > 0));
        rows{end+1} = r; %#ok<SAGROW>
        if j == 3, keep.(rr{k}) = z; end
    end
end
sl_write_table(tab('real_rate_term_structure.csv'), rows);
sl_rr_panels({'Model: 1-year real rate', 'model', mod1; 'Model: 10-year real rate', 'model', mod10; ...
              'Data: 1-year real rate', 'data', keep.RR1_m3; 'Data: 10-year real rate', 'data', keep.RR10}, ...
              2, 2, out('real_rate_term_structure.png'));

%% 5. The real rate as the fed funds rate less inflation
%  A. Built from the responses, with inflation added to the VAR (headline PCE, headline CPI, core CPI):
%       realised i_h - pi_h;  ex ante i_h - pi_{h+1};  ex ante one year i_h - mean(pi_{h+1..h+4})
%  B. Built beforehand and entered in place of the 10-year Treasury rate.
rows = {};
long = cfg; long.hor = 22;
NM = {'PCE', 'CPI', 'CORE'};
for j = 1:3
    v = ['INF_' NM{j}];
    cols = sl_cols([EXTRAS, {v}], SD);
    news = sl_irfs(d, cols, 'F_cl', long);
    i = sl_get(news, cols, 'FED_FUNDS'); p = sl_get(news, cols, v);
    real = i(:, 1:17) - p(:, 1:17); ex1 = i(:, 1:17) - p(:, 2:18);
    ex4 = i(:, 1:17) - (p(:, 2:18) + p(:, 3:19) + p(:, 4:20) + p(:, 5:21)) / 4;
    blk = sprintf('A in-VAR, %s', NM{j});
    rows{end+1} = sl_rr_path_row(blk, 'inflation itself', p(:, 1:17)); %#ok<SAGROW>
    rows{end+1} = sl_rr_path_row(blk, 'realised: i - pi', real); %#ok<SAGROW>
    rows{end+1} = sl_rr_path_row(blk, 'ex ante, next quarter', ex1); %#ok<SAGROW>
    rows{end+1} = sl_rr_path_row(blk, 'ex ante, next 4 quarters', ex4); %#ok<SAGROW>
    if j == 1
        panels = {i(:, 1:17), p(:, 1:17), real, ex4};
    end
end
BV = {'RR_yoy', 'fed funds - year-on-year PCE inflation'; 'RR_spf', 'fed funds - SPF expected inflation (1y)'};
for j = 1:2
    dd = sl_subset(d, ~isnan(d.(BV{j, 1})));
    cols = sl_cols(swap(BV{j, 1}), SD);
    news = sl_irfs(dd, cols, 'F_cl', cfg);
    rows{end+1} = sl_rr_path_row('B variable', BV{j, 2}, sl_get(news, cols, BV{j, 1})); %#ok<SAGROW>
end
sl_figure(panels, {'Fed Funds Rate', 'Inflation', 'Fed Funds minus Inflation', 'Fed Funds minus 1-Year Inflation'}, ...
    out('real_rate_ffr_inflation.png'), 4);
sl_write_table(tab('real_rate_ffr_inflation.csv'), rows);

%% 6. The model-implied 10-year real rate against the data
%  The data series averages the short real rates expected over the next ten years, so its model
%  counterpart at horizon h is the average of the model's short real rates from h onwards.
[~, pk] = max(mod10);
fprintf('model short real rate, quarters 0-16: %s\n', mat2str(round(rmod(1:17)' * 1e3) / 1e3));
fprintf('model-implied 10-year real rate     : %s\n', mat2str(round(mod10 * 1e4) / 1e4));
fprintf('peak at quarter %d | ratio impact/peak %.2f\n', pk - 1, mod10(1) / max(mod10));
dr = sl_subset(d, ~isnan(d.RR10));
cols = sl_cols(swap('RR10'), SD);
news = sl_irfs(dr, cols, 'F_cl', cfg);
z = sl_get(news, cols, 'RR10'); md = sl_pctile(z, 50); [~, pk] = max(md);
fprintf('data 10-year real rate (median)     : %s\n', mat2str(round(md * 1e3) / 1e3));
fprintf('data peak at quarter %d | ratio impact/peak %.2f\n', pk - 1, md(1) / max(md));
sl_rr_panels({'Model: short real rate', 'short', rmod(1:17); 'Model: implied 10-year real rate', 'model', mod10; ...
              'Data: 10-year real rate', 'data', z}, 1, 3, out('model_long_rate.png'));
