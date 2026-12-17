function sl_fc_figures(news, sur, cols, cfg, stem, newslabel)
% SL_FC_FIGURES  All responses to the news shock and to the surprise shock (factors not shown),
%   written to <stem>_news.png and <stem>_surprise.png in cfg.out.
%   newslabel  optional panel label of the news variable (default: F_t(1,4))
if nargin < 6, newslabel = 'F_t(1,4)'; end
show = find(~strncmp(cols, 'PC', 2));
pn = cell(1, numel(show)); ps = pn; lb = pn;
for j = 1:numel(show)
    pn{j} = news(:, :, show(j)); ps{j} = sur(:, :, show(j)); lb{j} = sl_label(cols{show(j)});
    if j == 2, lb{j} = newslabel; end                    % the news variable is ordered second
end
nc = 4; if numel(show) > 8, nc = 5; end
sl_figure(pn, lb, fullfile(cfg.out, [stem '_news.png']), nc);
sl_figure(ps, lb, fullfile(cfg.out, [stem '_surprise.png']), nc);
end
