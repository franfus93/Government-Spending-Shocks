function cfg = sl_config(root, sample)
% SL_CONFIG  Settings shared by the slide scripts.
%   sample  optional [first year, quarter; last year, quarter] (slides_bvar.m, slides_favar.m).
%           Results for a sample other than 1981Q4-2019Q4 go to their own subfolder.
cfg.p = 4;            % lags
cfg.lam = 0.2;        % overall tightness of the Minnesota prior
cfg.draws = 5000;     % posterior draws
cfg.hor = 17;         % horizons (quarters 0 to 16)
cfg.prior = 'minnesota';   % the prior: see sl_posterior.m (set by PRIOR in slides_bvar.m and slides_favar.m)
cfg.trend = false;    % true: a linear time trend in every equation of the VAR (set by TREND in slides_bvar.m)
cfg.covid = true;     % if the sample includes 2020Q2: scale the volatility of the Covid quarters
                      % (Lenza and Primiceri, 2022; sl_covid_scale.m). false: treat them as any other quarter
cfg.out = fullfile(root, 'Slides', 'Figures Slides');
alt = getenv('SLIDES_FIGURE_DIR');          % optional: write the figures somewhere else
if ~isempty(alt), cfg.out = alt; end
n = getenv('SLIDES_DRAWS');                 % optional: fewer draws for a quick run
if ~isempty(n), cfg.draws = str2double(n); end
cfg.inequality = sl_inequality_source();     % 'data' or 'cex': see sl_inequality_source.m
if strcmp(cfg.inequality, 'cex'), cfg.out = fullfile(cfg.out, 'cex'); end
cfg.sample = [1981 4; 2019 4];
if nargin > 1 && ~isempty(sample)
    if ~isequal(size(sample), [2 2]), error('sl_config:sample', 'SAMPLE must be [first year, quarter; last year, quarter]'); end
    if strcmp(cfg.inequality, 'data') && ~isequal(sample, cfg.sample)
        fprintf('note: INEQUALITY = ''data'' uses the data set of the slides, which only covers 1981Q4-2019Q4; SAMPLE is ignored\n');
    else
        cfg.sample = sample;
    end
end
if ~isequal(cfg.sample, [1981 4; 2019 4])
    cfg.out = fullfile(cfg.out, sprintf('%dQ%d-%dQ%d', cfg.sample(1, 1), cfg.sample(1, 2), cfg.sample(2, 1), cfg.sample(2, 2)));
end
if ~exist(cfg.out, 'dir'), mkdir(cfg.out); end
end
