%% figure_inequality.m  -  The consumption inequality series of the paper
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  One figure for the data section: the inequality measure used in the VAR, with the published
%  series of Coibion, Gorodnichenko, Kueng and Silvia (2017) for the years it covers.
%
%  The series are read from Tables/cex_inequality.csv (written by cex_inequality.m) and from
%  Data/csv/cgks_inequality_published.csv. Nothing is estimated here.
%
%  The published series includes small durables and counts the services items twice, and ends
%  in 2008Q4, so its level differs from ours. It is published for the standard deviation, the
%  90-10 gap and the Gini only.
%
%  Output: Figures/inequality_series.png
%
%  Run from the repository root:  >> figure_inequality
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'), fullfile(root, 'Functions', 'cex'));

%% ------------------------------------------------------------------ settings
SAMPLE = [1981 4; 2019 4];      % first and last quarter shown: [year quarter; year quarter]
MEASURE = 'sd';                 % 'sd'    standard deviation of log consumption
                                % '9010'  90-10 gap of log consumption
                                % '9050'  90-50 gap;  '5010'  50-10 gap
                                % 'gini'  Gini of consumption
SMALL_DURABLES = false;         % false: consumption without small durables (the paper's measure)
                                % true:  with furniture and household equipment, entertainment
                                %        equipment and jewellery
PUBLISHED = true;               % true: add the published series of Coibion et al. (2017)
RECESSIONS = true;              % true: shade the NBER recessions
%% ---------------------------------------------------------------------------

names = {'sd', '9010', '9050', '5010', 'gini'};
cols = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini'};
pubs = {'C_SD_LNCONS_SA', 'C_P9010_LNCONS_SA', '', '', 'C_GINI_CONS_SA'};
ylab = {'Standard deviation of log consumption', '90-10 gap of log consumption', ...
        '90-50 gap of log consumption', '50-10 gap of log consumption', 'Gini of consumption'};
m = find(strcmp(names, MEASURE));
if isempty(m), error('figure_inequality:measure', 'MEASURE must be one of: %s', strjoin(names, ', ')); end
if SMALL_DURABLES, suffix = ''; else, suffix = '_nodur'; end

%% our series
file = fullfile(root, 'Tables', 'cex_inequality.csv');
if ~exist(file, 'file'), error('figure_inequality:input', 'Tables/cex_inequality.csv not found: run cex_inequality first'); end
S = sl_read_csv(file);
key = 4 * sl_col(S, 'year') + sl_col(S, 'quarter');
k1 = 4 * SAMPLE(1, 1) + SAMPLE(1, 2); k2 = 4 * SAMPLE(2, 1) + SAMPLE(2, 2);
keep = key >= k1 & key <= k2;
if ~any(keep), error('figure_inequality:sample', 'No observations in the SAMPLE chosen'); end
key = key(keep);
tq = key / 4;                                        % year + (quarter - 1) / 4
x = sl_col(S, [cols{m} suffix '_sa']); x = x(keep);

%% published series of Coibion et al. (2017)
p = nan(size(x));
if PUBLISHED && ~isempty(pubs{m})
    P = sl_read_csv(fullfile(root, 'Data', 'csv', 'cgks_inequality_published.csv'));
    pkey = 4 * sl_col(P, 'year') + sl_col(P, 'quarter'); pv = sl_col(P, pubs{m});
    [found, loc] = ismember(key, pkey);
    p(found) = pv(loc(found));
elseif PUBLISHED
    fprintf('Coibion et al. (2017) do not publish this measure: only our series is shown\n');
end
both = ~isnan(x) & ~isnan(p);
if any(both)
    c = corrcoef(x(both), p(both));
    fprintf('our series and the published one: %d quarters in common, correlation %.2f, mean gap %+.3f\n', ...
        sum(both), c(1, 2), mean(x(both) - p(both)));
end

%% figure
f = sl_fig_open(9, 4.2, 'inequality_series');
axes('Position', [0.09 0.12 0.88 0.72]); hold on;
lo = min([x; p]); hi = max([x; p]); pad = 0.08 * (hi - lo); yl = [lo - pad, hi + pad];
if RECESSIONS                                        % NBER peaks and troughs, as year + (quarter - 1) / 4
    R = [1980.00 1980.50; 1981.50 1982.75; 1990.50 1991.00; 2001.00 2001.75; 2007.75 2009.25; 2019.75 2020.25];
    for i = 1:size(R, 1)
        a = max(R(i, 1), tq(1)); b = min(R(i, 2), tq(end));
        if a < b, fill([a b b a], [yl(1) yl(1) yl(2) yl(2)], [0.92 0.92 0.92], 'EdgeColor', 'none'); end
    end
end
if any(~isnan(p)), plot(tq, p, '-', 'Color', [0.6 0.6 0.6], 'LineWidth', 3.0); end
plot(tq, x, 'k-', 'LineWidth', 1.4);
hold off;
xlim([tq(1), tq(end)]); ylim(yl);
set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'on', 'Layer', 'top');
ylabel(ylab{m}, 'FontName', 'Times', 'FontSize', 14);
if any(~isnan(p))
    sl_legend([0.09 0.87 0.88 0.11], {'Coibion et al. (2017)', [0.6 0.6 0.6], '-', 3.0; 'This paper', [0 0 0], '-', 1.4});
end
out = getenv('SLIDES_FIGURE_DIR'); if isempty(out), out = fullfile(root, 'Figures'); end
sl_fig_save(f, fullfile(out, 'inequality_series.png'));
