%% regime_zlb.m  -  Does the response to spending news depend on the monetary regime?
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  At the zero lower bound (2009Q1 to 2015Q4) monetary policy could not lean against spending
%  news. The model then predicts no rise in the real rate and no rise in inequality.
%
%  1. Local projections on the news shock of the slide BVAR and its interaction with a
%     zero-lower-bound indicator:
%        y(t+h) = a + b s(t) + c s(t) Z(t) + d Z(t) + four lags of y + e(t+h)
%     b is the response away from the lower bound, b + c the response at the lower bound.
%     Newey-West standard errors. Also run leaving out 2009Q1, the largest news shock.
%  2. The slide BVAR and FAVAR estimated on the sample that ends in 2008Q4.
%
%  Output: Tables/regime_zlb_lp.csv, Tables/regime_zlb_pre2009.csv, Figures/regime_zlb_lp.png
%
%  Run from the repository root:  >> regime_zlb
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
cfg = sl_check_config(root);
sl_set_seed(2031);
SD = 'C_SD_LNCONS_SA';

%% 1. Local projections with the zero-lower-bound interaction
M = sl_check_model(root, 'bvar'); d = M.d;
cols = sl_cols(M.extras, SD);
[tq, sur, news] = sl_shock_series(d, cols, cfg);
p = cfg.p; T = numel(d.YEAR);
s_news = [nan(p, 1); news]; s_sur = [nan(p, 1); sur];
Z = double(d.YEAR >= 2009 & d.YEAR <= 2015);
is2009q1 = d.YEAR == 2009 & d.QUARTER == 1;
fprintf('zero lower bound: %d quarters; news shock there: mean %+.2f, sd %.2f, largest %+.2f (2009Q1 %+.2f)\n', ...
    sum(Z), mean(s_news(Z == 1)), std(s_news(Z == 1)), max(abs(s_news(Z == 1))), s_news(is2009q1));

OUT = {SD, 'Consumption inequality'; 'C_ndsv', 'Consumption'; 'GDP', 'Real GDP'; 'FEDGOV', 'Government spending'; ...
       'FED_FUNDS', 'Fed funds rate'; 'x10YBOND', 'Bond yield'; 'RR1', '1-year real rate'; 'RR10', '10-year real rate'};
SHOCKS = {'news', s_news; 'surprise', s_sur};
SAMPLES = {'all quarters', true(T, 1); 'without 2009Q1', ~is2009q1};
HS = [0 1 2 4 8]; H = 12;
rows = {}; fig = struct('b', {}, 'z', {}, 'sb', {}, 'sz', {}, 'label', {});
for k = 1:size(SHOCKS, 1)
    for m = 1:size(SAMPLES, 1)
        s = SHOCKS{k, 2}; s(~SAMPLES{m, 2}) = NaN;
        for v = 1:size(OUT, 1)
            y = d.(OUT{v, 1});
            lags = nan(T, p); for l = 1:p, lags(l+1:end, l) = y(1:end-l); end
            X = [ones(T, 1), s, s .* Z, Z, lags];
            R = [0 1 1 0 zeros(1, p)];                 % response at the lower bound: b + c
            bn = zeros(1, H + 1); bz = bn; sn = bn; sz = bn; tc = bn;
            for h = 0:H
                yh = [y(h+1:end); nan(h, 1)];
                [b, se, V] = sl_lp_nw(yh, X, h + 1);
                bn(h+1) = b(2); sn(h+1) = se(2); bz(h+1) = R * b; sz(h+1) = sqrt(R * V * R'); tc(h+1) = b(3) / se(3);
            end
            % average over the first year: dependent variable is the mean of y(t), ..., y(t+4)
            ya = nan(T, 1); for t = 1:T-4, ya(t) = mean(y(t:t+4)); end
            [b, se, V] = sl_lp_nw(ya, X, 5);
            r = struct('shock', SHOCKS{k, 1}, 'sample', SAMPLES{m, 1}, 'outcome', OUT{v, 2});
            r.avg_year1_normal = b(2); r.se_normal = se(2);
            r.avg_year1_zlb = R * b; r.se_zlb = sqrt(R * V * R');
            r.difference = b(3); r.t_difference = b(3) / se(3);
            for j = 1:numel(HS)
                r.(sprintf('normal_q%d', HS(j))) = bn(HS(j)+1); r.(sprintf('zlb_q%d', HS(j))) = bz(HS(j)+1);
                r.(sprintf('t_diff_q%d', HS(j))) = tc(HS(j)+1);
            end
            rows{end+1} = r; %#ok<SAGROW>
            fprintf('%-9s %-15s %-23s first-year average: normal %+.3f (%.3f), lower bound %+.3f (%.3f), t of difference %+.2f\n', ...
                SHOCKS{k, 1}, SAMPLES{m, 1}, OUT{v, 2}, r.avg_year1_normal, r.se_normal, r.avg_year1_zlb, r.se_zlb, r.t_difference);
            if k == 1 && m == 1 && any(strcmp(OUT{v, 1}, {SD, 'C_ndsv', 'FED_FUNDS', 'RR1'}))
                fig(end+1) = struct('b', bn, 'z', bz, 'sb', sn, 'sz', sz, 'label', OUT{v, 2}); %#ok<SAGROW>
            end
        end
    end
end
sl_write_table(fullfile(cfg.tables, 'regime_zlb_lp.csv'), rows);

% figure: news shock, all quarters; response away from and at the lower bound, one-standard-error bands
np = numel(fig); w = 4.6 * np; hgt = 4.6; blue = [0.15 0.30 0.70]; red = [0.80 0.15 0.15];
f = sl_fig_open(w, hgt, 'regime_zlb_lp');
ml = 0.70 / w; mr = 0.15 / w; mt = 0.55 / hgt; gapx = 0.75 / w; mb = 1.05 / hgt;
aw = (1 - ml - mr - (np - 1) * gapx) / np; ah = 1 - mt - mb; h = 0:H;
for i = 1:np
    axes('Position', [ml + (i - 1) * (aw + gapx), mb, aw, ah]); %#ok<LAXES>
    plot(h, fig(i).b, '-', 'Color', blue, 'LineWidth', 2.0); hold on;
    plot(h, fig(i).b - fig(i).sb, ':', 'Color', blue, 'LineWidth', 1.2); plot(h, fig(i).b + fig(i).sb, ':', 'Color', blue, 'LineWidth', 1.2);
    plot(h, fig(i).z, '--', 'Color', red, 'LineWidth', 2.0);
    plot(h, fig(i).z - fig(i).sz, ':', 'Color', red, 'LineWidth', 1.2); plot(h, fig(i).z + fig(i).sz, ':', 'Color', red, 'LineWidth', 1.2);
    plot([0 H], [0 0], 'k-', 'LineWidth', 0.6); hold off;
    xlim([0 H]); set(gca, 'XTick', [0 4 8 12], 'FontName', 'Times', 'FontSize', 16, 'Box', 'on');
    xlabel(fig(i).label, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05, 1 - 0.50 / hgt, 0.90, 0.40 / hgt], ...
    {'Away from the lower bound', blue, '-', 2.0; 'At the lower bound, 2009-2015 (dotted: one standard error)', red, '--', 2.0});
file = fullfile(cfg.out, 'regime_zlb_lp.png');
sl_fig_save(f, file);

%% 2. The slide models on the sample that ends in 2008Q4
rows = {};
for tag = {'bvar', 'favar'}
    M = sl_check_model(root, tag{1});
    SAMP = {'1981Q4-2019Q4', true(numel(M.d.YEAR), 1); '1981Q4-2008Q4', M.d.YEAR <= 2008};
    for m = 1:2
        ds = sl_subset(M.d, SAMP{m, 2});
        r = struct('model', M.name, 'sample', SAMP{m, 1}, 'quarters', numel(ds.YEAR));
        rows{end+1} = sl_check_row(M, ds, 'F_cl', cfg, r); %#ok<SAGROW>
    end
end
sl_write_table(fullfile(cfg.tables, 'regime_zlb_pre2009.csv'), rows);
