function sl_md_full_figure(r, cols, file)
% SL_MD_FULL_FIGURE  All responses to one shock (array from sl_irfs), factors not shown.
show = find(cellfun(@(c) isempty(regexp(c, '^PC\d+$', 'once')), cols));
p = cell(1, numel(show)); l = p;
for j = 1:numel(show), p{j} = r(:, :, show(j)); l{j} = sl_label(cols{show(j)}); end
nc = 4; if numel(show) > 8, nc = 5; end
sl_figure(p, l, file, nc);
end
