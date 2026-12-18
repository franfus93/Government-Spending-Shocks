function [residual, g1] = static_resid_g1(T, y, x, params, T_flag)
% function [residual, g1] = static_resid_g1(T, y, x, params, T_flag)
%
% Wrapper function automatically created by Dynare
%

    if T_flag
        T = TANKcodes_march2026_alpTax.static_g1_tt(T, y, x, params);
    end
    residual = TANKcodes_march2026_alpTax.static_resid(T, y, x, params, false);
    g1       = TANKcodes_march2026_alpTax.static_g1(T, y, x, params, false);

end
