function [T_order, T] = static_g1_tt(y, x, params, T_order, T)
if T_order >= 1
    return
end
[T_order, T] = TANKcodes_march2026_tauD.sparse.static_resid_tt(y, x, params, T_order, T);
T_order = 1;
if size(T, 1) < 6
    T = [T; NaN(6 - size(T, 1), 1)];
end
T(5) = (-(1+y(19)))/(y(10)*y(10));
T(6) = 1/(1+params(29))/((1+y(19))/(1+params(29)));
end
