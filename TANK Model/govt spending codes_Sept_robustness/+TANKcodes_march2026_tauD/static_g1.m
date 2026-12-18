function g1 = static_g1(T, y, x, params, T_flag)
% function g1 = static_g1(T, y, x, params, T_flag)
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
%   g1
%

if T_flag
    T = TANKcodes_march2026_tauD.static_g1_tt(T, y, x, params);
end
g1 = zeros(36, 36);
g1(1,3)=1;
g1(1,6)=(-y(11));
g1(1,10)=(-(y(17)*T(5)));
g1(1,11)=(-y(6));
g1(1,14)=(-(params(26)*(1-params(2))));
g1(1,17)=1-T(1);
g1(1,19)=(-(y(17)*T(2)));
g1(1,32)=1;
g1(2,10)=(1+y(19))*params(21)*(-1)/(y(10)*y(10));
g1(2,19)=params(21)*T(2);
g1(3,13)=1-params(21);
g1(3,14)=(-params(21));
g1(4,3)=T(3);
g1(4,6)=y(3)*params(19)*getPowerDeriv(y(6),params(11),1);
g1(4,11)=(-1);
g1(5,8)=1;
g1(6,2)=T(4);
g1(6,5)=y(2)*params(18)*getPowerDeriv(y(5),params(11),1);
g1(6,11)=(-1);
g1(7,7)=(-1);
g1(7,20)=1;
g1(8,11)=(-1);
g1(8,12)=1;
g1(9,7)=(-((y(12)-(params(12)-1)/params(12))*params(12)/params(44)));
g1(9,10)=y(10)+y(10)-1-params(21)*(y(10)+y(10)-1);
g1(9,12)=(-(y(7)*params(12)/params(44)));
g1(10,7)=y(11);
g1(10,11)=y(7);
g1(10,14)=1;
g1(10,20)=(-1);
g1(11,10)=(-(y(18)*T(5)));
g1(11,15)=(-1);
g1(11,16)=1;
g1(11,18)=1-T(1);
g1(11,19)=(-(T(2)*y(18)));
g1(12,16)=(-(1/params(57)));
g1(12,28)=1;
g1(13,23)=(-params(59));
g1(13,24)=(-params(13));
g1(13,28)=1;
g1(14,2)=(-params(15));
g1(14,3)=(-(1-params(15)));
g1(14,4)=1;
g1(15,5)=(-params(15));
g1(15,6)=(-(1-params(15)));
g1(15,7)=1;
g1(16,16)=1;
g1(16,31)=(-params(15));
g1(16,32)=(-(1-params(15)));
g1(17,16)=(-(params(1)/params(15)));
g1(17,31)=1;
g1(18,4)=(-1);
g1(18,15)=(-1);
g1(18,20)=1;
g1(19,9)=1;
g1(20,10)=(-T(5));
g1(20,19)=(-T(2));
g1(20,22)=1;
g1(21,15)=(-(1/params(47)));
g1(21,23)=1;
g1(22,18)=(-(1/params(46)));
g1(22,24)=1;
g1(23,2)=(-(1/y(3)));
g1(23,3)=(-((-y(2))/(y(3)*y(3))));
g1(23,25)=1;
g1(24,23)=1-params(38);
g1(24,36)=(-1);
g1(25,10)=(-((1-params(61))*params(5)*1/params(25)/(y(10)/params(25))));
g1(25,19)=T(6)-params(61)*T(6);
g1(25,20)=(-((1-params(61))*params(60)*1/params(43)/(y(20)/params(43))));
g1(26,21)=1;
g1(27,17)=(-(1-params(15)));
g1(27,18)=1;
g1(28,5)=(-(1/y(6)));
g1(28,6)=(-((-y(5))/(y(6)*y(6))));
g1(28,26)=1;
g1(29,2)=(-((-y(3))/(y(2)*y(2))));
g1(29,3)=(-(1/y(2)));
g1(29,27)=1;
g1(30,29)=1;
g1(31,30)=1;
g1(32,1)=1;
g1(32,18)=(-(1/y(18)));
g1(33,33)=1;
g1(34,33)=(-1);
g1(34,34)=1;
g1(35,34)=(-1);
g1(35,35)=1;
g1(36,35)=(-1);
g1(36,36)=1;

end
