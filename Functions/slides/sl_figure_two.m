function sl_figure_two(A, B, labels, names, file)
% SL_FIGURE_TWO  Impulse-response panels that compare two regimes.
%   A, B    structs with fields mid, lo, hi: horizons x panels (response and 68% band). A is drawn
%           in black with a grey band, B in red with dashed bands. With the fields lo90 and hi90
%           the 90% band is drawn too: lighter grey for A, dotted for B.
%   labels  cell array of panel labels;  names  {name of A, name of B};  file  output PNG
np = numel(labels); nc = 3; nr = ceil(np / nc); w = 4.6 * nc; hgt = 4.0 * nr + 0.5;
[~, nm] = fileparts(file); fig = sl_fig_open(w, hgt, nm);
ml = 0.70 / w; mr = 0.15 / w; mt = 0.60 / hgt; gx = 0.70 / w; gy = 1.15 / hgt;
aw = (1 - ml - mr - (nc - 1) * gx) / nc; ah = (1 - mt - nr * gy) / nr;
H = size(A.mid, 1) - 1; x = 0:H; RED = [0.80 0.15 0.15];
for i = 1:np
    r = ceil(i / nc); c = i - (r - 1) * nc;
    axes('Position', [ml + (c - 1) * (aw + gx), 1 - mt - r * ah - (r - 1) * gy, aw, ah]); %#ok<LAXES>
    if isfield(A, 'lo90'), fill([x, fliplr(x)], [A.hi90(:, i)', fliplr(A.lo90(:, i)')], [0.92 0.92 0.92], 'EdgeColor', 'none'); hold on; end
    fill([x, fliplr(x)], [A.hi(:, i)', fliplr(A.lo(:, i)')], [0.82 0.82 0.82], 'EdgeColor', 'none'); hold on;
    if isfield(B, 'lo90'), plot(x, B.lo90(:, i), ':', 'Color', RED, 'LineWidth', 1.0); plot(x, B.hi90(:, i), ':', 'Color', RED, 'LineWidth', 1.0); end
    plot(x, A.mid(:, i), 'k-', 'LineWidth', 2.0);
    plot(x, B.mid(:, i), '-', 'Color', RED, 'LineWidth', 2.0);
    plot(x, B.lo(:, i), '--', 'Color', RED, 'LineWidth', 1.0); plot(x, B.hi(:, i), '--', 'Color', RED, 'LineWidth', 1.0);
    plot([0 H], [0 0], 'k:', 'LineWidth', 0.8); hold off;
    xlim([0 H]); set(gca, 'XTick', 0:4:H, 'FontName', 'Times', 'FontSize', 16, 'Box', 'on');
    xlabel(labels{i}, 'FontName', 'Times', 'FontSize', 18);
end
sl_legend([0.05, 1 - 0.50 / hgt, 0.90, 0.40 / hgt], {names{1}, [0 0 0], '-', 2.0; names{2}, RED, '-', 2.0});
sl_fig_save(fig, file);
end
