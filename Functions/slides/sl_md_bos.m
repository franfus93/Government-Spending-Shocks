function v = sl_md_bos(root, name, year, quarter)
% SL_MD_BOS  Philadelphia Fed Business Outlook Survey diffusion index (Data/bos/bos_dif.csv)
%   for the first month of each quarter; that survey is published in the third week of the
%   month, before SPF forecasters answer. name: e.g. 'GAF', expected general activity six
%   months ahead.
B = sl_read_csv(fullfile(root, 'Data', 'bos', 'bos_dif.csv'));
mon = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'};
n = size(B.text, 1); key = nan(n, 1);
for i = 1:n
    f = regexp(B.text{i, 1}, '-', 'split');
    yy = str2double(f{2}); if yy >= 60, yy = 1900 + yy; else, yy = 2000 + yy; end   % two-digit years: 1968 onwards
    key(i) = 12 * yy + find(strcmp(mon, f{1}));
end
x = sl_col(B, name);
[tf, loc] = ismember(12 * year + 3 * (quarter - 1) + 1, key);
if ~all(tf), error('sl_md_bos:range', 'Month outside the survey sample'); end
v = x(loc);
end
