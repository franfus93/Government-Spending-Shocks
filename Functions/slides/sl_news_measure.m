function [d, label] = sl_news_measure(d, choice)
% SL_NEWS_MEASURE  Put the chosen news variable in d.F_cl, the name the VAR code uses.
%   d       data from sl_load_data (fields F, N, FY, nY, FY_prev, FY_gb, F_cl, F_prev, F_gb)
%   choice  'cleaned'           F(1,4) cleaned of the SPF GDP growth forecast and its revision (main)
%           'raw'               F(1,4) as it is
%           'gdp_forecast'      F(1,4) cleaned of the SPF GDP growth forecast only
%           'previous'          F(1,4) cleaned of the previous survey round's SPF GDP growth forecast
%           'greenbook'         F(1,4) cleaned of the Greenbook GDP growth forecast (data to 2019Q4)
%           'revision'          the forecast revision n as it is
%           'revision_cleaned'  n cleaned of the SPF GDP growth forecast and its revision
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
    case 'revision'
        d.F_cl = d.N; label = 'n_t';
    case 'revision_cleaned'
        [d.F_cl, b, ~, r2] = sl_clean(d.N, [d.FY, d.nY]); label = 'n_t, cleaned';
        fprintf('news variable: n cleaned of the GDP growth forecast and its revision (coefficients %.2f, %.2f, R2 = %.2f)\n', b(2), b(3), r2);
    otherwise
        error('sl_news_measure:choice', ['NEWS_MEASURE must be ''cleaned'', ''raw'', ''gdp_forecast'', ''previous'', ' ...
            '''greenbook'', ''revision'' or ''revision_cleaned'', not ''%s'''], choice);
end
if any(isnan(d.F_cl)), error('sl_news_measure:missing', 'The news variable ''%s'' is not available for the whole sample', choice); end
if ~any(strcmp(choice, {'gdp_forecast', 'revision_cleaned'})), fprintf('news variable: %s\n', describe(choice)); end
end

function need(d, field, choice)
if ~isfield(d, field) || any(isnan(d.(field)))
    error('sl_news_measure:missing', 'The news variable ''%s'' is not available for the whole sample (the Greenbook data end in 2019Q4)', choice);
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
