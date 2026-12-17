function sl_write_table(file, rows)
% SL_WRITE_TABLE  Write a struct array (or cell of structs with the same fields) as a CSV file
%   and print it. Numbers are rounded to three decimals; text fields are quoted.
if iscell(rows), rows = [rows{:}]; end
names = fieldnames(rows);
fid = fopen(file, 'w'); if fid < 0, error('sl_write_table:open', 'Cannot write %s', file); end
fprintf(fid, '%s\n', strjoin(names', ','));
for r = 1:numel(rows)
    cells = cell(1, numel(names));
    for j = 1:numel(names)
        v = rows(r).(names{j});
        if ischar(v), cells{j} = ['"', strrep(v, '"', '""'), '"'];
        elseif isempty(v) || isnan(v), cells{j} = '';
        else, cells{j} = sprintf('%.10g', round(v * 1000) / 1000);
        end
    end
    fprintf(fid, '%s\n', strjoin(cells, ','));
end
fclose(fid);
for r = 1:numel(rows)
    fprintf('\n');
    for j = 1:numel(names)
        v = rows(r).(names{j});
        if ischar(v), fprintf('  %-30s %s\n', names{j}, v); else, fprintf('  %-30s %.3f\n', names{j}, v); end
    end
end
fprintf('\nwritten: %s\n', file);
end
