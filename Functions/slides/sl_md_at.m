function v = sl_md_at(m, x, year, month)
% SL_MD_AT  Values of the monthly series x (aligned with m.key) in the given months.
%   month may be 0 or negative: month 0 of a year is December of the year before.
[tf, loc] = ismember(12 * year + month, m.key);
if ~all(tf), error('sl_md_at:range', 'Month outside the FRED-MD sample'); end
v = x(loc);
end
