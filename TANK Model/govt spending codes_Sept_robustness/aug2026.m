% Clear previous data
clear; close all; clc;
% Run Dynare model
mod_filename = 'TANKcodes_March2026';
dynare(mod_filename, 'noclearall', 'nolog', 'nostrict');
% === USER INPUT ===
% Selected Dynare variable names to plot
selected_vars = {'Y', 'Pai', 'C', 'N', 'tau', 'b', 'w', 'r'};
% Display names in same order as above
display_names = {'Output', 'Inflation', 'Consumption', 'Labour', 'Taxes', ...
'Government Borrowing', 'Wages', 'Nominal Interest Rate', ...
     };
% Shocks of interest
shock1 = 'eg';
shock2 = 'eg_news';
% Number of periods for IRFs
n_periods = options_.irf;
horizon = 0:n_periods-1;
% Implementation period of the news shock (announcement at t=0, N-quarter lag)
impl_period = 4;
% Layout: rows × cols (auto rows to fit vars)
n_cols   = 2;
num_vars = length(selected_vars);
n_rows   = ceil(num_vars / n_cols);
% === Plotting ===
figure('Name', 'IRFs to z_g and z_g_news', 'NumberTitle', 'off');
set(gcf, 'Units','inches','Position',[0.5 0.5 10 14]);
set(gcf, 'Color', 'white');
% Define professional colors
color_shock1 = [0.2 0.4 0.8];    % Professional blue
color_shock2 = [0.9 0.2 0.2];    % Professional red
% Save plot handles for legend
legHandles = [];
for i = 1:num_vars
    varname = selected_vars{i};
    dispname = display_names{i};
    ax = subplot(n_rows, n_cols, i);
    hold on;
% Set background color
    set(ax, 'Color', [0.98 0.98 0.98]);
    tol = 1e-12;
% IRF to shock1 (z_g)
try
        data1 = eval(['oo_.irfs.', varname, '_', shock1, ';']);
         data1(abs(data1) < tol) = 0;           % <-- add this line
        h1 = plot(horizon, data1, 'Color', color_shock1, 'LineWidth', 2.5, 'LineStyle', '-');
if i == 1
            legHandles(1) = h1;
end
catch
        warning(['IRF for ', varname, ' to ', shock1, ' not found.']);
end
% IRF to shock2 (z_g_news)
try
        data2 = eval(['oo_.irfs.', varname, '_', shock2, ';']);
         data2(abs(data2) < tol) = 0;           % <-- and this line
        h2 = plot(horizon, data2, 'Color', color_shock2, 'LineWidth', 2.5, 'LineStyle', '--');
if i == 1
            legHandles(2) = h2;
end
catch
        warning(['IRF for ', varname, ' to ', shock2, ' not found.']);
end
% Grid styling
    grid on;
    set(ax, 'GridLineStyle', ':', 'GridColor', [0.7 0.7 0.7], 'GridAlpha', 0.4);
% Add horizontal reference line at zero
    yline(0, 'Color', [0.3 0.3 0.3], 'LineWidth', 0.8, 'LineStyle', '-', 'Alpha', 0.5);
% Add vertical line at the news-shock implementation date
    xline(impl_period, 'Color', [0.3 0.3 0.3], 'LineWidth', 1.0, 'LineStyle', ':');
% Axis limits and labels
    xlim([0, n_periods-1]);
% Add subplot title with better formatting
    title(dispname, 'FontSize', 14, 'FontWeight', 'bold');
% Axis labels for relevant subplots
if mod(i-1, n_cols) == 0
        ylabel('% Deviation from SS', 'FontSize', 12);
end
if i > (n_rows - 1) * n_cols
        xlabel('Periods', 'FontSize', 12);
end
% Improve axis appearance
    set(ax, 'FontSize', 11, 'FontName', 'Arial');
    set(ax, 'XMinorGrid', 'off', 'YMinorGrid', 'off');
% Save the last subplot axis handle
if i == num_vars
        last_ax = ax;
end
    hold off;
end
% Create legend on the last subplot (lower right)
leg = legend(last_ax, legHandles, {'Surprise Shock', 'News Shock'}, ...
'Location', 'southeast', 'FontSize', 12);
set(leg, 'Box', 'on', 'LineWidth', 0.8, 'EdgeColor', [0.3 0.3 0.3]);
% Save figure as JPG with high resolution
figures_folder = 'Figures';
if ~isfolder(figures_folder)
    mkdir(figures_folder);
end
print(gcf, fullfile(figures_folder, 'IRFs.jpg'), '-djpeg', '-r600');