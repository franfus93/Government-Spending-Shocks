% ============================================================
% Figure 7: Validating Corollary 1 — cumulative real-rate response
% Formatting matched to the main IRF figure script.
%
% WORKFLOW (run in this order):
%   1. Run the regime-F .mod, then run the "CACHE F" block below.
%   2. Run the regime-M .mod, then run the "CACHE M" block below.
%   3. Run the "PLOT" block.
% Each cache block reads oo_/M_ from the CURRENT workspace, so it must be
% run immediately after that regime's Dynare run, with nothing in between.
% ============================================================

%% ---------- CACHE F (run right after the regime-F .mod) ----------
i_rr   = strmatch('rr', M_.endo_names, 'exact');
rrss   = oo_.steady_state(i_rr);
F.nom  = oo_.irfs.r_eg_news(:)  / (1 + rrss);
F.real = oo_.irfs.rr_eg_news(:) / (1 + rrss);
F.cum  = cumsum(F.real);
F.Sinf = F.cum(end);
save('cumr_F.mat','F');
fprintf('F cached: Sinf = %+.4f\n', F.Sinf);   % expect NEGATIVE

%% ---------- CACHE M (run right after the regime-M .mod) ----------
i_rr   = strmatch('rr', M_.endo_names, 'exact');
rrss   = oo_.steady_state(i_rr);
M.nom  = oo_.irfs.r_eg_news(:)  / (1 + rrss);
M.real = oo_.irfs.rr_eg_news(:) / (1 + rrss);
M.cum  = cumsum(M.real);
M.Sinf = M.cum(end);
save('cumr_M.mat','M');
fprintf('M cached: Sinf = %+.4f\n', M.Sinf);   % expect POSITIVE

%% ---------- PLOT (run after both are cached) ----------
% If starting fresh: clear; load('cumr_M.mat'); load('cumr_F.mat');

% === USER INPUT ===
Timp  = 5;          % implementation period (announcement t=1, N=4)
Tmax  = 40;         % x-axis cutoff (sum already computed over full horizon)
horizon = (0:Tmax-1)';

% Colours matched to the IRF script
color_nom  = [0.2 0.4 0.8];    % professional blue  (nominal)
color_real = [0.9 0.2 0.2];    % professional red   (real)
color_cum  = [0.15 0.15 0.15]; % near-black         (cumulative real)

regimes   = {M, F};
reg_names = {'Regime M', 'Regime F'};

figure('Name','Fig 7: Cumulative real rate','NumberTitle','off');
set(gcf, 'Units','inches','Position',[0.5 0.5 12 5.5]);
set(gcf, 'Color','white');

legHandles = [];
for k = 1:2
    s  = regimes{k};
    ax = subplot(1, 2, k);
    hold on;
    set(ax, 'Color', [0.98 0.98 0.98]);

    h1 = plot(horizon, s.nom(1:Tmax),  'Color', color_nom,  'LineWidth', 2.5, 'LineStyle', '-');
    h2 = plot(horizon, s.real(1:Tmax), 'Color', color_real, 'LineWidth', 2.5, 'LineStyle', '--');
    h3 = plot(horizon, s.cum(1:Tmax),  'Color', color_cum,  'LineWidth', 2.5, 'LineStyle', '-');
    if k == 1
        legHandles = [h1 h2 h3];
    end

    % grid styling (matched)
    grid on;
    set(ax, 'GridLineStyle', ':', 'GridColor', [0.7 0.7 0.7], 'GridAlpha', 0.4);

    % zero line (matched)
    yline(0, 'Color', [0.3 0.3 0.3], 'LineWidth', 0.8, 'LineStyle', '-', 'Alpha', 0.5);

    % implementation marker
    xline(Timp-1, 'Color', [0.3 0.3 0.3], 'LineWidth', 1.0, 'LineStyle', ':');

    xlim([0, Tmax-1]);
    title(reg_names{k}, 'FontSize', 14, 'FontWeight', 'bold');
    if k == 1
        ylabel('Deviation from SS', 'FontSize', 12);
    end
    xlabel('Periods', 'FontSize', 12);
    set(ax, 'FontSize', 11, 'FontName', 'Arial');
    set(ax, 'XMinorGrid', 'off', 'YMinorGrid', 'off');

    if k == 2
        last_ax = ax;
    end
    hold off;
end

% legend on the right panel (matched styling)
leg = legend(last_ax, legHandles, {'Nominal rate', 'Real rate', 'Cumulative real rate'}, ...
             'Location', 'southeast', 'FontSize', 12);
set(leg, 'Box', 'on', 'LineWidth', 0.8, 'EdgeColor', [0.3 0.3 0.3]);

% export (matched: JPG, 600 dpi, Figures/ folder)
figures_folder = 'Figures';
if ~isfolder(figures_folder)
    mkdir(figures_folder);
end
print(gcf, fullfile(figures_folder, 'cumulative-realrate.jpg'), '-djpeg', '-r600');