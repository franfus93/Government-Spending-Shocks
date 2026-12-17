function cols = sl_cols(extras, ineq, news, before, nfactors)
% SL_COLS  Variable order of the VAR: spending, [variables ordered before the news variable],
%   the news variable, GDP, consumption, the other macro variables, inequality, [factors].
if nargin < 3 || isempty(news), news = 'F_cl'; end
if nargin < 4, before = {}; end
if nargin < 5, nfactors = 0; end
cols = [{'FEDGOV'}, before, {news, 'GDP', 'C_ndsv'}, extras, {ineq}];
for j = 1:nfactors, cols{end+1} = sprintf('PC%d', j); end %#ok<AGROW>
end
