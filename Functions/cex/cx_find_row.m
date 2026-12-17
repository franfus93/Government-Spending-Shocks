function i = cx_find_row(s, y, q)
% CX_FIND_ROW  Row of the table s (from sl_read_csv, with year and quarter columns) for a quarter; 0 if absent.
names = lower(s.names);
yy = s.num(:, strcmp(names, 'year')); qq = s.num(:, strcmp(names, 'quarter'));
i = find(yy == y & qq == q, 1); if isempty(i), i = 0; end
end
