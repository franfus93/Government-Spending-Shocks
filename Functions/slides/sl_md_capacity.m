function cu = sl_md_capacity(root, year, quarter)
% SL_MD_CAPACITY  Capacity utilisation in manufacturing as published at the time
%   (Philadelphia Fed real-time data set, Data/csv/realtime_cum.csv): for each quarter, the
%   latest value in the vintage of the quarter's first month, which is the figure for the
%   last month of the previous quarter.
R = sl_read_csv(fullfile(root, 'Data', 'csv', 'realtime_cum.csv'));
n = size(R.text, 1); mk = nan(n, 1);
for i = 1:n
    f = regexp(R.text{i, 1}, ':', 'split');
    mk(i) = 12 * str2double(f{1}) + str2double(f{2});
end
cu = nan(numel(year), 1);
for i = 1:numel(year)
    m1 = 3 * (quarter(i) - 1) + 1;
    x = sl_col(R, sprintf('CUM%02dM%d', mod(year(i), 100), m1));
    last = find(~isnan(x), 1, 'last');
    if mk(last) ~= 12 * year(i) + m1 - 1, error('sl_md_capacity:vintage', 'Unexpected last month in vintage %d M%d', year(i), m1); end
    cu(i) = x(last);
end
end
