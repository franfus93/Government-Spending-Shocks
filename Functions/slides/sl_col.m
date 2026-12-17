function x = sl_col(T, name)
% SL_COL  Numeric column of a table read by sl_read_csv, by name.
j = find(strcmp(T.names, name));
if numel(j) ~= 1, error('sl_col:name', 'Column %s not found (or not unique)', name); end
x = T.num(:, j);
end
