function [T_order, T] = dynamic_resid_tt(y, x, params, steady_state, T_order, T)
if T_order >= 0
    return
end
T_order = 0;
if size(T, 1) < 4
    T = [T; NaN(4 - size(T, 1), 1)];
end
T(1) = y(39)/y(75);
T(2) = 1/y(82);
T(3) = params(19)*y(42)^params(11);
T(4) = params(18)*y(41)^params(11);
end
