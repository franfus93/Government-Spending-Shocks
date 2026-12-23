function [d, label] = sl_news_measure(d, choice)
% SL_NEWS_MEASURE  Put the chosen news variable in d.F_cl, the name the VAR code uses.
%   d       data from sl_load_data (fields F, N, FY, nY, FY_prev, FY_gb, F_cl, F_prev, F_gb)
%   choice  'cleaned'           F(1,4) cleaned of the SPF GDP growth forecast and its revision (main)
%           'raw'               F(1,4) as it is
%           'gdp_forecast'      F(1,4) cleaned of the SPF GDP growth forecast only
%           'previous'          F(1,4) cleaned of the previous survey round's SPF GDP growth forecast
%           'greenbook'         F(1,4) cleaned of the Greenbook GDP growth forecast (data to 2019Q4)
%           'greenbook_spending' the Greenbook (Fed staff) forecast of federal spending growth over the next
%                               four quarters, cleaned of the Greenbook GDP growth forecast and its revision
%           'revision'          the forecast revision n as it is
%           'revision_cleaned'  n cleaned of the SPF GDP growth forecast and its revision
%           'three_quarters'    F(1,3), the forecasts for the three quarters that n covers, cleaned of
%                               the SPF GDP growth forecast for the same quarters and its revision
%           'removed'           the part of F(1,4) that the main cleaning takes out
%   label   label of the news variable for the figures
%   F and N are the federal or the total spending forecasts, as set by NEWS in the calling script.
switch choice
    case 'cleaned'
        label = 'F_t(1,4), cleaned';
    case 'raw'
        d.F_cl = d.F; label = 'F_t(1,4)';
    case 'gdp_forecast'
        [d.F_cl, b, ~, r2] = sl_clean(d.F, d.FY); label = 'F_t(1,4), cleaned';
        fprintf('news variable: F(1,4) cleaned of the GDP growth forecast only (slope %.2f, R2 = %.2f)\n', b(2), r2);
    case 'previous'
        need(d, 'F_prev', choice); d.F_cl = d.F_prev; label = 'F_t(1,4), cleaned';
    case 'greenbook'
        need(d, 'F_gb', choice); d.F_cl = d.F_gb; label = 'F_t(1,4), cleaned';
    case 'greenbook_spending'
        need(d, 'F_GB', choice); base = d.F_cl;
        [d.F_cl, b, ~, r2] = sl_clean(d.F_GB, [d.FY_gb, d.nY_gb]); label = 'Greenbook F_t(1,4), cleaned';
        fprintf('news variable: Greenbook forecast of federal spending growth, cleaned of the Greenbook GDP growth forecast and its revision (coefficients %.2f, %.2f, R2 = %.2f); correlation with the main news variable %.2f\n', b(2), b(3), r2, corr(d.F_cl, base));
    case 'revision'
        d.F_cl = d.N; label = 'n_t';
    case 'revision_cleaned'
        [d.F_cl, b, ~, r2] = sl_clean(d.N, [d.FY, d.nY]); label = 'n_t, cleaned';
        fprintf('news variable: n cleaned of the GDP growth forecast and its revision (coefficients %.2f, %.2f, R2 = %.2f)\n', b(2), b(3), r2);
    case 'three_quarters'
        need(d, 'F3', choice);
        [d.F_cl, b, ~, r2] = sl_clean(d.F3, [d.FY3, d.nY]); label = 'F_t(1,3), cleaned';
        fprintf('news variable: F(1,3) cleaned of the GDP growth forecast for the same quarters and its revision (coefficients %.2f, %.2f, R2 = %.2f)\n', b(2), b(3), r2);
    case 'removed'
        d.F_cl = d.F - d.F_cl; label = 'F_t(1,4), removed part';
        fprintf('news variable: the part of F(1,4) explained by the GDP growth forecast and its revision\n');
    otherwise
        error('sl_news_measure:choice', ['NEWS_MEASURE must be ''cleaned'', ''raw'', ''gdp_forecast'', ''previous'', ''greenbook'', ' ...
            '''revision'', ''revision_cleaned'', ''three_quarters'' or ''removed'', not ''%s'''], choice);
end
if any(isnan(d.F_cl)), error('sl_news_measure:missing', 'The news variable ''%s'' is not available for the whole sample', choice); end
if ~any(strcmp(choice, {'gdp_forecast', 'greenbook_spending', 'revision_cleaned', 'three_quarters', 'removed'})), fprintf('news variable: %s\n', describe(choice)); end
end

function need(d, field, choice)
if ~isfield(d, field) || any(isnan(d.(field)))
    error('sl_news_measure:missing', 'The news variable ''%s'' is not available for the whole sample (the Greenbook data end in 2019Q4; F(1,3) is built for federal spending only)', choice);
end
end

function s = describe(choice)
switch choice
    case 'cleaned',   s = 'F(1,4) cleaned of the GDP growth forecast and its revision (main)';
    case 'raw',       s = 'F(1,4), not cleaned';
    case 'previous',  s = 'F(1,4) cleaned of the previous round''s SPF GDP growth forecast';
    case 'greenbook', s = 'F(1,4) cleaned of the Greenbook GDP growth forecast';
    case 'revision',  s = 'forecast revision n, not cleaned';
    otherwise,        s = choice;
end
end
