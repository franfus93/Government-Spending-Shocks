function cfg = sl_check_config(root)
% SL_CHECK_CONFIG  Settings of the specification checks: as sl_config, with tables written to
%   Tables/ and figures to Figures/. Set the environment variable CHECKS_OUT_DIR to write both
%   somewhere else, and SLIDES_DRAWS for a quick run with fewer draws.
alt = getenv('CHECKS_OUT_DIR');
if isempty(alt)
    setenv('SLIDES_FIGURE_DIR', fullfile(root, 'Figures'));
    cfg = sl_config(root); cfg.tables = fullfile(root, 'Tables');
else
    setenv('SLIDES_FIGURE_DIR', alt);
    cfg = sl_config(root); cfg.tables = alt;
end
setenv('SLIDES_FIGURE_DIR', '');
% with the rebuilt inequality series the tables go to a subfolder, as the figures do (sl_config)
if strcmp(cfg.inequality, 'cex'), cfg.tables = fullfile(cfg.tables, 'cex'); end
if ~exist(cfg.tables, 'dir'), mkdir(cfg.tables); end
end
