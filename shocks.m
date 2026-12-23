%% shocks.m  -  The two identified shocks over time, and the main fiscal episodes
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  Recovers the news shock and the surprise shock from the model of slides_bvar.m and draws
%  them over the sample, with the main episodes marked by a number.
%
%  The shocks are computed at the posterior mean of the VAR: the residuals of the model are
%  multiplied by the inverse of the Cholesky factor of their covariance matrix, so that each
%  shock has unit variance. The surprise shock is the first one (government spending is
%  ordered first), the news shock the second.
%
%  The episodes are listed in the settings: add, remove or rename them there. The script
%  prints the size of the shock in each of them and the largest shocks of the sample, so that
%  the list can be checked against the data, and the standard deviation of each shock before
%  and from 1990 (the news shock is more volatile in the 1980s).
%
%  Output: Figures/shocks.png (news shock above, in blue; surprise shock below, in red).
%
%  Run from the repository root:  >> shocks
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
%  The baseline: keep these equal to the settings of slides_bvar.m
o.SAMPLE = [1981 4; 2019 4];
o.MEASURE = 'sd';
o.SMALL_DURABLES = false;
o.PREVIOUS_QUARTER = true;
o.TRIMMING = 'pooled';
o.SPENDING = 'total';
o.NEWS = 'federal';
o.NEWS_MEASURE = 'cleaned';
o.EXTRAS = {'GS1', 'VIX'};
o.PRIOR = 'minnesota';
o.TIGHTNESS = 0.5;
o.LAGS = 4;
o.TREND = false;

%  The episodes: year, quarter, description. They are numbered in this order in the figure.
%  Only the news shock has episodes: a surprise shock is the part of spending in the quarter
%  that was not predicted, which mostly reflects the timing of outlays and not dated events.
%  To mark episodes for the surprise shock too, list them in SURPRISE_EPISODES in the same way.
NEWS_EPISODES = { ...
    1983 1 'Defence build-up: budget for fiscal year 1984 and Strategic Defense Initiative'; ...
    1986 1 'Emergency Deficit Control Act (Gramm-Rudman-Hollings)'; ...
    1989 4 'Fall of the Berlin Wall'; ...
    2001 4 'September 11 attacks and war in Afghanistan'; ...
    2008 4 'Obama stimulus package (American Recovery and Reinvestment Act)'};
SURPRISE_EPISODES = cell(0, 3);
%% ---------------------------------------------------------------------------

[d, cfg, extras] = sl_setup(root, o, 0);
cols = sl_cols(extras, 'INEQ');
y = sl_matrix(d, cols); p = cfg.p;
w = sl_covid_w(d, y, cfg);
[B, ~, ~, ~, X, Y] = sl_posterior(y, p, cfg.lam, w, cfg.trend, cfg.prior);
U = Y - X * B;                                          % residuals at the posterior mean
L = chol(U' * U / size(U, 1), 'lower');
E = (L \ U')';                                          % orthogonal shocks with unit variance
sur = E(:, strcmp(cols, 'FEDGOV')); news = E(:, strcmp(cols, 'F_cl'));
yr = d.YEAR(p+1:end); q = d.QUARTER(p+1:end); tq = yr + (q - 1) / 4;

%% the episodes and the largest shocks
S = {news, NEWS_EPISODES, 'news'; sur, SURPRISE_EPISODES, 'surprise'};
for s = 1:2
    x = S{s, 1}; ep = S{s, 2};
    fprintf('\n%s shock: the episodes marked in the figure\n', S{s, 3});
    for i = 1:size(ep, 1)
        k = find(yr == ep{i, 1} & q == ep{i, 2});
        if isempty(k), fprintf('  %d. %dQ%d is not in the sample\n', i, ep{i, 1}, ep{i, 2}); continue; end
        fprintf('  %d. %dQ%d  %+.2f   %s\n', i, ep{i, 1}, ep{i, 2}, x(k), ep{i, 3});
    end
    [~, ix] = sort(abs(x), 'descend');
    fprintf('%s shock: the eight largest of the sample\n ', S{s, 3});
    for i = ix(1:8)', fprintf(' %dQ%d %+.2f;', yr(i), q(i), x(i)); end
    fprintf('\n');
    fprintf('%s shock: standard deviation %.2f before 1990 and %.2f from 1990; %d of the %d shocks above two standard deviations are before 1990\n', ...
        S{s, 3}, std(x(yr < 1990)), std(x(yr >= 1990)), sum(abs(x) > 2 & yr < 1990), sum(abs(x) > 2));
end

%% figure
C = sl_shock_colours();
f = sl_fig_open(9, 6.8, 'shocks');
TTL = {'News shock', 'Surprise shock'};
R = [1980.00 1980.50; 1981.50 1982.75; 1990.50 1991.00; 2001.00 2001.75; 2007.75 2009.25; 2019.75 2020.25];   % NBER recessions
for s = 1:2
    x = S{s, 1}; ep = S{s, 2};
    axes('Position', [0.08, 0.56 - (s - 1) * 0.49, 0.89, 0.36]); hold on; %#ok<LAXES>
    yl = [min(x) - 0.9, max(x) + 0.9];
    for i = 1:size(R, 1)
        a = max(R(i, 1), tq(1)); b = min(R(i, 2), tq(end));
        if a < b, fill([a b b a], [yl(1) yl(1) yl(2) yl(2)], [0.92 0.92 0.92], 'EdgeColor', 'none'); end
    end
    plot([tq(1) tq(end)], [0 0], '-', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.6);
    plot(tq, x, '-', 'Color', C(s, :), 'LineWidth', 1.3);
    for i = 1:size(ep, 1)
        k = find(yr == ep{i, 1} & q == ep{i, 2});
        if isempty(k), continue; end
        plot(tq(k), x(k), 'o', 'Color', C(s, :), 'MarkerFaceColor', C(s, :), 'MarkerSize', 6);
        text(tq(k), x(k) + 0.55 * sign(x(k)), sprintf('%d', i), 'FontName', 'Times', 'FontSize', 13, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    end
    hold off;
    xlim([tq(1) tq(end)]); ylim(yl);
    set(gca, 'FontName', 'Times', 'FontSize', 13, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top', ...
        'YGrid', 'on', 'GridLineStyle', ':', 'XTick', 1985:5:2025);
    title(TTL{s}, 'FontName', 'Times', 'FontSize', 16, 'FontWeight', 'normal');
end
out = getenv('SLIDES_FIGURE_DIR'); if isempty(out), out = fullfile(root, 'Figures'); end
sl_fig_save(f, fullfile(out, 'shocks.png'));
