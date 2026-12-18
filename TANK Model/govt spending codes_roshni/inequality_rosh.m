% Clear previous data
clear; close all; clc;

% Run Dynare model
mod_filename = 'TANKcodes_March2026';
dynare(mod_filename, 'noclearall', 'nolog', 'nostrict');

% === USER INPUT ===

% Selected Dynare variable names to plot
selected_vars = {'G', 'Cs', 'Cb', 'ineq'};

% Display names in same order as above
%display_names = {'Government Spending', 'Consumption - Saver', 'Consumption - Borrower', 'Inequality'};
display_names = {'Government Spending', 'Consumption - Saver', 'Consumption - HtM', 'Inequality'};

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
set(gcf, 'Units','inches','Position',[0.5 0.5 8 8]);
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

    % IRF to shock1 (z_g)
    try
        data1 = eval(['oo_.irfs.', varname, '_', shock1, ';']);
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
    
    % Only show xlabel on bottom row
    if i > num_vars - n_cols
        xlabel('Periods', 'FontSize', 12);
    end
    
    % Improve axis appearance
    set(ax, 'FontSize', 11, 'FontName', 'Arial');
    set(ax, 'XMinorGrid', 'off', 'YMinorGrid', 'off');

    % Save the last subplot axis handle
    if i == num_vars
        last_ax = ax;
    end
    
    % Add legend to Inequality subplot (i=4) in bottom-right
    if i == 4
        leg = legend(ax, legHandles, {'Surprise Shock', 'News Shock'}, ...
                     'Location', 'southeast', 'FontSize', 12);
        set(leg, 'Box', 'on', 'LineWidth', 0.8, 'EdgeColor', [0.3 0.3 0.3]);
    end

    hold off;
end

% Tight spacing between subplots
h = findobj(gcf, 'Type', 'axes');

% Define tight spacing parameters (with more bottom margin for x-axis labels)
margintop = 0.06;
marginbottom = 0.12;  % Increased to show x-axis labels
marginleft = 0.08;
marginright = 0.05;
gapx = 0.07;  % Horizontal gap between subplots
gapy = 0.08;  % Vertical gap between subplots

% Calculate subplot dimensions
width = (1 - marginleft - marginright - (n_cols-1)*gapx) / n_cols;
height = (1 - margintop - marginbottom - (n_rows-1)*gapy) / n_rows;

% Position each subplot
subplot_idx = 0;
for i = 1:num_vars
    row = ceil(i / n_cols);
    col = mod(i-1, n_cols) + 1;
    
    ax = subplot(n_rows, n_cols, i);
    left = marginleft + (col-1) * (width + gapx);
    bottom = marginbottom + (n_rows - row) * (height + gapy);
    
    ax.Position = [left, bottom, width, height];
end

% Save figure as JPG with high resolution
figures_folder = 'Figures';
if ~isfolder(figures_folder)
    mkdir(figures_folder);
end
print(gcf, fullfile(figures_folder, 'Inequality_IRFs.jpg'), '-djpeg', '-r600');