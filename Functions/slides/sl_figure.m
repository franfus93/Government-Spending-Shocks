function sl_figure(panels, labels, file, ncols)
% SL_FIGURE  Impulse-response panels: median and 68% band.
%   panels  cell array of draws x horizons arrays;  labels  cell array of panel labels
%   file    output PNG;  ncols  optional number of columns (default: a single row)
np = numel(panels);
if nargin < 4 || isempty(ncols)
    nr = 1; nc = np; w = 6.5 * np; hgt = 4.6;
else
    nc = ncols; nr = ceil(np / nc); w = 4.6 * nc; hgt = 4.0 * nr;
end
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 w hgt], 'PaperSize', [w hgt]);
% axes placed by hand, so that the panel labels always have room (same layout in MATLAB and Octave)
ml = 0.50 / w; mr = 0.15 / w; mt = 0.12 / hgt; gapx = 0.70 / w; gapy = 1.15 / hgt;
aw = (1 - ml - mr - (nc - 1) * gapx) / nc;
ah = (1 - mt - nr * gapy) / nr;
for i = 1:np
    r = ceil(i / nc); c = i - (r - 1) * nc;
    axes('Position', [ml + (c - 1) * (aw + gapx), 1 - mt - r * ah - (r - 1) * gapy, aw, ah]); %#ok<LAXES>
    q = sl_pctile(panels{i}, [16 50 84]);
    h = 0:size(q, 2) - 1;
    fill([h, fliplr(h)], [q(3, :), fliplr(q(1, :))], [0.8 0.8 1.0], 'EdgeColor', 'k', 'LineWidth', 0.8);
    hold on;
    plot(h, q(2, :), 'k-.', 'LineWidth', 1.8);
    plot([h(1) h(end)], [0 0], 'r-', 'LineWidth', 1.0);
    hold off;
    lo = min(min(q(1, :)), 0); hi = max(max(q(3, :)), 0);
    if hi > lo, axis([h(1) h(end) lo hi]); else, xlim([h(1) h(end)]); end
    set(gca, 'XTick', [0 5 10 15], 'FontName', 'Times', 'FontSize', 16, 'Box', 'on');
    xlabel(labels{i}, 'FontName', 'Times', 'FontSize', 18);
end
print(fig, file, '-dpng', '-r150');
close(fig);
fprintf('saved %s\n', file);
end
