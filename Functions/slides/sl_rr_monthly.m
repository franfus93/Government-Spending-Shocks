function r = sl_rr_monthly(file, d)
% SL_RR_MONTHLY  A monthly series (date as YYYY-MM-DD, value) at the quarters of d.
%   r.avg  mean of the months of the quarter
%   r.m1, r.m2, r.m3  the first, second and third month of the quarter
R = sl_read_csv(file);
n = size(R.text, 1); yy = nan(n, 1); mm = nan(n, 1);
for i = 1:n
    f = regexp(R.text{i, 1}, '-', 'split');
    if numel(f) >= 3, yy(i) = str2double(f{1}); mm(i) = str2double(f{2}); end
end
x = R.num(:, 2);
ok = ~isnan(x) & ~isnan(yy); yy = yy(ok); mm = mm(ok); x = x(ok);
qk = 4 * yy + ceil(mm / 3); pos = mod(mm - 1, 3) + 1;
key = 4 * d.YEAR + d.QUARTER; T = numel(key);
r.avg = nan(T, 1); r.m1 = nan(T, 1); r.m2 = nan(T, 1); r.m3 = nan(T, 1);
for t = 1:T
    in = qk == key(t);
    if any(in), r.avg(t) = mean(x(in)); end
    for k = 1:3
        v = x(in & pos == k);
        if ~isempty(v), r.(sprintf('m%d', k))(t) = v(1); end
    end
end
end
