% Clear previous data
clear; close all; clc;

%%%%% Check active model_version in the below mod file and lambda calibration %%%%%

% Run Dynare model
mod_filename = 'TANKcodes_March2026';
dynare(mod_filename, 'noclearall', 'nolog');

% === USER INPUT ===

% Selected Dynare variable names to plot
selected_vars = {'Y', 'Pai', 'C', 'N', 'G', 'tau', 'b', 'w', 'P', 'r', 'rr', 'ineq', 'Cs', 'Cb', 'logB'};

% Display names in same order as above
display_names = {'Output', 'Inflation', 'Consumption', 'Labour', 'Government Spending', 'Taxes', ...
    'Government Borrowing', 'Wages', 'Profits', 'Nominal Interest Rate', 'Real Interest Rate', 'ineq', 'Cs', 'Cb', 'Ab'};

% Shocks of interest
shock1 = 'eg';
shock2 = 'eg_news';

% Number of periods for IRFs
n_periods = options_.irf;
horizon = 0:n_periods-1;

% Layout: 4 rows x 3 columns
n_rows = 6;
n_cols = 3;
num_vars = length(selected_vars);

% === Plotting ===
figure('Name', 'IRFs to z_g and z_g_news', 'NumberTitle', 'off');

% Save plot handles for legend
h_leg1 = NaN;
h_leg2 = NaN;

for i = 1:num_vars
    varname = selected_vars{i};
    dispname = display_names{i};

    subplot(n_rows, n_cols, i);
    hold on;

    % IRF to shock1 (z_g)
    try
        data1 = eval(['oo_.irfs.', varname, '_', shock1, ';']);
        h1 = plot(horizon, data1, 'b-', 'LineWidth', 2);
        if i == num_vars
            legHandles(1) = h1;  % Save handles only in last subplot
        end
    catch
        warning(['IRF for ', varname, ' to ', shock1, ' not found.']);
    end

    % IRF to shock2 (z_g_news)
    try
        data2 = eval(['oo_.irfs.', varname, '_', shock2, ';']);
        h2 = plot(horizon, data2, 'r--', 'LineWidth', 2);
        if i == num_vars
            legHandles(2) = h2;  % Save handles only in last subplot
        end
    catch
        warning(['IRF for ', varname, ' to ', shock2, ' not found.']);
    end

    % Add subplot title
    title(dispname, 'FontSize', 12);
    grid on;

    % Optional axis labels
%     if mod(i-1, n_cols) == 0
%         ylabel('% deviation from SS');
%     end
    if i > (n_rows - 1) * n_cols
        xlabel('Periods');
    end

    % Add legend only in last subplot, positioned top-right inside subplot
    if i == num_vars
        legend(legHandles, {'Unanticipated Shock', 'Anticipated Shock'}, ...
               'Location', 'northeast', 'FontSize', 10);
    end

    hold off;
end
% han = axes(gcf, 'visible', 'off'); 
% han.YLabel.Visible = 'on';
% ylabel(han, '% deviation from SS', 'FontSize', 12, 'FontWeight', 'bold');
