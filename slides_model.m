%% slides_model.m  -  Model figures for the slides (monetary-led regime)
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  Draws the three model figures from the response tables in Tables/:
%    model_aggregate.png    aggregate responses to a surprise and to a news shock
%    model_inequality.png   spending, consumption of the two household types, inequality
%    model_real_rate.png    news shock: nominal rate, expected real rate and its running sum
%
%  The tables were recovered from the original model figures, because the simulation code is
%  not in this repository. Replace the CSV files with the simulated responses to redraw the
%  figures exactly.
%
%  Run from the repository root:  >> slides_model
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
cfg = sl_config(root);
tab = fullfile(root, 'Tables');
NAVY = [23 54 93] / 255; ACCENT = [217 83 25] / 255; GREY = [102 112 133] / 255;
SHADE = 1 - 0.10 * (1 - ACCENT);        % light tint for the anticipation period
NEWS_LAG = 4;

%% 1 and 2. Aggregate responses and consumption inequality
specs = { ...
  'model_regimeM_aggregate_responses.csv', 'model_aggregate.png', 2, 4, [17 5.7], ...
     {'Output', 'Consumption', 'Labour', 'Wages', 'Inflation', 'Nominal interest rate', 'Taxes', 'Government borrowing'}, ...
     {'Output', 'Consumption', 'Hours', 'Wages', 'Inflation', 'Nominal interest rate', 'Taxes', 'Government borrowing'}; ...
  'model_regimeM_inequality_responses.csv', 'model_inequality.png', 1, 4, [17 4.4], ...
     {'Government spending', 'Consumption: savers', 'Consumption: hand-to-mouth', 'Consumption inequality'}, ...
     {'Government spending', 'Savers'' consumption', 'Hand-to-mouth consumption', 'Consumption inequality'}};
for s = 1:size(specs, 1)
    T = sl_read_csv(fullfile(tab, specs{s, 1}));
    vname = T.text(:, strcmp(T.names, 'variable'));
    shock = T.text(:, strcmp(T.names, 'shock'));
    per = sl_col(T, 'period'); val = sl_col(T, 'response');
    nr = specs{s, 3}; nc = specs{s, 4}; sz = specs{s, 5}; vars = specs{s, 6}; ttl = specs{s, 7};
    fig = figure('Visible', 'off', 'Color', 'w');
    set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 sz], 'PaperSize', sz);
    ml = 0.045; mr = 0.012; mt = 0.16 / nr + 0.06; mb = 0.13 / nr + 0.04; gx = 0.045; gy = 0.16;
    aw = (1 - ml - mr - (nc - 1) * gx) / nc; ah = (1 - mt - mb - (nr - 1) * gy) / nr;
    for i = 1:numel(vars)
        r = ceil(i / nc); c = i - (r - 1) * nc;
        axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - r * ah - (r - 1) * gy, aw, ah]); %#ok<LAXES>
        is = strcmp(vname, vars{i}) & strcmp(shock, 'surprise');
        in = strcmp(vname, vars{i}) & strcmp(shock, 'news');
        [ps, o] = sort(per(is)); ys = val(is); ys = ys(o);
        [pn, o] = sort(per(in)); yn = val(in); yn = yn(o);
        lo = min([ys; yn; 0]); hi = max([ys; yn; 0]); pad = 0.08 * (hi - lo); lo = lo - pad; hi = hi + pad;
        fill([0 NEWS_LAG NEWS_LAG 0], [lo lo hi hi], SHADE, 'EdgeColor', 'none'); hold on;
        plot([0 19], [0 0], '-', 'Color', GREY, 'LineWidth', 0.8);
        plot(ps, ys, '-', 'Color', NAVY, 'LineWidth', 2.8);
        plot(pn, yn, '--', 'Color', ACCENT, 'LineWidth', 2.8);
        hold off;
        axis([0 19 lo hi]);
        set(gca, 'XTick', [0 4 8 12 16], 'FontName', 'Times', 'FontSize', 14, 'Box', 'off', 'Layer', 'top');
        title(ttl{i}, 'FontName', 'Times', 'FontSize', 16, 'FontWeight', 'bold', 'Color', NAVY);
        if r == nr, xlabel('Quarters', 'FontName', 'Times', 'FontSize', 14); end
    end
    sl_legend([0 1 - 0.55 * mt 1 0.5 * mt], {'Surprise', NAVY, '-', 2.8; 'News', ACCENT, '--', 2.8; ...
        'News announced, spending not yet in place', SHADE, 'patch', 0});
    print(fig, fullfile(cfg.out, specs{s, 2}), '-dpng', '-r200');
    close(fig);
    fprintf('saved %s\n', fullfile(cfg.out, specs{s, 2}));
end

%% 3. News shock: nominal rate, expected real rate and its running sum
T = sl_read_csv(fullfile(tab, 'model_regimeM_real_rate_news.csv'));
per = sl_col(T, 'period'); nom = sl_col(T, 'nominal_rate'); rr = sl_col(T, 'real_rate'); cum = sl_col(T, 'cumulative_real_rate');
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 10 5.6], 'PaperSize', [10 5.6]);
axes('Position', [0.09 0.13 0.88 0.70]);
lo = min([nom; rr; cum]); hi = max([nom; rr; cum]); pad = 0.08 * (hi - lo); lo = lo - pad; hi = hi + pad;
fill([0 NEWS_LAG NEWS_LAG 0], [lo lo hi hi], SHADE, 'EdgeColor', 'none'); hold on;
plot([0 39], [0 0], '-', 'Color', GREY, 'LineWidth', 0.8);
plot(per, nom, '-', 'Color', GREY, 'LineWidth', 2.2);
plot(per, rr, '--', 'Color', ACCENT, 'LineWidth', 2.8);
plot(per, cum, '-', 'Color', NAVY, 'LineWidth', 3.2);
text(29, cum(end) - 0.05, sprintf('sum of expected real rates = %+.2f', cum(end)), ...
    'Color', NAVY, 'FontName', 'Times', 'FontSize', 15, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
hold off;
axis([0 39 lo hi]);
set(gca, 'XTick', 0:8:32, 'YTick', [-0.15 -0.10 -0.05 0 0.05], 'FontName', 'Times', 'FontSize', 15, 'Box', 'off', 'Layer', 'top');
xlabel('Quarters', 'FontName', 'Times', 'FontSize', 15);
sl_legend([0 0.86 1 0.10], {'Nominal rate', GREY, '-', 2.2; 'Real rate expected at announcement', ACCENT, '--', 2.8; ...
    'Its running sum', NAVY, '-', 3.2});
print(fig, fullfile(cfg.out, 'model_real_rate.png'), '-dpng', '-r200');
close(fig);
fprintf('saved %s\n', fullfile(cfg.out, 'model_real_rate.png'));
