function s = sl_inequality_source()
% SL_INEQUALITY_SOURCE  Which consumption inequality series the VAR scripts use.
%   'data'  the series in Data/data.xlsx (Data/csv/data.csv): the ones used in the slides
%   'cex'   the series rebuilt by cex_inequality.m (Tables/cex_inequality.csv), times 100
%
%   Change the default on the line below, or set the environment variable SLIDES_INEQUALITY
%   for one session, e.g.  >> setenv('SLIDES_INEQUALITY', 'cex')
%
%   With 'cex' every script writes its figures and tables to a subfolder named cex, so the
%   results for the two sources are kept apart. Note that the two Gini series are different
%   measures: the one in data.xlsx is around 45, the rebuilt Gini of consumption around 34.
s = 'data';
e = getenv('SLIDES_INEQUALITY');
if ~isempty(e), s = lower(strtrim(e)); end
if ~any(strcmp(s, {'data', 'cex'})), error('sl_inequality_source:value', 'The inequality source must be data or cex, not %s', s); end
end
