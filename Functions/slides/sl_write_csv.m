function sl_write_csv(file, rows)
% SL_WRITE_CSV  Write a struct array as a CSV file, without printing it (see sl_write_table).
names = fieldnames(rows);
fid = fopen(file, 'w'); if fid < 0, error('sl_write_csv:open', 'Cannot write %s', file); end
fprintf(fid, '%s\n', strjoin(names', ','));
for r = 1:numel(rows)
    c = cell(1, numel(names));
    for j = 1:numel(names)
        v = rows(r).(names{j});
        if ischar(v), c{j} = ['"', v, '"']; elseif isnan(v), c{j} = ''; else, c{j} = sprintf('%.6g', v); end
    end
    fprintf(fid, '%s\n', strjoin(c, ','));
end
fclose(fid); fprintf('written: %s\n', file);
end
