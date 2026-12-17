function cfg = sl_config(root)
% SL_CONFIG  Settings shared by the slide scripts.
cfg.p = 4;            % lags
cfg.lam = 0.2;        % overall tightness of the Minnesota prior
cfg.draws = 5000;     % posterior draws
cfg.hor = 17;         % horizons (quarters 0 to 16)
cfg.out = fullfile(root, 'Slides', 'Figures Slides');
alt = getenv('SLIDES_FIGURE_DIR');          % optional: write the figures somewhere else
if ~isempty(alt), cfg.out = alt; end
n = getenv('SLIDES_DRAWS');                 % optional: fewer draws for a quick run
if ~isempty(n), cfg.draws = str2double(n); end
cfg.inequality = sl_inequality_source();     % 'data' or 'cex': see sl_inequality_source.m
if strcmp(cfg.inequality, 'cex'), cfg.out = fullfile(cfg.out, 'cex'); end
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
end
