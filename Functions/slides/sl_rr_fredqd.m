function d = sl_rr_fredqd(root, d, series)
% SL_RR_FREDQD  Add inflation rates built from FRED-QD price indices to the data struct.
%   series  n x 2 cell: short name, FRED-QD column (e.g. {'PCE', 'PCECTPI'})
%   Adds INF_<name> (quarterly, annualised: 400 x log change) and YOY_<name> (100 x four-quarter
%   log change), matched to the quarters of d.
Q = sl_read_csv(fullfile(root, 'Data', 'FRED-QD.csv'));
rows = 3:size(Q.num, 1);                               % skip the "factors" and "transform" rows
n = numel(rows); qkey = nan(n, 1);
for i = 1:n
    f = regexp(Q.text{rows(i), 1}, '/', 'split');
    if numel(f) >= 3, qkey(i) = 4 * str2double(f{3}) + str2double(f{1}) / 3; end
end
key = 4 * d.YEAR + d.QUARTER;
[tf, loc] = ismember(key, qkey);
for j = 1:size(series, 1)
    lp = log(sl_col(Q, series{j, 2})); lp = lp(rows);
    q = nan(n, 1); q(2:end) = 400 * diff(lp);
    y = nan(n, 1); y(5:end) = 100 * (lp(5:end) - lp(1:end-4));
    v = nan(size(key)); v(tf) = q(loc(tf)); d.(['INF_' series{j, 1}]) = v;
    v = nan(size(key)); v(tf) = y(loc(tf)); d.(['YOY_' series{j, 1}]) = v;
end
end
