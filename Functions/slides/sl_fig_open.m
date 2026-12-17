function fig = sl_fig_open(w, h, name)
% SL_FIG_OPEN  New figure of w x h inches (the size of the saved file).
%   Shown on screen when sl_show_figures is true, in a window titled with the name.
if nargin < 3, name = ''; end
if sl_show_figures(), vis = 'on'; else, vis = 'off'; end
fig = figure('Visible', vis, 'Color', 'w', 'Name', name, 'NumberTitle', 'off');
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 w h], 'PaperSize', [w h]);
if sl_show_figures()
    scale = min([70, 1500 / w, 800 / h]);            % pixels per inch, so that wide figures fit the screen
    set(fig, 'Units', 'pixels', 'Position', [60 80 round(w * scale) round(h * scale)]);
end
end
