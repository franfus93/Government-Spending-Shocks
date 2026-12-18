function sl_figure_model(A, B, labels, names, file, same, window)
% SL_FIGURE_MODEL  Model responses in two columns, one row per variable (no bands: the model
%   has a single response). Same layout as sl_figure_shocks.m, drawn for a deterministic path:
%   the area between the response and zero is filled, and the quarters between the announcement
%   and the implementation of a news shock are shaded.
%   A, B    cell arrays of row vectors, one per variable (left and right column)
%   labels  cell array with the names of the variables (one per row)
%   names   {title of the left column, title of the right column}
%   file    output PNG
%   same    optional, true (default) to give the two panels of a row the same vertical axis
%   window  optional, [left right]: last quarter of the anticipation period in each column,
%           shaded from quarter 0 (NaN for none)
if nargin < 6 || isempty(same), same = true; end
if nargin < 7 || isempty(window), window = [NaN NaN]; end
nr = numel(labels); w = 9; hgt = 2.05 * nr + 0.5;
[~, nm] = fileparts(file); fig = sl_fig_open(w, hgt, nm);
ml = 1.00 / w; mr = 0.15 / w; mt = 0.50 / hgt; mb = 0.40 / hgt; gx = 0.60 / w; gy = 0.38 / hgt;
aw = (1 - ml - mr - gx) / 2; ah = (1 - mt - mb - (nr - 1) * gy) / nr;
DARK = [0.11 0.31 0.55]; PALE = DARK + 0.78 * (1 - DARK); GREY = [0.93 0.93 0.93];
P = {A, B};
for i = 1:nr
    lim = zeros(2, 2);
    for c = 1:2
        x = P{c}{i}; lo = min(min(x), 0); hi = max(max(x), 0); pad = 0.10 * (hi - lo);
        if pad == 0, pad = 1; end
        lim(c, :) = [lo - pad, hi + pad];
    end
    if same, lim = repmat([min(lim(:, 1)), max(lim(:, 2))], 2, 1); end
    for c = 1:2
        axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - i * ah - (i - 1) * gy, aw, ah]); %#ok<LAXES>
        x = P{c}{i}(:)'; h = 0:numel(x) - 1; hold on;
        if ~isnan(window(c))                                       % the anticipation period
            fill([0 window(c) window(c) 0], [lim(c, 1) lim(c, 1) lim(c, 2) lim(c, 2)], GREY, 'EdgeColor', 'none');
        end
        fill([h, fliplr(h)], [x, zeros(size(x))], PALE, 'EdgeColor', 'none');
        plot([h(1) h(end)], [0 0], '-', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.7);
        plot(h, x, '-', 'Color', DARK, 'LineWidth', 2.4);
        plot(h(1), x(1), 'o', 'Color', DARK, 'MarkerFaceColor', DARK, 'MarkerSize', 5);   % the impact response
        hold off;
        xlim([h(1) h(end)]); ylim(lim(c, :));
        set(gca, 'XTick', 0:4:h(end), 'FontName', 'Times', 'FontSize', 13, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top', ...
            'YGrid', 'on', 'GridLineStyle', ':');
        if i < nr, set(gca, 'XTickLabel', {}); end
        if c == 1, ylabel(labels{i}, 'FontName', 'Times', 'FontSize', 14); end
        if i == 1, title(names{c}, 'FontName', 'Times', 'FontSize', 16, 'FontWeight', 'normal'); end
    end
end
sl_fig_save(fig, file);
end
