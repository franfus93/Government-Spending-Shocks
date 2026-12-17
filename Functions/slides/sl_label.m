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
    case 'CSCICP03USM665S', s = 'Consumer Confidence';
    case 'RR10', s = '10-Year Real Rate';
    case 'RR1', s = '1-Year Real Rate';
    case {'C_SD_LNCONS_SA', 'C_9010_LNCONS_SA', 'GINI'}, s = 'Consumption Inequality';
    otherwise, s = name;
end
end
