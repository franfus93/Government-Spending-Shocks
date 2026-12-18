%% =========================================================
%  Full script: run both model versions and plot IRFs
% =========================================================

clear; close all; clc;

mod_filename = 'TANKcodes_March2026';   % your .mod file (without extension)

%% === Run version 0 ===
replace_macro(mod_filename, 0);
dynare(mod_filename, 'noclearall', 'nolog');
results_v0 = oo_;
save oo_modelv0.mat results_v0 M_ options_;

%% === Run version 1 ===
replace_macro(mod_filename, 1);
dynare(mod_filename, 'noclearall', 'nolog');
results_v1 = oo_;
save oo_modelv1.mat results_v1 M_ options_;

%% === Restore to version 0 (default) ===
replace_macro(mod_filename, 0);

%% === User input for plots ===
selected_vars = {'Y','Pai','C','N','G','tau','b','w','P','r','rr','ineq','Cs','Cb','logB'};
display_names = {'Output','Inflation','Consumption','Labour','Gov Spending','Taxes',...
    'Gov Borrowing','Wages','Profits','Nominal i','Real i','Inequality','Cs','Cb','Ab'};
shock1 = 'eg_news';

n_periods = options_.irf;
horizon = 0:n_periods-1;
n_rows = 6; n_cols = 3;
num_vars = length(selected_vars);

%% === Plotting ===
figure('Name','IRFs to eg shock (both versions)','NumberTitle','off');

for i = 1:num_vars
    varname = selected_vars{i};
    dispname = display_names{i};

    subplot(n_rows,n_cols,i); hold on;

    % Version 0
    try
        d0 = eval(['results_v0.irfs.', varname, '_', shock1, ';']);
        h0 = plot(horizon,d0,'b-','LineWidth',2);
    catch
        warning(['No IRF for ',varname,' in v0']);
    end

    % Version 1
    try
        d1 = eval(['results_v1.irfs.', varname, '_', shock1, ';']);
        h1 = plot(horizon,d1,'r--','LineWidth',2);
    catch
        warning(['No IRF for ',varname,' in v1']);
    end

    title(dispname,'FontSize',12); grid on;
    if i > (n_rows-1)*n_cols, xlabel('Periods'); end
    if i == num_vars
        legend([h0,h1],{'model\_version=0','model\_version=1'},...
               'Location','northeast','FontSize',10);
    end
end


%% === Helper function to swap macro ===
function replace_macro(mod_filename,val)
    txt = fileread([mod_filename '.mod']);
    txt = regexprep(txt,'@#define model_version\s*=\s*\d',...
                         ['@#define model_version = ' num2str(val)]);
    fid = fopen([mod_filename '.mod'],'w');
    fwrite(fid,txt);
    fclose(fid);
end
