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
    T = TANKcodes_march2026_tauD.static_resid_tt(T, y, x, params);
end
residual = zeros(36, 1);
    residual(1) = (y(3)+y(17)+params(26)*y(13)) - (params(26)*(y(13)+(1-params(2))*y(14))+y(17)*T(1)+y(11)*y(6)-y(32));
    residual(2) = ((1+y(19))*params(21)*T(2)) - (1);
    residual(3) = (y(13)) - (params(21)*(y(13)+y(14)));
    residual(4) = (y(3)*T(3)) - (y(11));
residual(5) = y(8);
    residual(6) = (T(4)*y(2)) - (y(11));
    residual(7) = (y(20)) - (y(7));
    residual(8) = (y(12)) - (y(11));
    residual(9) = (y(10)*(y(10)-1)) - (params(21)*y(10)*(y(10)-1)+y(7)*params(12)/params(44)*(y(12)-(params(12)-1)/params(12)));
    residual(10) = (y(14)) - (y(20)-y(11)*y(7));
    residual(11) = (y(18)) - (T(1)*y(18)+y(15)-y(16));
    residual(12) = (y(28)) - ((y(16)-params(57))/params(57));
    residual(13) = (y(28)) - (params(13)*y(24)+params(59)*y(23));
    residual(14) = (y(4)) - (y(2)*params(15)+y(3)*(1-params(15)));
    residual(15) = (y(7)) - (y(5)*params(15)+y(6)*(1-params(15)));
    residual(16) = (y(16)) - (params(15)*y(31)+y(32)*(1-params(15)));
    residual(17) = (y(31)) - (y(16)*params(1)/params(15));
    residual(18) = (y(20)) - (y(15)+y(4));
residual(19) = y(9);
    residual(20) = (y(22)) - (T(1)-1);
    residual(21) = (y(23)) - ((y(15)-params(47))/params(47));
    residual(22) = (y(24)) - ((y(18)-params(46))/params(46));
    residual(23) = (y(25)) - (y(2)/y(3));
    residual(24) = (y(23)) - (y(23)*params(38)+x(1)+y(36));
    residual(25) = (log((1+y(19))/(1+params(29)))) - (log((1+y(19))/(1+params(29)))*params(61)+(1-params(61))*(params(5)*log(y(10)/params(25))+params(60)*log(y(20)/params(43))));
residual(26) = y(21);
    residual(27) = (y(18)) - (y(17)*(1-params(15)));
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
