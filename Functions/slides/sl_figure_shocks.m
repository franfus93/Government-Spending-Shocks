function sl_figure_shocks(A, B, labels, names, file, same, vline, colour, ylims, rowh, over, legnames)
% SL_FIGURE_SHOCKS  Impulse responses to two shocks side by side: one row per variable, the
%   first shock in the left column and the second in the right one. Median, 68% band and,
%   lighter, 90% band.
%   A, B    cell arrays of draws x horizons arrays, one per variable (first and second shock)
%   labels  cell array with the names of the variables (one per row)
%   names   {title of the left column, title of the right column}
%   file    output PNG
%   same    optional, true (default) to give the two panels of a row the same vertical axis,
%           so that the sizes of the two responses can be compared
%   colour  optional, 2 x 3: the colour of the left and of the right column (default: blue for
%           the news shock on the left, red for the surprise shock on the right; sl_shock_colours.m)
%   ylims   optional, [low high]: the same vertical axis in every panel of the figure, for figures
%           whose rows are to be compared (default: one axis per row)
%   rowh    optional, height of a row in inches (default 2.05); the width is always 9 inches, so
%           that the lettering has the same size in every figure shown at the same width
%   over    optional, {A0, B0}: draws of a second set of responses, drawn over each column as a black
%           line (median) with dashed lines (68% band), for comparison; an empty entry for a row
%           draws nothing over it
%   legnames optional, with over: {name of the responses in colour, name of those in black}, for a
%           legend below the panels
%   vline   optional, [left right]: horizon at which a dotted vertical line is drawn in each
%           column (NaN for none). With one draw per variable only the line is drawn (no band).
if nargin < 6 || isempty(same), same = true; end
if nargin < 7 || isempty(vline), vline = [NaN NaN]; end
if nargin < 8 || isempty(colour), colour = sl_shock_colours(); end
if nargin < 10 || isempty(rowh), rowh = 2.05; end
leg = nargin >= 12 && ~isempty(legnames); extra = 0.45 * leg;          % room for the legend, in inches
nr = numel(labels); w = 9; hgt = rowh * nr + 0.5 + extra;
[~, nm] = fileparts(file); fig = sl_fig_open(w, hgt, nm);
ml = 1.00 / w; mr = 0.15 / w; mt = 0.50 / hgt; mb = (0.40 + extra) / hgt; gx = 0.60 / w; gy = 0.38 / hgt;
aw = (1 - ml - mr - gx) / 2; ah = (1 - mt - mb - (nr - 1) * gy) / nr;
P = {A, B};
if nargin >= 11 && ~isempty(over), O = over; else, O = {}; end
for i = 1:nr
    q = cell(1, 2); qo = cell(1, 2); lim = zeros(2, 2);
    for c = 1:2
        q{c} = sl_pctile(P{c}{i}, [16 50 84 5 95]);     % rows: 68% band and median, then 90% band
        lo = min(min(q{c}(4, :)), 0); hi = max(max(q{c}(5, :)), 0);
        if ~isempty(O) && ~isempty(O{c}{i}), qo{c} = sl_pctile(O{c}{i}, [16 50 84]); lo = min(lo, min(qo{c}(1, :))); hi = max(hi, max(qo{c}(3, :))); end
        pad = 0.06 * (hi - lo);
        lim(c, :) = [lo - pad, hi + pad];
    end
    if same, lim = repmat([min(lim(:, 1)), max(lim(:, 2))], 2, 1); end
    if nargin >= 9 && ~isempty(ylims), lim = repmat(ylims(:)', 2, 1); end
    for c = 1:2
        axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - i * ah - (i - 1) * gy, aw, ah]); %#ok<LAXES>
        h = 0:size(q{c}, 2) - 1; DARK = colour(c, :); PALE = DARK + 0.66 * (1 - DARK); PALER = DARK + 0.86 * (1 - DARK);
        if size(P{c}{i}, 1) > 1, fill([h, fliplr(h)], [q{c}(5, :), fliplr(q{c}(4, :))], PALER, 'EdgeColor', 'none'); hold on; end
        fill([h, fliplr(h)], [q{c}(3, :), fliplr(q{c}(1, :))], PALE, 'EdgeColor', 'none'); hold on;
        plot([h(1) h(end)], [0 0], '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.6);
        if ~isnan(vline(c)), plot([vline(c) vline(c)], lim(c, :), ':', 'Color', [0.35 0.35 0.35], 'LineWidth', 1.0); end
        plot(h, q{c}(2, :), '-', 'Color', DARK, 'LineWidth', 2.0);
        if ~isempty(O) && ~isempty(O{c}{i}), plot(h, qo{c}(2, :), 'k-', 'LineWidth', 1.4); plot(h, qo{c}(1, :), 'k--', 'LineWidth', 0.8); plot(h, qo{c}(3, :), 'k--', 'LineWidth', 0.8); end
        hold off;
        xlim([h(1) h(end)]); if lim(c, 2) > lim(c, 1), ylim(lim(c, :)); end
        set(gca, 'XTick', 0:4:h(end), 'FontName', 'Times', 'FontSize', 13, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top');
        if i < nr, set(gca, 'XTickLabel', {}); end
        if c == 1, ylabel(labels{i}, 'FontName', 'Times', 'FontSize', 14); end
        if i == 1, title(names{c}, 'FontName', 'Times', 'FontSize', 16, 'FontWeight', 'normal'); end
    end
end
if leg
    if any(colour(1, :) ~= colour(2, :))
        % columns of different colours: a square of each colour, side by side, before the first name
        axes('Position', [0.05, 0.04 / hgt, 0.90, 0.36 / hgt], 'Visible', 'off'); axis([0 1 0 1]); hold on;
        sx = 0.20 / (0.90 * w); sy = 0.20 / 0.36; gap = 0.03 / (0.90 * w);            % squares of 0.2 inches
        wt = [2 * sx + gap + 0.012 + 0.011 * numel(legnames{1}) + 0.04, 0.07 + 0.011 * numel(legnames{2})];
        x = (1 - sum(wt)) / 2; y0 = (1 - sy) / 2;
        for c = 1:2
            xc = x + (c - 1) * (sx + gap); tone = colour(c, :) + 0.45 * (1 - colour(c, :));
            fill([xc, xc + sx, xc + sx, xc], [y0, y0, y0 + sy, y0 + sy], tone, 'EdgeColor', 'none');
        end
        text(x + 2 * sx + gap + 0.012, 0.5, legnames{1}, 'FontName', 'Times', 'FontSize', 14, 'VerticalAlignment', 'middle');
        x = x + wt(1); plot([x, x + 0.04], [0.5 0.5], 'k-', 'LineWidth', 1.4);
        text(x + 0.05, 0.5, legnames{2}, 'FontName', 'Times', 'FontSize', 14, 'VerticalAlignment', 'middle');
        hold off; set(gca, 'Visible', 'off');
    else
        sl_legend([0.05, 0.04 / hgt, 0.90, 0.36 / hgt], {legnames{1}, colour(1, :), '-', 2.0; legnames{2}, [0 0 0], '-', 1.4});
    end
end
sl_fig_save(fig, file);
end
