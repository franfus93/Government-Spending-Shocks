%% figure_inequality.m  -  The consumption inequality series of the paper
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  One figure for the data section: the inequality measure used in the VAR, by quarter, with
%  its one-year centred moving average and the NBER recessions.
%
%  The series is read from Tables/cex_inequality.csv (written by cex_inequality.m). Nothing is
%  estimated here.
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
RECESSIONS = true;              % true: shade the NBER recessions
SMOOTH = true;                  % true: add the centred moving average over five quarters
COLOUR = [0.11 0.31 0.55];      % colour of the series
%% ---------------------------------------------------------------------------

names = {'sd', '9010', '9050', '5010', 'gini'};
cols = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini'};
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
tq = (key - 1) / 4;                                      % year + (quarter - 1) / 4
x = sl_col(S, [cols{m} suffix '_sa']); x = x(keep);

%% centred moving average over five quarters (shorter at the two ends of the sample)
T = numel(x); ma = nan(T, 1);
for t = 1:T, w = max(1, t - 2):min(T, t + 2); ma(t) = mean(x(w)); end

%% figure
f = sl_fig_open(9, 4.2, 'inequality_series');
axes('Position', [0.10 0.11 0.87 0.84]); hold on;
lo = min(x); hi = max(x); pad = 0.10 * (hi - lo); yl = [lo - pad, hi + pad];
if RECESSIONS                                        % NBER peaks and troughs, as year + (quarter - 1) / 4
    R = [1980.00 1980.50; 1981.50 1982.75; 1990.50 1991.00; 2001.00 2001.75; 2007.75 2009.25; 2019.75 2020.25];
    for i = 1:size(R, 1)
        a = max(R(i, 1), tq(1)); b = min(R(i, 2), tq(end));
        if a < b, fill([a b b a], [yl(1) yl(1) yl(2) yl(2)], [0.90 0.90 0.90], 'EdgeColor', 'none'); end
    end
end
pale = COLOUR + 0.62 * (1 - COLOUR);                 % the same colour, lighter
if SMOOTH
    plot(tq, x, '-', 'Color', pale, 'LineWidth', 1.2);
    plot(tq, ma, '-', 'Color', COLOUR, 'LineWidth', 2.6);
else
    plot(tq, x, '-', 'Color', COLOUR, 'LineWidth', 1.8);
end
hold off;
xlim([tq(1), tq(end)]); ylim(yl);
set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top', ...
    'YGrid', 'on', 'GridLineStyle', ':', 'XTick', 1985:5:2025);
yt = get(gca, 'YTick'); set(gca, 'YTick', yt, 'YTickLabel', arrayfun(@(v) sprintf('%.2f', v), yt, 'UniformOutput', false));
ylabel(ylab{m}, 'FontName', 'Times', 'FontSize', 14);
out = getenv('SLIDES_FIGURE_DIR'); if isempty(out), out = fullfile(root, 'Figures'); end
sl_fig_save(f, fullfile(out, 'inequality_series.png'));
