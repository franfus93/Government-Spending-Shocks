function P = sl_fc_ip(file)
% SL_FC_IP  Real-time growth of industrial production in the months before each SPF round.
%   file  monthly vintages of total industrial production (Philadelphia Fed real-time data set),
%         exported to CSV: column IPTyyMm is the vintage of month m of year yy, which holds data
%         through the month before.
%   For each quarter of 1981-2019 and for the vintages of the first and of the second month of
%   the quarter, log growth (x100) over the latest two months of the vintage:
%   P.key     4*year + quarter
%   P.v1, P.v2  [two-month growth, latest month, month before] for the two vintages
T = sl_read_csv(file);
n = 0;
for yy = 1981:2019
    for q = 1:4
        n = n + 1; P.key(n, 1) = 4 * yy + q;
        P.v1(n, :) = growth(T, yy, 3 * (q - 1) + 1);
        P.v2(n, :) = growth(T, yy, 3 * (q - 1) + 2);
    end
end
end

function g = growth(T, yy, vm)
x = sl_col(T, sprintf('IPT%02dM%d', mod(yy, 100), vm));
last = find(~isnan(x), 1, 'last');
% the vintage of month vm must end in the month before
my = yy; mm = vm - 1; if mm == 0, mm = 12; my = yy - 1; end
if ~strcmp(T.text{last, 1}, sprintf('%d:%02d', my, mm))
    error('sl_fc_ip:date', 'Vintage %d M%d ends in %s', yy, vm, T.text{last, 1});
end
l = 100 * log(x(last - 2:last));
g = [l(3) - l(1), l(3) - l(2), l(2) - l(1)];
end
