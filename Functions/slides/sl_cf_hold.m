function [cf, e] = sl_cf_hold(base, pol, k)
% SL_CF_HOLD  Counterfactual responses with one variable held at zero (Sims and Zha, 2006).
%   base  responses to the shock of interest, (draw, horizon, variable)
%   pol   responses to the policy shock used to offset it, same size
%   k     index of the variable held at zero at every horizon
%   cf    counterfactual responses;  e  the policy shocks needed, (draw, horizon), in standard deviations
%   At each horizon h a policy shock e(h) is added so that the response of variable k is zero:
%   cf(h) = base(h) + sum_{j<=h} pol(h-j) * e(j).
[D, H, n] = size(base);
cf = base; e = zeros(D, H);
for h = 1:H
    e(:, h) = -cf(:, h, k) ./ pol(:, 1, k);
    for s = h:H
        cf(:, s, :) = cf(:, s, :) + pol(:, s - h + 1, :) .* repmat(e(:, h), [1, 1, n]);
    end
end
end
