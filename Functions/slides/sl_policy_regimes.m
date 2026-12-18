function [pM, pF, R] = sl_policy_regimes(root, d)
% SL_POLICY_REGIMES  Monetary-fiscal policy regimes from Markov-switching policy rules, as in
%   Davig and Leeper (2006, 2011).
%   Monetary rule:  federal funds rate = a0 + a_pi inflation + a_y output gap
%   Fiscal rule:    federal surplus (% of GDP) = g0 + g_b debt(-1) (% of GDP) + g_y output gap
%   In each rule all coefficients and the variance switch between two regimes
%   (sl_ms_regression.m). Monetary policy is ACTIVE in the regime with the larger response to
%   inflation; fiscal policy is PASSIVE in the regime in which the surplus rises more with debt.
%   Inflation: PCE inflation over the last four quarters. Output gap: 100 x log real GDP less
%   its Hodrick-Prescott trend (lambda = 1600). The rules are estimated on Data/dataset.csv
%   from 1981Q1 to the last quarter of the data d.
%   pM   probability of the monetary-led mix (active monetary and passive fiscal policy)
%   pF   probability of the fiscal-led mix (passive monetary and active fiscal policy)
%        for the quarters of d. The two chains are independent, as in Davig and Leeper, so the
%        probabilities are products; they do not sum to one (the other two combinations).
%   R    the estimates: R.monetary, R.fiscal (coefficients: column 1 active monetary / passive
%        fiscal), R.pAM and R.pPF (probabilities of active monetary and of passive fiscal policy)
M = sl_read_csv(fullfile(root, 'Data', 'dataset.csv')); g = @(nm) sl_col(M, nm);
key = 4 * g('YEAR') + g('QUARTER'); last = 4 * d.YEAR(end) + d.QUARTER(end);
ok = find(~isnan(g('GDP')) & ~isnan(g('FED_FUNDS')) & ~isnan(g('SUR')) & ~isnan(g('DEBT')) & key <= last);
gdp = g('GDP'); gdp = gdp(ok); ff = g('FED_FUNDS'); ff = ff(ok); infl = g('INFL'); infl = infl(ok);
sur = g('SUR'); sur = sur(ok); debt = g('DEBT'); debt = debt(ok); key = key(ok);
T = numel(gdp); e = ones(T, 1);
K = spdiags([e, -2 * e, e], 0:2, T - 2, T);                % second differences
gap = gdp - (speye(T) + 1600 * (K' * K)) \ gdp;            % Hodrick-Prescott gap
pi4 = filter(ones(4, 1) / 4, 1, infl);
k = (5:T)'; c = ones(numel(k), 1);
[bm, sm, Pm, pm] = sl_ms_regression(ff(k), [c, pi4(k), gap(k)]);
[~, a] = max(bm(2, :)); pAM = pm(:, a);
[bf, sf, Pf, pf] = sl_ms_regression(sur(k), [c, debt(k - 1), gap(k)]);
[~, a2] = max(bf(2, :)); pPF = pf(:, a2);
R.monetary = struct('b', bm(:, [a, 3 - a]), 'sd', sm([a, 3 - a]), 'stay', [Pm(a, a), Pm(3 - a, 3 - a)]);
R.fiscal = struct('b', bf(:, [a2, 3 - a2]), 'sd', sf([a2, 3 - a2]), 'stay', [Pf(a2, a2), Pf(3 - a2, 3 - a2)]);
fprintf('monetary rule: federal funds rate on inflation and the output gap\n');
fprintf('  active:  constant %+.2f, inflation %+.2f, gap %+.2f (sd %.2f, probability of staying %.2f)\n', R.monetary.b(:, 1), R.monetary.sd(1), R.monetary.stay(1));
fprintf('  passive: constant %+.2f, inflation %+.2f, gap %+.2f (sd %.2f, probability of staying %.2f)\n', R.monetary.b(:, 2), R.monetary.sd(2), R.monetary.stay(2));
fprintf('fiscal rule: federal surplus on lagged debt and the output gap\n');
fprintf('  passive: constant %+.2f, debt %+.3f, gap %+.2f (sd %.2f, probability of staying %.2f)\n', R.fiscal.b(:, 1), R.fiscal.sd(1), R.fiscal.stay(1));
fprintf('  active:  constant %+.2f, debt %+.3f, gap %+.2f (sd %.2f, probability of staying %.2f)\n', R.fiscal.b(:, 2), R.fiscal.sd(2), R.fiscal.stay(2));
% line up with the quarters of d
[tf, loc] = ismember(4 * d.YEAR + d.QUARTER, key(k));
if ~all(tf), error('sl_policy_regimes:sample', 'The policy rules cannot be estimated for the whole sample'); end
R.pAM = pAM(loc); R.pPF = pPF(loc);
pM = R.pAM .* R.pPF; pF = (1 - R.pAM) .* (1 - R.pPF);
sp = @(z) spans(d, z);
fprintf('passive monetary policy (probability above 0.5): %d quarters: %s\n', sum(R.pAM < 0.5), sp(R.pAM < 0.5));
fprintf('active fiscal policy (probability above 0.5): %d quarters: %s\n', sum(R.pPF < 0.5), sp(R.pPF < 0.5));
fprintf('monetary-led mix (probability above 0.5): %d quarters: %s\n', sum(pM > 0.5), sp(pM > 0.5));
fprintf('fiscal-led mix (probability above 0.5): %d quarters: %s\n', sum(pF > 0.5), sp(pF > 0.5));
end

function s = spans(d, z)
% the runs of quarters in which z is true, as text
z = double(z(:)); a = find(diff([0; z]) == 1); b = find(diff([z; 0]) == -1); c = cell(1, numel(a));
for i = 1:numel(a), c{i} = sprintf('%dQ%d-%dQ%d', d.YEAR(a(i)), d.QUARTER(a(i)), d.YEAR(b(i)), d.QUARTER(b(i))); end
s = strjoin(c, ', ');
end
