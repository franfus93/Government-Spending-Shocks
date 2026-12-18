function [residual, g1] = dynamic_resid_g1(T, y, x, params, steady_state, it_, T_flag)
% function [residual, g1] = dynamic_resid_g1(T, y, x, params, steady_state, it_, T_flag)
%
% Wrapper function automatically created by Dynare
%

    if T_flag
        T = TANKcodes_march2026_alpTax.dynamic_g1_tt(T, y, x, params, steady_state, it_);
    end
    residual = TANKcodes_march2026_alpTax.dynamic_resid(T, y, x, params, steady_state, it_, false);
    g1       = TANKcodes_march2026_alpTax.dynamic_g1(T, y, x, params, steady_state, it_, false);

end
