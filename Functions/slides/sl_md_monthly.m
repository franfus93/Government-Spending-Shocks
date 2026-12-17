function m = sl_md_monthly(root)
% SL_MD_MONTHLY  FRED-MD (Data/FRED-MD.csv, current vintage) as a struct.
%   m.key    12 x year + month of each row       m.names  series names
%   m.x      the data, months x series           m.tcode  McCracken-Ng transformation codes (1 to 7)
T = sl_read_csv(fullfile(root, 'Data', 'FRED-MD.csv'));
n = size(T.text, 1); yy = nan(n, 1); mm = nan(n, 1);
for i = 1:n
    f = regexp(T.text{i, 1}, '-', 'split');
    yy(i) = str2double(f{1}); mm(i) = str2double(f{2});
end
m.key = 12 * yy + mm;
if any(diff(m.key) ~= 1), error('sl_md_monthly:gap', 'FRED-MD months are not consecutive'); end
m.names = T.names(2:end);
m.x = T.num(:, 2:end);
% transformation codes, by series name
C = sl_read_csv(fullfile(root, 'Data', 'FRED-MD_tcodes.csv'));
labels = {'none', '1st-diff', '2nd-diff', 'log', 'log-diff', 'log-2nd-diff', 'pct-ch-diff'};
cname = strrep(C.text(:, 1), '"', ''); ccode = strrep(C.text(:, 2), '"', '');
m.tcode = nan(1, numel(m.names));
for j = 1:numel(m.names)
    r = find(strcmp(cname, m.names{j}));
    if numel(r) ~= 1, error('sl_md_monthly:code', 'No transformation code for %s', m.names{j}); end
    m.tcode(j) = find(strcmp(labels, ccode{r}));
end
end
