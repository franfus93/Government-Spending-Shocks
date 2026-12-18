% make_cumr_figure.m
% Two-panel validation figure for Corollary 1.
% Run this TWICE (once per regime), each time right after stoch_simul, saving
% the three series; then plot both panels together. Simplest approach: run each
% regime's .mod, cache the series to a struct, then call the plotting block.
%
% ------------------------------------------------------------------
% STEP 1. After running the regime-M .mod (stoch_simul with irf>=150), execute:
%
%   M = cache_series(oo_, M_);
%   save('cumr_M.mat','M');
%
% STEP 2. After running the regime-F .mod, execute:
%
%   F = cache_series(oo_, M_);
%   save('cumr_F.mat','F');
%
% STEP 3. Then run the PLOT block at the bottom.
% ------------------------------------------------------------------

function s = cache_series(oo_, M_)
    i_rr = strmatch('rr', M_.endo_names, 'exact');
    rrss = oo_.steady_state(i_rr);
    s.nom = oo_.irfs.r_eg_news(:)  ./ (1 + rrss);   % nominal-rate deviation
    s.real = oo_.irfs.rr_eg_news(:) ./ (1 + rrss);   % ex-ante real-rate deviation
    s.cum = cumsum(s.real);                          % cumulative real rate
    s.Sinf = s.cum(end);                             % plateau = sufficient statistic
end

%=================== PLOT BLOCK (run after caching both) ===================
load('cumr_M.mat'); load('cumr_F.mat');

Timp = 5;            % implementation period (announcement at t=1, N=4)
Tmax = 40;           % truncate x-axis; sum still computed over full horizon
scalar = 1*(2-1)/(1-0.35*2);   % sigma(chi-1)/(1-lambda*chi) = 3.3333

figure('Units','centimeters','Position',[2 2 24 10]);

% ---- Regime M ----
subplot(1,2,1); hold on; box on;
plot(1:Tmax, M.nom(1:Tmax),  'b-',  'LineWidth',1.4);
plot(1:Tmax, M.real(1:Tmax), 'r--', 'LineWidth',1.4);
plot(1:Tmax, M.cum(1:Tmax),  'k-',  'LineWidth',2.0);
yline(0,'Color',[.6 .6 .6]);
xline(Timp,'k:','implementation','LabelVerticalAlignment','bottom',...
      'LabelOrientation','horizontal','FontSize',8);
yline(M.Sinf,'k-.','Alpha',0.4);
text(Tmax*0.55, M.Sinf+0.006, sprintf('$\\sum_j E_0 r_j = %.3f$',M.Sinf),...
     'Interpreter','latex','FontSize',9);
title('Regime M','FontWeight','bold'); xlabel('Periods');
ylabel('Deviation from SS');
legend({'Nominal','Real','Cumulative real'},'Location','southeast','Box','off');
xlim([1 Tmax]);

% ---- Regime F ---- (own y-scale: magnitudes are large)
subplot(1,2,2); hold on; box on;
plot(1:Tmax, F.nom(1:Tmax),  'b-',  'LineWidth',1.4);
plot(1:Tmax, F.real(1:Tmax), 'r--', 'LineWidth',1.4);
plot(1:Tmax, F.cum(1:Tmax),  'k-',  'LineWidth',2.0);
yline(0,'Color',[.6 .6 .6]);
xline(Timp,'k:','implementation','LabelVerticalAlignment','bottom',...
      'LabelOrientation','horizontal','FontSize',8);
yline(F.Sinf,'k-.','Alpha',0.4);
text(Tmax*0.30, F.Sinf-0.25, sprintf('$\\sum_j E_0 r_j = %.3f$',F.Sinf),...
     'Interpreter','latex','FontSize',9);
title('Regime F','FontWeight','bold'); xlabel('Periods');
xlim([1 Tmax]);

% export
set(gcf,'PaperPositionMode','auto');
print(gcf,'Figures/cumulative-realrate','-djpeg','-r300');

%---------- optional: print the validation table to console ----------
scalar = 1*(2-1)/(1-0.35*2);
for R = {M,F}
  s = R{1};
  fprintf('S_inf=%+.4f  pred=%+.4f  (scalar=%.3f)\n', s.Sinf, scalar*s.Sinf, scalar);
end
