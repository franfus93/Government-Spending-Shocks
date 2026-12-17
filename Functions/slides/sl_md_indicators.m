function [X, names, timely] = sl_md_indicators(m, year, quarter)
% SL_MD_INDICATORS  The 15 monthly indicators that SPF forecasters had seen before answering.
%   SPF answers for quarter t are collected around the middle of the quarter's second month.
%   timely indicators (labour market, financial, sentiment): value for the FIRST month of
%     quarter t, released before the deadline;
%   slower indicators (industrial production, capacity utilisation, real consumption, CPI):
%     value for the LAST month of quarter t-1.
%   Changes are over the three months ending in that month (twelve for CPI inflation).
%   X  quarters x 15;  names  indicator names;  timely  true for the timely group
g = @(s) m.x(:, strcmp(m.names, s));
lg = @(s) 100 * log(g(s));
dk = @(x, k) [nan(k, 1); x(k+1:end) - x(1:end-k)];
names = {'UNRATE', 'dUNRATE', 'PAYEMS_g', 'CLAIMS', 'dCLAIMS', 'SPREAD', 'dFEDFUNDS', 'dGS10', 'CREDIT', 'SENT', 'dSENT', ...
         'INDPRO_g', 'CUMFNS', 'PCE_g', 'CPI_12'};
timely = [true(1, 11), false(1, 4)];
S = {g('UNRATE'), dk(g('UNRATE'), 3), dk(lg('PAYEMS'), 3), lg('CLAIMSx'), dk(lg('CLAIMSx'), 3), g('GS10') - g('TB3MS'), ...
     dk(g('FEDFUNDS'), 3), dk(g('GS10'), 3), g('AAAFFM') - g('T10YFFM'), g('UMCSENTx'), dk(g('UMCSENTx'), 3), ...
     dk(lg('INDPRO'), 3), g('CUMFNS'), dk(lg('DPCERA3M086SBEA'), 3), dk(lg('CPIAUCSL'), 12)};
m1 = 3 * (quarter - 1) + 1;                       % first month of the quarter
X = nan(numel(year), 15);
for j = 1:15
    if timely(j), X(:, j) = sl_md_at(m, S{j}, year, m1); else, X(:, j) = sl_md_at(m, S{j}, year, m1 - 1); end
end
end
