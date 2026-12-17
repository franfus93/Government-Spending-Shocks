function T = sl_read_csv(file)
% SL_READ_CSV  Read a comma-separated file with one header line.
%   T.names  cell row of column names
%   T.text   cell matrix of the fields as text
%   T.num    the same fields converted to numbers (NaN where not numeric)
% Plain file reading only, so it behaves the same in MATLAB and in GNU Octave.
fid = fopen(file, 'r');
if fid < 0, error('sl_read_csv:open', 'Cannot open %s', file); end
lines = {};
while true
    l = fgetl(fid);
    if ~ischar(l), break; end
    l = strrep(l, char(13), '');
    if ~isempty(strtrim(l)), lines{end+1} = l; end %#ok<AGROW>
end
fclose(fid);
T.names = regexp(lines{1}, ',', 'split');
nc = numel(T.names);
nr = numel(lines) - 1;
T.text = repmat({''}, nr, nc);
for i = 1:nr
    f = regexp(lines{i+1}, ',', 'split');
    m = min(nc, numel(f));
    T.text(i, 1:m) = f(1:m);
end
T.num = str2double(T.text);
end
