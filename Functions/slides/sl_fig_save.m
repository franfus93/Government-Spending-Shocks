function sl_fig_save(fig, file, res)
% SL_FIG_SAVE  Save a figure as PNG (res dots per inch, default 150). The window is closed
%   afterwards unless the figures are being shown (sl_show_figures).
if nargin < 3, res = 150; end
print(fig, file, '-dpng', sprintf('-r%d', res));
if sl_show_figures(), drawnow; else, close(fig); end
fprintf('saved %s\n', file);
end
