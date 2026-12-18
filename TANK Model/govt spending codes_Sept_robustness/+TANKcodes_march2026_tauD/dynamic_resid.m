function residual = dynamic_resid(T, y, x, params, steady_state, it_, T_flag)
% function residual = dynamic_resid(T, y, x, params, steady_state, it_, T_flag)
%
% File created by Dynare Preprocessor from .mod file
%
% Inputs:
%   T             [#temp variables by 1]     double   vector of temporary terms to be filled by function
%   y             [#dynamic variables by 1]  double   vector of endogenous variables in the order stored
%                                                     in M_.lead_lag_incidence; see the Manual
%   x             [nperiods by M_.exo_nbr]   double   matrix of exogenous variables (in declaration order)
%                                                     for all simulation periods
%   steady_state  [M_.endo_nbr by 1]         double   vector of steady state values
%   params        [M_.param_nbr by 1]        double   vector of parameter values in declaration order
%   it_           scalar                     double   time period for exogenous variables for which
%                                                     to evaluate the model
%   T_flag        boolean                    boolean  flag saying whether or not to calculate temporary terms
%
% Output:
%   residual
%

if T_flag
    T = TANKcodes_march2026_tauD.dynamic_resid_tt(T, y, x, params, steady_state, it_);
end
residual = zeros(36, 1);
    residual(1) = (y(12)+y(26)+params(26)*y(22)) - (params(26)*(y(22)+(1-params(2))*y(23))+(1+y(3))/y(19)*y(1)+y(20)*y(15)-y(41));
    residual(2) = (params(21)*(1+y(28))*T(1)*T(2)) - (1);
    residual(3) = (y(22)) - (params(21)*T(1)*(y(48)+y(49)));
    residual(4) = (y(12)*T(3)) - (y(20));
residual(5) = y(17);
    residual(6) = (T(4)*y(11)) - (y(20));
    residual(7) = (y(29)) - (y(16));
    residual(8) = (y(21)) - (y(20));
    residual(9) = (y(19)*(y(19)-1)) - (params(21)*T(1)*y(47)*(y(47)-1)+y(16)*params(12)/params(44)*(y(21)-(params(12)-1)/params(12)));
    residual(10) = (y(23)) - (y(29)-y(20)*y(16));
    residual(11) = (y(27)) - ((1+y(3))/y(19)*y(2)+y(24)-y(25));
    residual(12) = (y(37)) - ((y(25)-params(57))/params(57));
    residual(13) = (y(37)) - (params(13)*y(5)+params(59)*y(32));
    residual(14) = (y(13)) - (y(11)*params(15)+y(12)*(1-params(15)));
    residual(15) = (y(16)) - (y(14)*params(15)+y(15)*(1-params(15)));
    residual(16) = (y(25)) - (params(15)*y(40)+y(41)*(1-params(15)));
    residual(17) = (y(40)) - (y(25)*params(1)/params(15));
    residual(18) = (y(29)) - (y(24)+y(13));
residual(19) = y(18);
    residual(20) = (y(31)) - ((1+y(28))/y(47)-1);
    residual(21) = (y(32)) - ((y(24)-params(47))/params(47));
    residual(22) = (y(33)) - ((y(27)-params(46))/params(46));
    residual(23) = (y(34)) - (y(11)/y(12));
    residual(24) = (y(32)) - (params(38)*y(4)+x(it_, 1)+y(9));
    residual(25) = (log((1+y(28))/(1+params(29)))) - (params(61)*log((1+y(3))/(1+params(29)))+(1-params(61))*(params(5)*log(y(19)/params(25))+params(60)*log(y(29)/params(43))));
residual(26) = y(30);
    residual(27) = (y(27)) - (y(26)*(1-params(15)));
    residual(28) = (y(35)) - (y(14)/y(15));
    residual(29) = (y(36)) - (y(12)/y(11));
residual(30) = y(38);
residual(31) = y(39);
    residual(32) = (y(10)) - (log(y(27)));
    residual(33) = (y(42)) - (x(it_, 2));
    residual(34) = (y(43)) - (y(6));
    residual(35) = (y(44)) - (y(7));
    residual(36) = (y(45)) - (y(8));

end
