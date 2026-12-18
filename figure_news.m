%% figure_news.m  -  The fiscal news series of the paper
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  One figure for the data section: the growth of federal spending that the Survey of
%  Professional Forecasters expects over the next four quarters, F(1,4), cleaned of the
%  forecasters' outlook for GDP growth, with the NBER recessions. With RAW = true the series
%  before the cleaning is added; with EVENTS = true the main fiscal episodes are marked.
%
%  The series are read from Data/dataset.csv (written by build_dataset.m) and cleaned as in
%  slides_bvar.m (sl_load_data.m). Nothing else is estimated here.
%
%  The series is divided by four, so that it reads as the average annualised growth rate
%  expected over the next four quarters, in per cent. It has mean zero by construction; the raw
%  series is shown as a deviation from its sample mean, to be comparable.
%
%  Output: Figures/news_series.png
%
%  Run from the repository root:  >> figure_news
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));

%% ------------------------------------------------------------------ settings
SAMPLE = [1981 4; 2019 4];      % first and last quarter: [year quarter; year quarter]. The cleaning
                                % regression is estimated on this sample, as in slides_bvar.m
NEWS = 'federal';               % 'federal' or 'total': which SPF spending forecast
RAW = false;                    % true: show also the series before the cleaning (pale line)
RECESSIONS = true;              % true: shade the NBER recessions
EVENTS = false;                 % true: mark the main fiscal episodes along the top
COLOUR = [0.11 0.31 0.55];      % colour of the cleaned series
%% ---------------------------------------------------------------------------

d = sl_load_data(root, 0, SAMPLE, NEWS);
tq = d.YEAR + (d.QUARTER - 1) / 4;
raw = (d.F - mean(d.F)) / 4; cl = d.F_cl / 4;
c = corrcoef(d.F, d.F_cl);
fprintf('correlation between the raw and the cleaned series: %.2f\n', c(1, 2));

%% figure
f = sl_fig_open(9, 4.4, 'news_series');
if RAW, h = 0.76; else, h = 0.85; end                % room for the legend only if it is drawn
axes('Position', [0.10 0.11 0.87 h]); hold on;
if RAW, lo = min([raw; cl]); hi = max([raw; cl]); else, lo = min(cl); hi = max(cl); end
pad = 0.10 * (hi - lo); yl = [lo - pad, hi + pad];
if EVENTS, yl(2) = hi + 1.8 * pad; end                % room for the labels at the top
if RECESSIONS                                        % NBER peaks and troughs, as year + (quarter - 1) / 4
    R = [1980.00 1980.50; 1981.50 1982.75; 1990.50 1991.00; 2001.00 2001.75; 2007.75 2009.25; 2019.75 2020.25];
    for i = 1:size(R, 1)
        a = max(R(i, 1), tq(1)); b = min(R(i, 2), tq(end));
        if a < b, fill([a b b a], [yl(1) yl(1) yl(2) yl(2)], [0.90 0.90 0.90], 'EdgeColor', 'none'); end
    end
end
plot([tq(1) tq(end)], [0 0], '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.6);
pale = COLOUR + 0.62 * (1 - COLOUR);                 % the same colour, lighter
if RAW, plot(tq, raw, '-', 'Color', pale, 'LineWidth', 1.4); end
plot(tq, cl, '-', 'Color', COLOUR, 'LineWidth', 2.2);
if EVENTS                                            % date (year + (quarter - 1) / 4) and label
    E = {1984.25, 'Reagan build-up'; 1992.50, 'End of Cold War'; 2002.25, 'War on Terror'; ...
         2008.50, 'ARRA'; 2012.90, 'Budget Control Act'; 2018.10, 'Budget Act'};
    for i = 1:size(E, 1)
        if E{i, 1} < tq(1) || E{i, 1} > tq(end), continue; end
        text(E{i, 1}, hi + 1.0 * pad, E{i, 2}, 'FontName', 'Times', 'FontSize', 11, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [0.25 0.25 0.25]);
    end
end
hold off;
xlim([tq(1), tq(end)]); ylim(yl);
set(gca, 'FontName', 'Times', 'FontSize', 14, 'Box', 'off', 'TickDir', 'out', 'Layer', 'top', ...
    'YGrid', 'on', 'GridLineStyle', ':', 'XTick', 1985:5:2025);
ylabel('Expected spending growth (%)', 'FontName', 'Times', 'FontSize', 14);
if RAW
    sl_legend([0.10 0.89 0.87 0.10], {'Fiscal news (cleaned)', COLOUR, '-', 2.2; 'SPF forecast', pale, '-', 1.4});
end
out = getenv('SLIDES_FIGURE_DIR'); if isempty(out), out = fullfile(root, 'Figures'); end
sl_fig_save(f, fullfile(out, 'news_series.png'));
