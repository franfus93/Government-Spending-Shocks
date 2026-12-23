function sl_figure_columns(P, labels, names, file, same, colour)
% SL_FIGURE_COLUMNS  Impulse responses in several columns, in the style of sl_figure_shocks.m: one
%   row per variable and one column per model or shock. Median, 68% band and, lighter, 90% band.
%   P       cell array with one cell per column; each holds draws x horizons arrays, one per variable
%   labels  cell array with the names of the variables (one per row)
%   names   cell array with the titles of the columns
%   file    output PNG
%   same    optional, true (default) to give the panels of a row the same vertical axis
%   colour  optional, 1 x 3: the colour of all the columns (default: the blue of the news shock)
if nargin < 5 || isempty(same), same = true; end
if nargin < 6 || isempty(colour), c2 = sl_shock_colours('news'); colour = c2(1, :); end
nc = numel(P); nr = numel(labels); w = 4.2 * nc + 0.9; hgt = 2.05 * nr + 0.5;
[~, nm] = fileparts(file); fig = sl_fig_open(w, hgt, nm);
ml = 1.00 / w; mr = 0.15 / w; mt = 0.50 / hgt; mb = 0.40 / hgt; gx = 0.60 / w; gy = 0.38 / hgt;
aw = (1 - ml - mr - (nc - 1) * gx) / nc; ah = (1 - mt - mb - (nr - 1) * gy) / nr;
DARK = colour; PALE = DARK + 0.66 * (1 - DARK); PALER = DARK + 0.86 * (1 - DARK);
for i = 1:nr
    q = cell(1, nc); lim = zeros(nc, 2);
    for c = 1:nc
        q{c} = sl_pctile(P{c}{i}, [16 50 84 5 95]);     % rows: 68% band and median, then 90% band
        lo = min(min(q{c}(4, :)), 0); hi = max(max(q{c}(5, :)), 0); pad = 0.06 * (hi - lo);
        lim(c, :) = [lo - pad, hi + pad];
    end
    if same, lim = repmat([min(lim(:, 1)), max(lim(:, 2))], nc, 1); end
    for c = 1:nc
        axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - i * ah - (i - 1) * gy, aw, ah]); %#ok<LAXES>
        h = 0:size(q{c}, 2) - 1;
        fill([h, fliplr(h)], [q{c}(5, :), fliplr(q{c}(4, :))], PALER, 'EdgeColor', 'none'); hold on;
        fill([h, fliplr(h)], [q{c}(3, :), fliplr(q{c}(1, :))], PALE, 'EdgeColor', 'none');
        plot([h(1) h(end)], [0 0], '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.6);
        plot(h, q{c}(2, :), '-', 'Color', DARK, 'LineWidth', 2.0); hold off;
        xlim([h(1) h(end)]); if lim(c, 2) > lim(c, 1), ylim(lim(c, :)); end
        set(gca, 'XTick', 0:4:h(end), 'FontName', 'Times', 'FontSize', 13, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top');
        if i < nr, set(gca, 'XTickLabel', {}); end
        if c == 1, ylabel(labels{i}, 'FontName', 'Times', 'FontSize', 14); end
        if i == 1, title(names{c}, 'FontName', 'Times', 'FontSize', 16, 'FontWeight', 'normal'); end
    end
end
sl_fig_save(fig, file);
end
