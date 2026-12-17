%% checks_cleaning_forecasts.m  -  Specification checks: other ways of cleaning the fiscal news variable
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The baseline news variable is F(1,4), the SPF forecast of federal spending growth over the next
%  four quarters, cleaned of the SPF forecast of GDP growth made in the same survey and of its
%  revision. Each section below replaces that cleaning with another one and reruns the two models
%  of the slides (the BVAR of slides_bvar.m and the FAVAR of slides_favar.m).
%
%    1. SPF nowcast of GDP growth                               Tables/nowcast_purge.csv
%    2. The forecast revision n(1,3) as the news variable       Tables/n_cleaned.csv
%    3. Real-time industrial production before the survey       Tables/ip_purge.csv
%    4. Own lags of F(1,4)                                      Tables/f_own_lags.csv
%    5. Greenbook forecasts of GDP growth                       Tables/greenbook_purge.csv
%    6. Greenbook forecasts of growth, inflation, unemployment  Tables/greenbook_rr_purge.csv
%    7. Business Outlook Survey expectations                    Tables/bos_purge.csv
%
%  Each table has one row per model and cleaning: the first-stage regression, then the summary
%  of the responses described in Functions/slides/sl_check_row.m. For one cleaning per section
%  all responses are also drawn, in Figures/<name>_{bvar,favar}_{news,surprise}.png.
%
%  Run from the repository root:  >> checks_cleaning_forecasts
%  Needs no toolbox. Also runs in GNU Octave. Set the environment variable CHECKS_OUT_DIR to
%  write the tables and figures somewhere else, and SLIDES_DRAWS for a quick run.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
cfg = sl_check_config(root);
sl_set_seed(2028);

SD = 'C_SD_LNCONS_SA';
BASE = 'baseline: SPF GDP forecast + revision (same survey)';
csvdir = fullfile(root, 'Data', 'csv');
MODELS = {sl_check_model(root, 'bvar'), sl_check_model(root, 'favar')};
key = 4 * MODELS{1}.d.YEAR + MODELS{1}.d.QUARTER;         % the two models share the sample
T = numel(key);
tab = @(name) fullfile(cfg.tables, name);

%% 1. SPF nowcast of GDP growth
%  The nowcast (forecast of growth in the current quarter, DRGDP2) mostly reflects data already
%  released, so it is close to predetermined with respect to news about the next four quarters.
S = sl_read_csv(fullfile(csvdir, 'spf_mean_rgdp_growth.csv'));
skey = 4 * sl_col(S, 'YEAR') + sl_col(S, 'QUARTER');
g2 = sl_col(S, 'DRGDP2'); g3 = sl_col(S, 'DRGDP3');
rev = nan(size(g2)); rev(2:end) = g2(2:end) - g3(1:end-1); % same quarter, forecast made a quarter earlier
Y0 = sl_fc_lookup(key, skey, g2); nY0 = sl_fc_lookup(key, skey, rev);
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {'baseline: 4q forecast + revision', [d0.FY, d0.nY]; 'nowcast', Y0; ...
             'nowcast + its revision', [Y0, nY0]; 'nowcast + lagged 4q forecast', [Y0, d0.FY_prev]};
    for s = 1:size(SPECS, 1)
        d = d0; [d.F_x, b, t, r2] = sl_clean(d0.F, SPECS{s, 2});
        r = struct('model', M.name, 'cleaning', SPECS{s, 1}, 'coefs', sl_fc_fmt(b(2:end), '%+.2f'), ...
                   'R2', r2, 'corr_with_baseline', sl_fc_corr(d.F_x, d0.F_cl));
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r); %#ok<SAGROW>
        if s == 2, sl_fc_figures(nw, sr, cols, cfg, ['nowcast_purge_' M.tag]); end
    end
end
sl_write_table(tab('nowcast_purge.csv'), rows);

%% 2. The forecast revision n(1,3) as the news variable, cleaned in the same way as F(1,4)
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {'n, unadjusted', zeros(T, 0); 'n cleaned: GDP forecast + revision', [d0.FY, d0.nY]; ...
             'n cleaned: GDP forecast revision only', d0.nY};
    for s = 1:size(SPECS, 1)
        d = d0; [d.N_x, b, t, r2] = sl_clean(d0.N, SPECS{s, 2});
        r = struct('model', M.name, 'news_variable', SPECS{s, 1}, 'coefs', sl_fc_fmt(b(2:end), '%+.2f'), ...
                   'R2', r2, 'corr_n_FY', sl_fc_corr(d0.N, d0.FY), 'corr_n_nY', sl_fc_corr(d0.N, d0.nY));
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'N_x', cfg, r); %#ok<SAGROW>
        if s == 2, sl_fc_figures(nw, sr, cols, cfg, ['n_cleaned_' M.tag], 'n_t(1,3), cleaned'); end
    end
end
sl_write_table(tab('n_cleaned.csv'), rows);

%% 3. Industrial production growth in the two months before the survey, in real time
%  SPF forecasts for quarter t are collected around the middle of the quarter's second month.
%   first-month vintage (conservative): data through the last month of the previous quarter
%   second-month vintage: data through the first month of the current quarter (released about
%   mid-month, so some forecasters may not have seen it)
P = sl_fc_ip(fullfile(csvdir, 'realtime_ipt.csv'));
v1 = [sl_fc_lookup(key, P.key, P.v1(:, 1)), sl_fc_lookup(key, P.key, P.v1(:, 2)), sl_fc_lookup(key, P.key, P.v1(:, 3))];
v2 = sl_fc_lookup(key, P.key, P.v2(:, 1));
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {'baseline: GDP forecast + revision', [d0.FY, d0.nY]; 'IP, 2 months, first-month vintage', v1(:, 1); ...
             'IP, each month separately, first-month vintage', v1(:, 2:3); 'IP, 2 months, second-month vintage', v2};
    for s = 1:size(SPECS, 1)
        d = d0; [d.F_x, b, t, r2] = sl_clean(d0.F, SPECS{s, 2});
        r = struct('model', M.name, 'cleaning', SPECS{s, 1}, 'coefs', sl_fc_fmt(b(2:end), '%+.2f'), ...
                   'tstats', sl_fc_fmt(t(2:end), '%+.1f'), 'R2', r2, 'corr_with_baseline', sl_fc_corr(d.F_x, d0.F_cl));
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r); %#ok<SAGROW>
        if s == 2, sl_fc_figures(nw, sr, cols, cfg, ['ip_purge_' M.tag]); end
    end
end
sl_write_table(tab('ip_purge.csv'), rows);

%% 4. Residual of F(1,4) on its own lags, computed before the VAR (the first quarters are lost)
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {'baseline (no own lags; GDP forecast + revision)', 0, [d0.FY, d0.nY]; 'raw F(1,4), no cleaning', 0, zeros(T, 0); ...
             'residual of AR(1)', 1, zeros(T, 0); 'residual of AR(4)', 4, zeros(T, 0); ...
             'residual of AR(4) + GDP forecast + revision', 4, [d0.FY, d0.nY]};
    for s = 1:size(SPECS, 1)
        p = SPECS{s, 2}; L = zeros(T, p);
        for l = 1:p, L(:, l) = [nan(l, 1); d0.F(1:end-l)]; end
        keep = (1:T)' > p; d = sl_subset(d0, keep);
        [d.F_x, b, t, r2] = sl_clean(d.F, [L(keep, :), SPECS{s, 3}(keep, :)]);
        e = d.F_x;
        r = struct('model', M.name, 'news_variable', SPECS{s, 1}, 'quarters', numel(e), 'R2', r2, ...
                   'own_lag_coefs', sl_fc_fmt(b(2:p+1), '%+.2f'), 'resid_autocorr', sl_fc_corr(e(2:end), e(1:end-1)), ...
                   'corr_with_n', sl_fc_corr(e, d.N), 'corr_with_GDP_forecast', sl_fc_corr(e, d.FY));
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r); %#ok<SAGROW>
        if s == 4, sl_fc_figures(nw, sr, cols, cfg, ['f_own_lags_' M.tag]); end
    end
end
sl_write_table(tab('f_own_lags.csv'), rows);

%% 5. Fed staff (Greenbook) forecasts of GDP growth made before the SPF round
%  The staff forecast is finished before SPF forecasters answer, so news about federal spending
%  arriving in the survey window cannot have moved it (the logic of Romer and Romer).
%   GB_FY   staff forecast of growth over quarters t+1..t+4, built like the SPF forecast; where
%           the Greenbook does not reach t+4, four times the mean of the available quarters
%   GB_nY   revision of the forecast for t+1..t+3 relative to the Greenbook used for quarter t-1
%   GB_now  staff forecast for the current quarter;  GB_last  growth in t-1 as known to the staff
G = sl_fc_greenbook(fullfile(csvdir, 'greenbook_grgdp.csv'), 'gRGDP');
in = ismember(G.key, key);
fprintf('Greenbook used: %d to %d days before the cutoff (median %.0f); quarters with a missing horizon: %d\n', ...
    min(G.days(in)), max(G.days(in)), median(G.days(in)), sum(any(isnan(G.cur(in, 3:6)), 2)));
GB_FY = sl_fc_lookup(key, G.key, 4 * sl_fc_rowmean(G.cur(:, 3:6)));
GB_nY = sl_fc_lookup(key, G.key, 3 * sl_fc_rowmean(G.cur(:, 3:5) - G.prev(:, 3:5)));
GB_now = sl_fc_lookup(key, G.key, G.cur(:, 2)); GB_last = sl_fc_lookup(key, G.key, G.cur(:, 1));
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {BASE, [d0.FY, d0.nY]; 'Greenbook GDP forecast + revision', [GB_FY, GB_nY]; ...
             'Greenbook GDP forecast', GB_FY; 'Greenbook forecast + nowcast + last quarter', [GB_FY, GB_now, GB_last]};
    for s = 1:size(SPECS, 1)
        d = d0; [d.F_x, b, t, r2] = sl_clean(d0.F, SPECS{s, 2});
        r = struct('model', M.name, 'cleaning', SPECS{s, 1}, 'coefs', sl_fc_fmt(b(2:end), '%+.2f'), ...
                   'tstats', sl_fc_fmt(t(2:end), '%+.1f'), 'R2', r2, 'corr_with_baseline', sl_fc_corr(d.F_x, d0.F_cl));
        [r, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r);
        q = sl_pctile(sl_get(nw, cols, 'C_ndsv'), [16 84]);
        r.cons_q0_lo = q(1, 1); r.cons_q0_hi = q(2, 1);
        rows{end+1} = r; %#ok<SAGROW>
        if s == 2, sl_fc_figures(nw, sr, cols, cfg, ['greenbook_purge_' M.tag]); end
    end
end
sl_write_table(tab('greenbook_purge.csv'), rows);

%% 6. The Romer-Romer set of Greenbook forecasts: GDP growth, GDP-deflator inflation, unemployment
%   GDP, INF    staff forecast summed over quarters t+1..t+4
%   dGDP, dINF  revision of the forecast for t+1..t+3 relative to the Greenbook used for t-1
%   UN          staff forecast of the unemployment rate in the current quarter
%   Full set: growth and inflation forecasts for t-1, t, t+1, t+2, their revisions, and UN
%   (17 terms). The few missing values are replaced by the sample mean of the regressor.
GI = sl_fc_greenbook(fullfile(csvdir, 'greenbook_gpgdp.csv'), 'gPGDP');
GU = sl_fc_greenbook(fullfile(csvdir, 'greenbook_unemp.csv'), 'UNEMP');
lk = @(x) sl_fc_lookup(key, G.key, x);
R.GDP = lk(4 * sl_fc_rowmean(G.cur(:, 3:6)));   R.dGDP = lk(3 * sl_fc_rowmean(G.cur(:, 3:5) - G.prev(:, 3:5)));
R.INF = lk(4 * sl_fc_rowmean(GI.cur(:, 3:6)));  R.dINF = lk(3 * sl_fc_rowmean(GI.cur(:, 3:5) - GI.prev(:, 3:5)));
R.UN = lk(GU.cur(:, 2));
FULL = zeros(T, 0);                                       % levels then revisions, quarters t-1..t+2
for j = 1:4, FULL(:, end+1) = lk(G.cur(:, j)); end        %#ok<SAGROW>
for j = 1:4, FULL(:, end+1) = lk(G.cur(:, j) - G.prev(:, j)); end  %#ok<SAGROW>
for j = 1:4, FULL(:, end+1) = lk(GI.cur(:, j)); end       %#ok<SAGROW>
for j = 1:4, FULL(:, end+1) = lk(GI.cur(:, j) - GI.prev(:, j)); end %#ok<SAGROW>
FULL(:, end+1) = R.UN;
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {BASE, {'FY', 'nY'}, [d0.FY, d0.nY]; ...
             'Greenbook GDP', {'GDP'}, R.GDP; ...
             'Greenbook GDP + unemployment', {'GDP', 'UN'}, [R.GDP, R.UN]; ...
             'Greenbook GDP + inflation + unemployment', {'GDP', 'INF', 'UN'}, [R.GDP, R.INF, R.UN]; ...
             'Greenbook GDP + inflation + unemployment + revisions', {'GDP', 'INF', 'UN', 'dGDP', 'dINF'}, [R.GDP, R.INF, R.UN, R.dGDP, R.dINF]; ...
             'full Romer-Romer set (17 terms)', {}, FULL};
    for s = 1:size(SPECS, 1)
        Z = SPECS{s, 3};
        for j = 1:size(Z, 2), z = Z(:, j); z(isnan(z)) = mean(z(~isnan(z))); Z(:, j) = z; end
        d = d0; [d.F_x, b, t, r2] = sl_clean(d0.F, Z);
        fs = ''; if ~isempty(SPECS{s, 2}), fs = sl_fc_fmt(b(2:end), '', SPECS{s, 2}, t(2:end)); end
        r = struct('model', M.name, 'cleaning', SPECS{s, 1}, 'n_regressors', size(Z, 2), 'first_stage', fs, 'R2', r2);
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r); %#ok<SAGROW>
        if s == 4, sl_fc_figures(nw, sr, cols, cfg, ['greenbook_rr_' M.tag]); end
    end
end
sl_write_table(tab('greenbook_rr_purge.csv'), rows);

%% 7. Philadelphia Fed Business Outlook Survey: manufacturers' expectations six months ahead
%  Survey of the first month of each quarter, published before SPF forecasters answer.
%   GAF future general activity, GAC current general activity, NOF future new orders,
%   NEF future employment
Q = sl_fc_bos(fullfile(root, 'Data', 'bos', 'bos_dif.csv'));
lk = @(x) sl_fc_lookup(key, Q.key, x);
GAF = lk(Q.GAF); GAC = lk(Q.GAC); NOF = lk(Q.NOF); NEF = lk(Q.NEF); dGAF = lk(Q.dGAF);
fprintf('correlation with the SPF GDP forecast: GAF %.2f, GAC %.2f, NOF %.2f, NEF %.2f\n', ...
    sl_fc_corr(GAF, MODELS{1}.d.FY), sl_fc_corr(GAC, MODELS{1}.d.FY), sl_fc_corr(NOF, MODELS{1}.d.FY), sl_fc_corr(NEF, MODELS{1}.d.FY));
rows = {};
for m = 1:2
    M = MODELS{m}; d0 = M.d;
    SPECS = {BASE, {'FY', 'nY'}, [d0.FY, d0.nY]; ...
             'BOS future activity', {'GAF'}, GAF; ...
             'BOS future activity + its 3-month change', {'GAF', 'dGAF'}, [GAF, dGAF]; ...
             'BOS future + current activity', {'GAF', 'GAC'}, [GAF, GAC]; ...
             'BOS future activity, new orders, employment', {'GAF', 'NOF', 'NEF'}, [GAF, NOF, NEF]};
    for s = 1:size(SPECS, 1)
        d = d0; [d.F_x, b, t, r2] = sl_clean(d0.F, SPECS{s, 3});
        r = struct('model', M.name, 'cleaning', SPECS{s, 1}, 'first_stage', sl_fc_fmt(b(2:end), '', SPECS{s, 2}, t(2:end)), 'R2', r2);
        [rows{end+1}, nw, sr, cols] = sl_check_row(M, d, 'F_x', cfg, r); %#ok<SAGROW>
        if s == 2, sl_fc_figures(nw, sr, cols, cfg, ['bos_purge_' M.tag]); end
    end
end
sl_write_table(tab('bos_purge.csv'), rows);
