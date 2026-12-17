%% counterfactual_monetary.m  -  The news shock when monetary policy does not respond
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  In the model, spending news raises inequality because monetary policy responds: the expected
%  real rate rises. This script asks what the estimated VAR implies when that response is removed.
%  Following Sims and Zha (2006), a sequence of monetary policy shocks is added to the news shock
%  so that the policy rate does not move at any horizon; the other responses are recomputed.
%
%  The monetary policy shock is the recursive innovation to the fed funds rate. The news and
%  surprise shocks are ordered first, so they are the same as in slides_bvar.m whatever the
%  order of the remaining variables.
%
%  Cases
%    1  slide BVAR, fed funds rate held fixed
%    2  as 1, fed funds rate ordered before the bond yield
%    3  slide FAVAR (no bond yield, three FRED-QD factors), fed funds rate held fixed
%    4  BVAR with the real rate (fed funds less year-on-year PCE inflation) in place of the bond
%       yield: the real rate held fixed
%
%  Output: Tables/counterfactual_monetary.csv, Figures/counterfactual_monetary_<case>.png,
%          Figures/counterfactual_monetary_shock_<case>.png (responses to the monetary shock itself)
%
%  Run from the repository root:  >> counterfactual_monetary
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'));
INEQUALITY = 'cex';               % inequality series: 'cex' = rebuilt from the survey (cex_inequality.m), 'data' = those in Data/data.xlsx
sl_inequality_source(INEQUALITY);
cfg = sl_check_config(root);
sl_set_seed(2030);
SD = 'C_SD_LNCONS_SA'; CC = 'CSCICP03USM665S';

d0 = sl_load_data(root, 0); d3 = sl_load_data(root, 3);
d0.RR_yoy = d0.FED_FUNDS - d0.YOY_PCE; dr = sl_subset(d0, ~isnan(d0.RR_yoy));

%        tag            data  extras                                        factors  held        description
CASES = {'bvar',        d0,   {'SUR', 'x10YBOND', 'FED_FUNDS', CC},         0, 'FED_FUNDS', 'BVAR, fed funds rate fixed'; ...
         'bvar_order',  d0,   {'SUR', 'FED_FUNDS', 'x10YBOND', CC},         0, 'FED_FUNDS', 'BVAR, fed funds before bond yield, fed funds rate fixed'; ...
         'favar',       d3,   {'SUR', 'FED_FUNDS', CC},                     3, 'FED_FUNDS', 'FAVAR, fed funds rate fixed'; ...
         'realrate',    dr,   {'SUR', 'FED_FUNDS', 'RR_yoy', CC},           0, 'RR_yoy',    'BVAR with real rate, real rate fixed'};

rows = {};
for c = 1:size(CASES, 1)
    [tag, d, extras, nf, held, desc] = CASES{c, :};
    cols = sl_cols(extras, SD, 'F_cl', {}, nf);
    y = zeros(numel(d.YEAR), numel(cols));
    for j = 1:numel(cols), y(:, j) = d.(cols{j}); end
    irf = sl_minnesota_irf(y, cfg);
    news = irf(:, :, :, strcmp(cols, 'F_cl'));
    mon  = irf(:, :, :, strcmp(cols, 'FED_FUNDS'));
    [cf, e] = sl_cf_hold(news, mon, find(strcmp(cols, held)));
    fprintf('\n%s\n', desc);

    % the monetary shock itself: does it look like a monetary contraction?
    show = {'FED_FUNDS', 'GDP', 'C_ndsv', SD};
    pm = cell(1, 4); lm = pm;
    for v = 1:4, pm{v} = sl_get(mon, cols, show{v}); lm{v} = sl_label(show{v}); sl_report(['monetary shock: ' lm{v}], pm{v}); end
    sl_figure(pm, lm, fullfile(cfg.out, sprintf('counterfactual_monetary_shock_%s.png', tag)));

    % estimated against counterfactual responses to the news shock
    vars = {'FEDGOV', 'GDP', 'C_ndsv', 'FED_FUNDS', SD};
    if any(strcmp(cols, 'x10YBOND')), vars = [vars, {'x10YBOND'}]; end %#ok<AGROW>
    if any(strcmp(cols, 'RR_yoy')), vars = [vars, {'RR_yoy'}]; end %#ok<AGROW>
    for v = 1:numel(vars)
        b = sl_get(news, cols, vars{v}); k = sl_get(cf, cols, vars{v});
        qb = sl_pctile(b, [16 50 84]); qk = sl_pctile(k, [16 50 84]);
        b1 = sum(b(:, 1:5), 2); k1 = sum(k(:, 1:5), 2); b2 = sum(b(:, 1:9), 2); k2 = sum(k(:, 1:9), 2);
        r = struct('case_name', desc, 'variable', vars{v});
        r.est_q0 = qb(2, 1); r.cf_q0 = qk(2, 1);
        r.est_q4 = qb(2, 5); r.est_q4_lo = qb(1, 5); r.est_q4_hi = qb(3, 5);
        r.cf_q4 = qk(2, 5);  r.cf_q4_lo = qk(1, 5);  r.cf_q4_hi = qk(3, 5);
        r.est_q8 = qb(2, 9); r.cf_q8 = qk(2, 9);
        r.est_cum_year1 = median(b1); r.cf_cum_year1 = median(k1);
        r.est_cum_2y = median(b2);    r.cf_cum_2y = median(k2);
        r.P_est_positive_year1 = mean(b1 > 0); r.P_cf_positive_year1 = mean(k1 > 0);
        r.P_cf_below_est_year1 = mean(k1 < b1); r.P_cf_below_est_2y = mean(k2 < b2);
        rows{end+1} = r; %#ok<SAGROW>
        fprintf('  %-22s year 1, cumulated: estimated %+.3f, counterfactual %+.3f, P(counterfactual lower) %.2f | 2 years: %+.3f, %+.3f, %.2f\n', ...
            sl_label(vars{v}), r.est_cum_year1, r.cf_cum_year1, r.P_cf_below_est_year1, r.est_cum_2y, r.cf_cum_2y, r.P_cf_below_est_2y);
    end
    % how large are the monetary shocks needed (in standard deviations)? Small values mean a modest intervention
    ae = abs(e);
    fprintf('  monetary shocks needed: at impact %.2f sd (median), largest over the horizon %.2f sd (median across draws), mean absolute %.2f sd\n', ...
        median(ae(:, 1)), median(max(ae, [], 2)), median(mean(ae, 2)));
    r = struct('case_name', desc, 'variable', 'monetary shocks needed (sd): impact, largest, mean absolute');
    f = fieldnames(rows{end});
    for j = 3:numel(f), r.(f{j}) = NaN; end
    r.est_q0 = median(ae(:, 1)); r.est_q4 = median(max(ae, [], 2)); r.est_q8 = median(mean(ae, 2));
    rows{end+1} = r; %#ok<SAGROW>

    pv = {held, 'C_ndsv', SD}; lb = cell(1, 3); pb = lb; pk = lb;
    if any(strcmp(cols, 'x10YBOND')), pv = {held, 'x10YBOND', 'C_ndsv', SD}; end
    for v = 1:numel(pv), pb{v} = sl_get(news, cols, pv{v}); pk{v} = sl_get(cf, cols, pv{v}); lb{v} = sl_label(pv{v}); end
    lb = strrep(lb, 'RR_yoy', 'Real Rate (Fed Funds - Inflation)');
    sl_cf_figure(pb, pk, lb, fullfile(cfg.out, sprintf('counterfactual_monetary_%s.png', tag)));
end
sl_write_table(fullfile(cfg.tables, 'counterfactual_monetary.csv'), rows);
