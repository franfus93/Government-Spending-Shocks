function residual = static_resid(T, y, x, params, T_flag)
% function residual = static_resid(T, y, x, params, T_flag)
%
% File created by Dynare Preprocessor from .mod file
%
% Inputs:
%   T         [#temp variables by 1]  double   vector of temporary terms to be filled by function
%   y         [M_.endo_nbr by 1]      double   vector of endogenous variables in declaration order
%   x         [M_.exo_nbr by 1]       double   vector of exogenous variables in declaration order
%   params    [M_.param_nbr by 1]     double   vector of parameter values in declaration order
%                                              to evaluate the model
%   T_flag    boolean                 boolean  flag saying whether or not to calculate temporary terms
%
% Output:
%   residual
%

if T_flag
    T = TANKcodes_march2026_alpTax.static_resid_tt(T, y, x, params);
end
residual = zeros(36, 1);
    residual(1) = (y(3)+y(17)+params(25)*y(13)) - (params(25)*(y(13)+(1-params(1))*y(14))+y(17)*T(1)+y(11)*y(6)-y(32));
    residual(2) = ((1+y(19))*params(20)*T(2)) - (1);
    residual(3) = (y(13)) - (params(20)*(y(13)+y(14)));
    residual(4) = (y(3)*T(3)) - (y(11));
residual(5) = y(8);
    residual(6) = (T(4)*y(2)) - (y(11));
    residual(7) = (y(20)) - (y(7));
    residual(8) = (y(12)) - (y(11));
    residual(9) = (y(10)*(y(10)-1)) - (params(20)*y(10)*(y(10)-1)+y(7)*params(11)/params(43)*(y(12)-(params(11)-1)/params(11)));
    residual(10) = (y(14)) - (y(20)-y(11)*y(7));
    residual(11) = (y(18)) - (T(1)*y(18)+y(15)-y(16));
    residual(12) = (y(28)) - ((y(16)-params(56))/params(56));
    residual(13) = (y(28)) - (params(12)*y(24)+params(58)*y(23));
    residual(14) = (y(4)) - (y(2)*params(14)+y(3)*(1-params(14)));
    residual(15) = (y(7)) - (y(5)*params(14)+y(6)*(1-params(14)));
    residual(16) = (y(16)) - (params(14)*y(31)+y(32)*(1-params(14)));
    residual(17) = (y(31)) - (y(16));
    residual(18) = (y(20)) - (y(15)+y(4));
residual(19) = y(9);
    residual(20) = (y(22)) - (T(1)-1);
    residual(21) = (y(23)) - ((y(15)-params(46))/params(46));
    residual(22) = (y(24)) - ((y(18)-params(45))/params(45));
    residual(23) = (y(25)) - (y(2)/y(3));
    residual(24) = (y(23)) - (y(23)*params(37)+x(1)+y(36));
    residual(25) = (log((1+y(19))/(1+params(28)))) - (log((1+y(19))/(1+params(28)))*params(60)+(1-params(60))*(params(4)*log(y(10)/params(24))+params(59)*log(y(20)/params(42))));
residual(26) = y(21);
    residual(27) = (y(18)) - (y(17)*(1-params(14)));
    residual(28) = (y(26)) - (y(5)/y(6));
    residual(29) = (y(27)) - (y(3)/y(2));
residual(30) = y(29);
residual(31) = y(30);
    residual(32) = (y(1)) - (log(y(18)));
    residual(33) = (y(33)) - (x(2));
    residual(34) = (y(34)) - (y(33));
    residual(35) = (y(35)) - (y(34));
    residual(36) = (y(36)) - (y(35));

end
