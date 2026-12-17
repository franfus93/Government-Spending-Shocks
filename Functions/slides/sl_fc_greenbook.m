function G = sl_fc_greenbook(file, prefix)
% SL_FC_GREENBOOK  Fed staff (Greenbook) forecasts available before each SPF round, 1981-2019.
%   file    one sheet of the Philadelphia Fed Greenbook data set, exported to CSV
%   prefix  column prefix of that sheet: 'gRGDP', 'gPGDP' or 'UNEMP'
%   For SPF quarter t the Greenbook used is the latest one dated before the first day of the
%   quarter's second month (SPF answers are collected around the middle of that month).
%   G.key   4*year + quarter of t
%   G.cur   forecasts in that Greenbook for quarters t-1, t, t+1, ..., t+4 (columns 1 to 6)
%   G.prev  forecasts for the same six quarters in the Greenbook used for quarter t-1
%   G.days  days between the Greenbook date and the cutoff
%   NaN where the Greenbook does not cover the quarter.
T = sl_read_csv(file);
dt = sl_col(T, 'DATE');
gy = floor(dt + 1e-9); gkey = 4 * gy + round((dt - gy) * 10);   % quarter the Greenbook was made in
gdate = sl_col(T, 'GBdate');                                    % yyyymmdd
H = -4:9; F = nan(size(T.num, 1), numel(H));
for j = 1:numel(H)
    if H(j) < 0, name = sprintf('%sB%d', prefix, -H(j)); else, name = sprintf('%sF%d', prefix, H(j)); end
    if any(strcmp(T.names, name)), F(:, j) = sl_col(T, name); end
end
K = -1:4; n = 0;
for yy = 1981:2019
    for q = 1:4
        n = n + 1; t = 4 * yy + q;
        [r1, cut1] = pick(gdate, t); r0 = pick(gdate, t - 1);
        G.key(n, 1) = t;
        for j = 1:numel(K)
            G.cur(n, j) = fc(F, gkey, r1, t + K(j));
            G.prev(n, j) = fc(F, gkey, r0, t + K(j));
        end
        g = gdate(r1);
        G.days(n, 1) = cut1 - datenum(floor(g / 10000), mod(floor(g / 100), 100), mod(g, 100));
    end
end
end

function [r, cutnum] = pick(gdate, t)
% latest Greenbook dated before the first day of the second month of quarter t
yy = floor((t - 1) / 4); q = t - 4 * yy; m = 3 * (q - 1) + 2;
r = find(gdate < yy * 10000 + m * 100 + 1, 1, 'last');
cutnum = datenum(yy, m, 1);
end

function v = fc(F, gkey, r, target)
h = target - gkey(r);
if h >= -4 && h <= 9, v = F(r, h + 5); else, v = NaN; end
end
