function sl_shock_figure(tq, shock, events, file)
% SL_SHOCK_FIGURE  Time series of a shock with marked episodes.
%   events  n x 3 cell: label, year, quarter
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 13 7.2], 'PaperSize', [13 7.2]);
plot(tq, shock, 'k-', 'LineWidth', 1.6); hold on;
yl = [min(shock), max(shock)]; pad = 0.07 * (yl(2) - yl(1)); yl = [yl(1) - pad, yl(2) + pad];
for i = 1:size(events, 1)
    t0 = events{i, 2} + (3 * events{i, 3} - 1) / 12;
    [~, j] = min(abs(tq - t0));
    plot([tq(j) tq(j)], yl, '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.8);
    if shock(j) > 0, col = 'b'; else, col = 'r'; end
    text(tq(j) + 0.25, shock(j), sprintf('(%s)', events{i, 1}), 'Color', col, 'FontSize', 22);
end
hold off;
axis([tq(1) tq(end) yl]);
set(gca, 'XTick', 1985:5:2015, 'FontName', 'Times', 'FontSize', 24, 'Box', 'on');
print(fig, file, '-dpng', '-r150');
close(fig);
fprintf('saved %s\n', file);
end
