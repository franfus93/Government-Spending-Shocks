function sl_legend(pos, entries)
% SL_LEGEND  A horizontal legend drawn by hand in its own invisible axes, so that it looks the
%   same in MATLAB and in GNU Octave and never resizes the panels.
%   pos      [left bottom width height] in figure units
%   entries  n x 4 cell: text, colour, line style ('-', '--' or 'patch'), line width
axes('Position', pos, 'Visible', 'off'); %#ok<LAXES>
axis([0 1 0 1]); hold on;
n = size(entries, 1);
len = cellfun(@numel, entries(:, 1))';
wts = 0.07 + 0.011 * len;                 % rough width of each entry
x = (1 - sum(wts)) / 2;
for i = 1:n
    if strcmp(entries{i, 3}, 'patch')
        fill([x x+0.04 x+0.04 x], [0.25 0.25 0.75 0.75], entries{i, 2}, 'EdgeColor', 'none');
    else
        plot([x x+0.04], [0.5 0.5], entries{i, 3}, 'Color', entries{i, 2}, 'LineWidth', entries{i, 4});
    end
    text(x + 0.05, 0.5, entries{i, 1}, 'FontName', 'Times', 'FontSize', 14, 'VerticalAlignment', 'middle');
    x = x + wts(i);
end
hold off;
set(gca, 'Visible', 'off');
end
