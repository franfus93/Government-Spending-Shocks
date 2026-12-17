function sl_rr_panels(panels, nr, nc, file)
% SL_RR_PANELS  Figure mixing model paths and data responses.
%   panels  n x 3 cell: title, kind, content
%             kind 'model'  content = path (vector), drawn as a line; quarters 0-4 shaded
%             kind 'short'  the same, dashed and in the accent colour
%             kind 'data'   content = draws x horizons, drawn as median and 68% band
%   nr, nc  rows and columns of the layout;  file  output PNG
navy = [23 54 93] / 255; accent = [217 83 25] / 255; grey = [102 112 133] / 255;
w = 6.2 * nc; hgt = 4.3 * nr;
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 w hgt], 'PaperSize', [w hgt]);
ml = 0.75 / w; mr = 0.2 / w; mt = 0.55 / hgt; gapx = 0.9 / w; gapy = 1.35 / hgt; mb = 0.8 / hgt;
aw = (1 - ml - mr - (nc - 1) * gapx) / nc;
ah = (1 - mt - mb - (nr - 1) * gapy) / nr;
for i = 1:size(panels, 1)
    r = ceil(i / nc); c = i - (r - 1) * nc;
    axes('Position', [ml + (c - 1) * (aw + gapx), 1 - mt - r * ah - (r - 1) * gapy, aw, ah]); %#ok<LAXES>
    if strcmp(panels{i, 2}, 'data')
        q = sl_pctile(panels{i, 3}, [16 50 84]); h = 0:size(q, 2) - 1;
        fill([h, fliplr(h)], [q(3, :), fliplr(q(1, :))], [0.8 0.8 1.0], 'EdgeColor', 'k', 'LineWidth', 0.8); hold on;
        plot(h, q(2, :), 'k-.', 'LineWidth', 2);
        plot([h(1) h(end)], [0 0], 'r-', 'LineWidth', 1);
        lo = min(min(q(1, :)), 0); hi = max(max(q(3, :)), 0);
    else
        y = panels{i, 3}(:)'; h = 0:numel(y) - 1;
        lo = min(min(y), 0); hi = max(max(y), 0); pad = 0.06 * (hi - lo); lo = lo - pad; hi = hi + pad;
        fill([0 4 4 0], [lo lo hi hi], 1 - 0.07 * (1 - accent), 'EdgeColor', 'none'); hold on;
        plot([h(1) h(end)], [0 0], '-', 'Color', grey, 'LineWidth', 0.8);
        if strcmp(panels{i, 2}, 'short'), plot(h, y, '--', 'Color', accent, 'LineWidth', 2.8);
        else, plot(h, y, '-', 'Color', navy, 'LineWidth', 3); end
    end
    hold off;
    axis([0 16 lo hi]);
    set(gca, 'XTick', [0 4 8 12 16], 'FontName', 'Times', 'FontSize', 16, 'Box', 'off', 'Layer', 'top');
    title(panels{i, 1}, 'FontName', 'Times', 'FontSize', 18, 'FontWeight', 'bold', 'Color', navy);
    if r == nr, xlabel('Quarters', 'FontName', 'Times', 'FontSize', 16); end
end
print(fig, file, '-dpng', '-r150');
close(fig);
fprintf('saved %s\n', file);
end
