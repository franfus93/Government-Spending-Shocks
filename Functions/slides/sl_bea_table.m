function [key, lines, V] = sl_bea_table(file)
% SL_BEA_TABLE  Read a quarterly table downloaded from the BEA interactive tables (CSV).
%   key    4*year + quarter of each column
%   lines  line numbers of the table (first column)
%   V      values, one row per line, one column per quarter
fid = fopen(file, 'r'); if fid < 0, error('sl_bea_table:open', 'Cannot open %s', file); end
key = []; lines = []; V = []; yrs = [];
while true
    l = fgetl(fid); if ~ischar(l), break; end
    f = split_csv(l);
    if numel(f) < 6, continue; end
    if strcmp(f{1}, 'Line') && isempty(yrs) && ~isnan(str2double(f{3})), yrs = str2double(f(3:end)); continue; end
    if strcmp(f{1}, 'Line') && ~isempty(yrs), key = 4 * yrs + str2double(strrep(f(3:end), 'Q', '')); continue; end
    n = str2double(f{1});
    if ~isnan(n) && ~isempty(key)
        lines(end+1, 1) = n; V(end+1, :) = str2double(f(3:2 + numel(key))); %#ok<AGROW>
    end
end
fclose(fid);
end

function f = split_csv(l)
% split a CSV line on commas that are not inside double quotes
f = {}; cur = ''; inq = false;
for c = l
    if c == '"', inq = ~inq;
    elseif c == ',' && ~inq, f{end+1} = cur; cur = ''; %#ok<AGROW>
    else, cur(end+1) = c; %#ok<AGROW>
    end
end
f{end+1} = cur;
end
