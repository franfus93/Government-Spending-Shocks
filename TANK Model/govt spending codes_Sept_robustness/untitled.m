%% ---- Validation of Corollary 1: news-shock cumulative real rate ----
% Run this after stoch_simul. Do it once per regime (M and F parameter sets).

% indices / steady states
i_rr   = strmatch('rr',   M_.endo_names, 'exact');
i_ineq = strmatch('ineq', M_.endo_names, 'exact');
rrss   = oo_.steady_state(i_rr);
ineqss = oo_.steady_state(i_ineq);

% --- news-shock IRFs (field name = <var>_<shockname>) ---
rr_dev_lvl = oo_.irfs.rr_eg_news(:);        % level deviation of real rate
ineq_dev   = oo_.irfs.ineq_eg_news(:);      % level deviation of the ratio

% convert to analytical units (log/percent deviations)
rr_hat    = rr_dev_lvl ./ (1 + rrss);       % ~ percentage-point real-rate dev
ineq_hat  = ineq_dev   ./ ineqss;           % log-dev of Cs/Cb  == gamma^SH

% sanity: confirm N=4 news timing
ghat_news = oo_.irfs.ghat_eg_news(:);
fprintf('ghat (news) periods 1-6: '); fprintf('%.4f ', ghat_news(1:6)); fprintf('\n');
% expect ~0,0,0,0,>0,... -> announcement at t=1, implementation at t=5

% --- cumulate real rate, read inequality at announcement (t=1) ---
J   = numel(rr_hat);                        % irf=20; check tail below
S_J = sum(rr_hat(1:J));
if abs(rr_hat(end)) > 1e-4
    warning('Real-rate IRF not settled by horizon %d; increase irf= in stoch_simul.', J);
end
gamma0_actual = ineq_hat(1);                % impact = announcement effect

% --- scalar from calibration (READ FROM YOUR PARAM VALUES, don't hardcode) ---
sigma = 1;                                  % log utility
% chi = 1 + varphi*(1 - tauD/lambda); in your notation eta=varphi, and profit
% redistribution tau^D is governed by Omega/your profit-sharing -- see note below
eta  = M_.params(strmatch('varphi', M_.param_names,'exact'));
lam  = M_.params(strmatch('lambda', M_.param_names,'exact'));
tauD = 0;                                   % <-- set to your actual profit share to HtM
chi    = 1 + eta*(1 - tauD/lam);
scalar = sigma*(chi-1)/(1 - lam*chi);

gamma0_pred = scalar * S_J;

fprintf('S_J=%+.4f | pred=%+.4f | actual=%+.4f | share=pred/actual=%.2f\n', ...
        S_J, gamma0_pred, gamma0_actual, gamma0_pred/gamma0_actual);