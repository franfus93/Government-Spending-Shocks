function s = sl_inequality_source(choice)
% SL_INEQUALITY_SOURCE  Which consumption inequality series the VAR scripts use.
%   'cex'   the series rebuilt by cex_inequality.m (Tables/cex_inequality.csv), times 100
%   'data'  the series in Data/data.xlsx (Data/csv/data.csv): the ones used in the slides
%
%   The choice is made at the top of each VAR script, on the line  INEQUALITY = 'cex';
%   which calls sl_inequality_source(INEQUALITY) to record it for the functions that load
%   the data. Called without an argument, it returns the recorded choice ('cex' if none).
%
%   With 'cex' every script writes its figures and tables to a subfolder named cex, so the
%   figures of the slides, made with 'data', are not overwritten. Note that the two Gini
%   series are different measures: the one in data.xlsx is around 45, the rebuilt Gini of
%   consumption around 34.
if nargin > 0
    s = lower(strtrim(choice));
    if ~any(strcmp(s, {'data', 'cex'})), error('sl_inequality_source:value', 'INEQUALITY must be ''cex'' or ''data'', not ''%s''', choice); end
    setenv('SLIDES_INEQUALITY', s);
    return;
end
s = getenv('SLIDES_INEQUALITY');
if isempty(s), s = 'cex'; end
if ~any(strcmp(s, {'data', 'cex'})), error('sl_inequality_source:value', 'The inequality source must be cex or data, not %s', s); end
end
