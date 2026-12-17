function sl_cf_figure(base, cf, labels, file)
% SL_CF_FIGURE  Baseline responses (median, 68% band) against counterfactual ones (median, 68% band lines).
%   base, cf  cell arrays of draws x horizons arrays;  labels  panel labels;  file  output PNG
np = numel(base); w = 4.6 * np; hgt = 4.6;
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 w hgt], 'PaperSize', [w hgt]);
ml = 0.70 / w; mr = 0.15 / w; mt = 0.55 / hgt; gapx = 0.75 / w; mb = 1.05 / hgt;
aw = (1 - ml - mr - (np - 1) * gapx) / np; ah = 1 - mt - mb;
red = [0.80 0.15 0.15];
for i = 1:np
    axes('Position', [ml + (i - 1) * (aw + gapx), mb, aw, ah]); %#ok<LAXES>
    q = sl_pctile(base{i}, [16 50 84]); c = sl_pctile(cf{i}, [16 50 84]);
    h = 0:size(q, 2) - 1;
    fill([h, fliplr(h)], [q(3, :), fliplr(q(1, :))], [0.8 0.8 1.0], 'EdgeColor', 'none');
    hold on;
    plot(h, q(2, :), 'k-.', 'LineWidth', 1.8);
    plot(h, c(2, :), '-', 'Color', red, 'LineWidth', 2.0);
    plot(h, c(1, :), ':', 'Color', red, 'LineWidth', 1.2);
    plot(h, c(3, :), ':', 'Color', red, 'LineWidth', 1.2);
    plot([h(1) h(end)], [0 0], 'k-', 'LineWidth', 0.6);
    hold off;
    lo = min([q(1, :), c(1, :), 0]); hi = max([q(3, :), c(3, :), 0]); pad = 0.04 * (hi - lo);
    axis([h(1) h(end) lo - pad hi + pad]);
    set(gca, 'XTick', [0 5 10 15], 'FontName', 'Times', 'FontSize', 16, 'Box', 'on');
    xlabel(labels{i}, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05, 1 - 0.50 / hgt, 0.90, 0.40 / hgt], ...
    {'Estimated response (68% band)', [0.8 0.8 1.0], 'patch', 1; 'Estimated, median', [0 0 0], '-', 1.8; ...
     'Policy rate held fixed (median, 68% band)', red, '-', 2.0});
print(fig, file, '-dpng', '-r150'); close(fig);
fprintf('saved %s\n', file);
end
