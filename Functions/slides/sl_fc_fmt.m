function s = sl_fc_fmt(x, fmt, names, t)
% SL_FC_FMT  Text for a table cell.
%   sl_fc_fmt(x, fmt)            the numbers in x with format fmt, separated by spaces
%   sl_fc_fmt(b, '', names, t)   "name coefficient (t t-statistic)" for each regressor
if nargin < 3
    c = arrayfun(@(v) sprintf(fmt, v), x(:)', 'UniformOutput', false); s = strjoin(c, ' ');
else
    c = cell(1, numel(names));
    for j = 1:numel(names), c{j} = sprintf('%s %+.2f (t %+.1f)', names{j}, x(j), t(j)); end
    s = strjoin(c, ', ');
end
end
