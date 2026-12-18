function g1 = dynamic_g1(T, y, x, params, steady_state, it_, T_flag)
% function g1 = dynamic_g1(T, y, x, params, steady_state, it_, T_flag)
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
%   g1
%

if T_flag
    T = TANKcodes_march2026_tauD.dynamic_g1_tt(T, y, x, params, steady_state, it_);
end
g1 = zeros(36, 51);
g1(1,12)=1;
g1(1,15)=(-y(20));
g1(1,19)=(-(y(1)*(-(1+y(3)))/(y(19)*y(19))));
g1(1,20)=(-y(15));
g1(1,23)=(-(params(26)*(1-params(2))));
g1(1,1)=(-((1+y(3))/y(19)));
g1(1,26)=1;
g1(1,3)=(-(y(1)*1/y(19)));
g1(1,41)=1;
g1(2,12)=T(2)*params(21)*(1+y(28))*1/y(46);
g1(2,46)=T(2)*params(21)*(1+y(28))*(-y(12))/(y(46)*y(46));
g1(2,47)=params(21)*(1+y(28))*T(1)*(-1)/(y(47)*y(47));
g1(2,28)=T(2)*params(21)*T(1);
g1(3,12)=(-((y(48)+y(49))*params(21)*1/y(46)));
g1(3,46)=(-((y(48)+y(49))*params(21)*(-y(12))/(y(46)*y(46))));
g1(3,22)=1;
g1(3,48)=(-(params(21)*T(1)));
g1(3,49)=(-(params(21)*T(1)));
g1(4,12)=T(3);
g1(4,15)=y(12)*params(19)*getPowerDeriv(y(15),params(11),1);
g1(4,20)=(-1);
g1(5,17)=1;
g1(6,11)=T(4);
g1(6,14)=y(11)*params(18)*getPowerDeriv(y(14),params(11),1);
g1(6,20)=(-1);
g1(7,16)=(-1);
g1(7,29)=1;
g1(8,20)=(-1);
g1(8,21)=1;
g1(9,12)=(-(params(21)*(y(47)-1)*y(47)*1/y(46)));
g1(9,46)=(-(params(21)*(y(47)-1)*y(47)*(-y(12))/(y(46)*y(46))));
g1(9,16)=(-((y(21)-(params(12)-1)/params(12))*params(12)/params(44)));
g1(9,19)=y(19)+y(19)-1;
g1(9,47)=(-(params(21)*(T(1)*y(47)+T(1)*(y(47)-1))));
g1(9,21)=(-(y(16)*params(12)/params(44)));
g1(10,16)=y(20);
g1(10,20)=y(16);
g1(10,23)=1;
g1(10,29)=(-1);
g1(11,19)=(-(y(2)*(-(1+y(3)))/(y(19)*y(19))));
g1(11,24)=(-1);
g1(11,25)=1;
g1(11,2)=(-((1+y(3))/y(19)));
g1(11,27)=1;
g1(11,3)=(-(y(2)*1/y(19)));
g1(12,25)=(-(1/params(57)));
g1(12,37)=1;
g1(13,32)=(-params(59));
g1(13,5)=(-params(13));
g1(13,37)=1;
g1(14,11)=(-params(15));
g1(14,12)=(-(1-params(15)));
g1(14,13)=1;
g1(15,14)=(-params(15));
g1(15,15)=(-(1-params(15)));
g1(15,16)=1;
g1(16,25)=1;
g1(16,40)=(-params(15));
g1(16,41)=(-(1-params(15)));
g1(17,25)=(-(params(1)/params(15)));
g1(17,40)=1;
g1(18,13)=(-1);
g1(18,24)=(-1);
g1(18,29)=1;
g1(19,18)=1;
g1(20,47)=(-((-(1+y(28)))/(y(47)*y(47))));
g1(20,28)=(-T(2));
g1(20,31)=1;
g1(21,24)=(-(1/params(47)));
g1(21,32)=1;
g1(22,27)=(-(1/params(46)));
g1(22,33)=1;
g1(23,11)=(-(1/y(12)));
g1(23,12)=(-((-y(11))/(y(12)*y(12))));
g1(23,34)=1;
g1(24,4)=(-params(38));
g1(24,32)=1;
g1(24,50)=(-1);
g1(24,9)=(-1);
g1(25,19)=(-((1-params(61))*params(5)*1/params(25)/(y(19)/params(25))));
g1(25,3)=(-(params(61)*1/(1+params(29))/((1+y(3))/(1+params(29)))));
g1(25,28)=1/(1+params(29))/((1+y(28))/(1+params(29)));
g1(25,29)=(-((1-params(61))*params(60)*1/params(43)/(y(29)/params(43))));
g1(26,30)=1;
g1(27,26)=(-(1-params(15)));
g1(27,27)=1;
g1(28,14)=(-(1/y(15)));
g1(28,15)=(-((-y(14))/(y(15)*y(15))));
g1(28,35)=1;
g1(29,11)=(-((-y(12))/(y(11)*y(11))));
g1(29,12)=(-(1/y(11)));
g1(29,36)=1;
g1(30,38)=1;
g1(31,39)=1;
g1(32,10)=1;
g1(32,27)=(-(1/y(27)));
g1(33,51)=(-1);
g1(33,42)=1;
g1(34,6)=(-1);
g1(34,43)=1;
g1(35,7)=(-1);
g1(35,44)=1;
g1(36,8)=(-1);
g1(36,45)=1;

end
