function [T_order, T] = static_resid_tt(y, x, params, T_order, T)
if T_order >= 0
    return
end
T_order = 0;
if size(T, 1) < 4
    T = [T; NaN(4 - size(T, 1), 1)];
end
T(1) = (1+y(19))/y(10);
T(2) = 1/y(10);
T(3) = params(18)*y(6)^params(10);
T(4) = params(17)*y(5)^params(10);
end
