function M = cx_read_columns(file, want)
% CX_READ_COLUMNS  Read named numeric columns of a BLS public-use CSV file.
%   file  path;  want  cell of column names (upper case)
%   M     one column per name, NaN where the field is empty or not a number
% The file is read as text, quotes removed, and only the wanted columns are converted, which is
% much faster than a general CSV reader on these wide files.
txt = fileread(file);
txt(txt == '"') = [];
nl = find(txt == 10, 1);
head = strsplit(upper(strtrim(txt(1:nl - 1))), ',');
fmt = repmat({'%*s'}, 1, numel(head)); pos = zeros(1, numel(want));
for j = 1:numel(want)
    k = find(strcmp(head, want{j}), 1);
    if isempty(k), error('cx_read_columns:name', 'Column %s not found in %s', want{j}, file); end
    fmt{k} = '%f'; pos(j) = k;
end
C = textscan(txt(nl + 1:end), strjoin(fmt, ''), 'Delimiter', ',', 'EmptyValue', NaN);
[~, order] = sort(pos); inv(order) = 1:numel(order);
n = min(cellfun(@numel, C));
M = zeros(n, numel(want));
for j = 1:numel(want), M(:, j) = C{inv(j)}(1:n); end
end
