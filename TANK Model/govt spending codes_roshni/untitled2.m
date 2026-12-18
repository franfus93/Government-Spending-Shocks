figure;
subplot(1,2,1); hold on;
plot(oo_.irfs.r_eg_news(:)/(1+rrss),'b','LineWidth',1.5);   % nominal dev
plot(rr_hat,'r--','LineWidth',1.5);                          % real dev
plot(cumsum(rr_hat),'k','LineWidth',1.5);                    % cumulative real
yline(0,'Color',[.5 .5 .5]); legend('Nominal','Real','Cumulative real');
title('Regime M'); xlabel('Periods');