function s = sl_label(name)
% SL_LABEL  Panel label of a variable.
switch name
    case 'FEDGOV', s = 'Government Spending';
    case 'FY', s = 'GDP Growth Forecast';
    case {'F', 'F_cl', 'F_gb', 'F_prev'}, s = 'F_t(1,4)';
    case 'N', s = 'n_t(1,4)';
    case 'GDP', s = 'Real GDP';
    case 'C_ndsv', s = 'Consumption';
    case 'SUR', s = 'Federal Surplus';
    case 'x10YBOND', s = 'Bond Yield';
    case 'FED_FUNDS', s = 'Fed Funds Rate';
    case 'CONF', s = 'Consumer Confidence';
    case {'CCI', 'UMCSENT'}, s = 'Consumer Confidence';
    case 'GOV_FEDERAL', s = 'Federal Spending';
    case 'TB3MS', s = '3-Month T-Bill Rate';
    case 'BAASPREAD', s = 'Baa Spread';
    case 'T5YFFM', s = '5-Year Yield minus Fed Funds';
    case 'UNRATE', s = 'Unemployment Rate';
    case 'DEBT', s = 'Federal Debt to GDP';
    case 'HOURS', s = 'Hours Worked';
    case 'INV', s = 'Investment';
    case 'TAX', s = 'Federal Receipts';
    case 'RWAGE', s = 'Real Compensation';
    case 'INFL', s = 'PCE Inflation';
    case 'SP500', s = 'S&P 500 (real)';
    case 'OIL', s = 'Oil Price (real)';
    case 'RR_yoy', s = 'Fed Funds minus Inflation';
    case 'RR10', s = '10-Year Real Rate';
    case 'RR1', s = '1-Year Real Rate';
    case {'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'C_9050_LNCONS_SA', 'C_5010_LNCONS_SA', 'GINI', 'GINILN'}, s = 'Consumption Inequality';
    otherwise, s = name;
end
end
