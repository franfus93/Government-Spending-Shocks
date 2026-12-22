// tank.mod  -  The two-agent New Keynesian model of the paper
//
// "Fiscal foresight and the distributional effects of government spending"
// (Dhamija, Fusari and Tara)
//
// Copy of "TANK Model/govt spending codes_roshni/TANKcodes_March2026.mod". The equations and
// the parameter values are unchanged. Three things differ, so that model_figures.m can run it:
//  - the policy regime can be chosen from outside (-Dmodel_regime=1 monetary-led, =0 fiscally-led);
//  - the impulse responses are computed for 40 quarters, without printing or drawing them;
//  - the screen and the figures are not cleared.

@#define model_version = 0
% = 1 if exogenous borrowing limit, = 0 if pure TANK

@#if model_version == 1
phi_active = 1;   % Borrowing constraint active
@#else
phi_active = 0;   % HTM/TANK, no constraint
@#endif

@#ifndef model_regime
@#define model_regime = 1
@#endif
% = 1 if monetary regime, = 0 fiscal regime

var logB Cb Cs C Nb Ns N md ms Pai w mc V P G tau bh b r Y gm rr ghat  bhhat c_ratio l_ratio ineq tauhat As Ab taub taus; 

@#if model_version == 1
var phi;  % Lagrange multiplier only for constrained borrowers
@#endif

varexo eg eg_news; 

% Cb     : borrower consumption
% Cs     : saver consumption
% C      : aggregate consumption
% Nb     : Borrower Labor Demand
% Ns     : Saver Labor Demand
% N      : Aggregate Labor Demand
% md     : real money demand
% ms     : real money supply
% phi    : Borrowing constraint
% Pai    : inflation
% w      : wage rate
% mc     : marginal cost
% V      : Value of share
% P      : Profit
% G      : Public expenditure
% taub   : Borrower tax
% taus   : Saver tax
% tau    : Aggregate tax
% bh     : Public Debt held by households
% b      : bond supply
% r      : nominal interest rate
% Y      : Output
% gm     : Net Nominal money growth rate
% rr     : real interest rate
% ghat   : deviation of government purchases from its SS value 
% taubhat: deviation of borrower tax from its SS value 
% taushat: deviation of saver tax from its SS value 
% bhhat  : deviation of net government debt from its SS value 
% ineq   : Ratio of Cs/Cb


parameters chibar sigma phipai Wss Wbss Wsss S gmss varphi epsilon PHIB PHIS lambda alpha D psib psis chi betas betab by gamma paiss Omega Omegass mcss iss rrss wss Abss Asss ghatss bhhatss taubhatss taushatss rhog Css Csss tausss Nss Yss theta bhss bss Gss Pss Vss  Cbss phiss msss mdss Nsss Nbss taubss tauss c_ratioss PHIG phi_y rhor;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% PARAMETERS VALUES %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
varphi=1;       %Curvature of labor disutility when Taylor rule
epsilon=6;      %Elasticity of substitution
lambda=0.3;    %Borrower share % tested lambda values 0.25, 019 for simple TANK and result holds. 
alpha=0.75;     %Calvo coefficient 
rhog=0.9;       %Fiscal stimulus persistence

  
@#if model_version == 1
D=0.5;          %Borrowing constraint
betab=0.95;     %Borrower Discount factor
@#else
D=0;
betab=0;
@#endif

psib=1;         %Borrower preference for leisure
psis=1;         %Saver preference for leisure
chi=0; %0.018;  %weight of money in utility function
betas=0.99;     %Saver Discount factor

by=2.28;        %Steady state debt over quarterly output: 57% of annual output (4 x 0.57)
gamma=0.2;      %Government spending share
S=0;            %SS inverse velocity
chibar=0;
sigma=0;

%%%% Monetary and Fiscal regime parameters
@#if model_regime == 1
phipai=1.5;  
PHIB=0.33;%0.1;  %Borrower Debt feedback coefficient
PHIS=0.1; %02;   %Saver Debt feedback coefficient 
PHIG=0.1; %.1;
phi_y=0;
rhor=0.8;

@#else
phipai=0.9; 
PHIB=0;      %Borrower Debt feedback coefficient
PHIS=0;      %Saver Debt feedback coefficient 
PHIG=0;
phi_y=0;
rhor=0.8;
@#endif


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%% EXACT - STEADY STATE %%%%%%%%%%%%%%%%%%%%
paiss=1;
Omegass=1/(1-lambda);
Omega=Omegass;
mcss=1;   % employment subsidy: no markup distortion in steady state, so the real wage is 1 and profits are zero
iss=(paiss/betas)-1;
rrss=((1+iss)/paiss)-1;
wss=mcss;

@#if model_version == 1
Abss=-D;
Asss=-((lambda*Abss)/(1-lambda));
@#else
Abss=0;
Asss=0;
@#endif

ghatss=0;
bhhatss=0;
taubhatss=0;
taushatss=0;
gmss=0;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%% NUMERIC STEADY STATE %%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%Initialize vectors%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

/*
x0=[0.8711 0.2298 1.0246]; 
options = optimset('Display','iter','MaxFunEvals',4000000000);
x = fsolve(@SS_Two_agents_steadystate,x0,options,Asss,Omegass,paiss,iss,wss,lambda,chi,psib,varphi,psis,betas,gamma,by); 
f=x'

Csss=x(1);
tauss=x(2);
Nss=x(3);
*/

Nss=sqrt(1/(psis*(1-gamma)));   % symmetric steady state with w=1 and varphi=1: psis*N*C=1 and C=(1-gamma)*N
Yss=Nss;
theta=(((epsilon-1)*alpha)/((1-alpha)*(1-(alpha*betas))))*Yss;
bss=by*Yss;
bhss=(bss/(1-lambda));
Gss=gamma*Yss;
tauss=-(by*Nss)+(((1+iss)/paiss)*(by*Nss))+(gamma*Nss);
Csss=(1-gamma)*Nss;   % symmetric steady state: both groups consume C
Pss=Yss-(wss*Nss);
Vss=(betas/(1-betas))*Pss;
Css=(Yss-Gss);
mdss=0; %Csss*(chibar-(chi*(1+(1/iss)))^(-1/sigma));
msss=0; %(1-lambda)*mdss;
Cbss=((Css-((1-lambda)*Csss))/lambda);

@#if model_version == 1
phiss=(1/Cbss)*(1-(betab/betas));
@#else
phiss=0;
@#endif


Nsss=((wss/(psis*Csss))^(1/varphi));
Nbss=((wss/(psib*Cbss))^(1/varphi));
taubss=Gss;
tausss=(tauss-lambda*Gss)/(1-lambda);
%tauss=(lambda*taubss)+((1-lambda)*tausss);
c_ratioss=Cbss/Csss;
l_ratioss=Nbss/Nsss;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% Non-linear model %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
model;

//E.1.Budget Constraint - Savers 
Cs+bh+As+md+(Omega*V)=(((1+r(-1))/Pai)*bh(-1))+(((1+r(-1))/Pai)*As)+(md(-1)/Pai)+(w*Ns)+(Omega*(V+P))-taus;

//E.2.Euler equation for Bonds - Savers 
betas*(1+r)*(Cs/Cs(+1))*(1/Pai(+1))=1;

//E.3.Euler equation for share holdings - Savers
V=betas*(Cs/Cs(+1))*(V(+1)+P(+1));

//E.4. Labor supply - Savers
(psis*(Ns^varphi)*Cs)=w;

//E.5. Saver Money demand 
%chi*(chibar-(md/Cs))^sigma=r/(1+r);
md=0;

//E.6. Euler equation for bonds - Borrowers
@#if model_version == 1
(1/Cb)=(betab*(1+r)*(1/Pai(+1))*(1/Cb(+1)))+phi;
%@#else
%(1/Cb)=(betab*(1+r)*(1/Pai(+1))*(1/Cb(+1)));
%Cb = w * Nb - taub;
@#endif

//E.7.Labor Supply -  Borrower 
(psib*(Nb^varphi)*Cb)=w;

//E.8. Production function
Y=N;

//E.9.Labour demand
mc=w;

//E.10.Phillips curve 
Pai*(Pai-1)=betas*((Cs/Cs(+1))*Pai(+1)*(Pai(+1)-1))+((((epsilon-1)*N)/theta)*(mc-1));

//E.11.Aggregated real profits
P=Y-(w*N); %-((theta/2)*((Pai-1)^2));

//E.12.Consolidated Budget Constraint
b=(((1+r(-1))/Pai)*b(-1))+G-tau;  

//E.13.Linearised Taxes
tauhat=(tau-tauss)/tauss; %Yss;
%taubhat=PHIB*bhhat(-1)+PHIG*ghat;

//E.14.Tax Rule/Process
tauhat=PHIB*bhhat(-1)+PHIG*ghat;

//E.15.Aggregate Consumption
C=(lambda*Cb)+((1-lambda)*Cs);

//E.16.Aggregate Labor
N=(lambda*Nb)+((1-lambda)*Ns);

//E.17.Aggregate tax
tau=(lambda*taub)+((1-lambda)*taus);

//E.18.Tax paid by each hand-to-mouth household: the share alpha/lambda = G/T of the tax per person, so that
//     the two groups have the same consumption in steady state (savers pay the rest, which covers debt service)
taub=(Gss/tauss)*tau;

//E.19.Resource constraint
Y=C+G; %+((theta/2)*((Pai-1)^2));

//E.20.Money Growth
%gm=Pai*(ms/ms(-1));
ms=0;

//E.21.Fisher equation
rr=((1+r)/Pai(+1))-1;

//E.22.Public expenditure deviation
ghat=(G-Gss)/Gss; %Yss;

//E.23.Debt ratio deviation
bhhat=(b-bss)/bss ; %Yss;

//E.24.Consumption ratio
c_ratio=Cb/Cs;

//E.25.Fiscal stimulus process
ghat=rhog*ghat(-1)+eg+eg_news(-4);

//E.26.Inflation targeting
log((1+r)/(1+iss))=rhor*log((1+r(-1))/(1+iss))+(1-rhor)*(phipai*log(Pai/paiss)+phi_y*log(Y/Yss));

//E.27.Money market clearing
%ms=(1-lambda)*md;
gm=0;

//E.28.Bond market clearing
b=(1-lambda)*bh;

//E.29.Labor ratio
l_ratio=Nb/Ns;

//E.30.Inequality
ineq=Cs/Cb;

//E.31.Total Borrowing/Lending
@#if model_version == 1
lambda*Ab+(1-lambda)*As=0;
@#else
As=0;
@#endif

//E.32.Exogenous Borrowing Limit
@#if model_version == 1
Ab=-D;
@#else
Ab=0;
@#endif

//E.33.Log borrowing
logB=log(b);

end;


initval;
Cb=Cbss;
Cs=Csss;
C=Css;
Nb=Nbss;
Ns=Nsss;
N=Nss;
ms=msss;
md=mdss;

@#if model_version == 1
phi = phiss;  % only if constrained
@#endif

%phi=phiss;
Pai=paiss;
w=wss;
mc=mcss;
V=Vss;
P=Pss;
G=Gss;
taub=taubss;
taus=tausss;
tau=tauss;
%taub=tau;
%taus=tau;
bh=bhss;
b=bss;
r=iss;
Y=Yss;
gm=gmss;
rr=rrss;
ghat=ghatss;
%taubhat=taubhatss;
%taushat=taushatss;
bhhat=bhhatss;
c_ratio=c_ratioss;

l_ratio=l_ratioss;
ineq=Cs/Cb;
Ab=Abss;
As=Asss;

logB=log(b);

end;

steady;
check;

shocks;
var eg=1/Gss; 
var eg_news=1/Gss; 
end;
                           
stoch_simul(irf=400,order=1,nograph,noprint); %ghat ineq r rr Cb Cs C; % Nb Ns N ms md phi Pai w mc V P G taub taus tau bh b r Y gm rr ghat taubhat taushat bhhat c_ratio l_ratio;  
  
