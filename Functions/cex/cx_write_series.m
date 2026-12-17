function cx_write_series(file, rows)
% CX_WRITE_SERIES  Write a cell of structs with numeric fields as a CSV file (six significant digits).
names = fieldnames(rows{1});
fid = fopen(file, 'w'); fprintf(fid, '%s\n', strjoin(names', ','));
for r = 1:numel(rows)
    v = cellfun(@(n) rows{r}.(n), names);
    s = arrayfun(@(z) sprintf('%.6g', z), v, 'UniformOutput', false); s(isnan(v)) = {''};
    fprintf(fid, '%s\n', strjoin(s', ','));
end
fclose(fid); fprintf('written: %s\n', file);
end
