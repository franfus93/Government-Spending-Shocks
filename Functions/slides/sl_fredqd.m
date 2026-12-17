function [x, how] = sl_fredqd(root, name, d)
% SL_FREDQD  A series of the FRED-QD file by its name, dated like the data set d.
%   x    the series: 100 x log if FRED-QD treats it in logs (transformation codes 4, 5, 6) and it
%        is positive, the level otherwise; [] if the name is not in the file
%   how  'level' or '100 x log'
%   Lets any FRED-QD series be used in EXTRAS (slides_bvar.m, slides_favar.m).
x = []; how = '';
Q = sl_read_csv(fullfile(root, 'Data', 'FRED-QD_2026-11.csv'));
j = find(strcmp(Q.names, name), 1);
if isempty(j) || j == 1, return; end
qk = nan(size(Q.num, 1), 1);
for i = 3:size(Q.num, 1)
    f = regexp(Q.text{i, 1}, '/', 'split');
    if numel(f) == 3, qk(i) = 4 * str2double(f{3}) + str2double(f{1}) / 3; end
end
x = sl_lookup(4 * d.YEAR + d.QUARTER, qk, Q.num(:, j)); how = 'level';
if ismember(Q.num(2, j), [4 5 6]) && all(x(~isnan(x)) > 0), x = 100 * log(x); how = '100 x log'; end
end
