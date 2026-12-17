function p = sl_fcdf(x, d1, d2)
% SL_FCDF  F distribution function, through the incomplete beta function (no toolbox needed).
if x <= 0, p = 0; return; end
p = betainc(d1 * x / (d1 * x + d2), d1 / 2, d2 / 2);
end
