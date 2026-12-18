function v = sl_real_rate(file, key)
% SL_REAL_RATE  Monthly Cleveland Fed real rate (FRED CSV): the value of the last month of each quarter.
R = sl_read_csv(file); n = size(R.num, 1); yy = nan(n, 1); mm = nan(n, 1);
for i = 1:n
    f = regexp(R.text{i, 1}, '-', 'split');
    if numel(f) >= 3, yy(i) = str2double(f{1}); mm(i) = str2double(f{2}); end
end
x = R.num(:, 2); ok = mod(mm, 3) == 0 & ~isnan(x);
v = sl_lookup(key, 4 * yy(ok) + mm(ok) / 3, x(ok));
end
