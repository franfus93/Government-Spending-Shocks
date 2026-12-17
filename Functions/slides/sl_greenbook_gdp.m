function [key, FY_gb] = sl_greenbook_gdp(file)
% SL_GREENBOOK_GDP  Fed staff (Greenbook) forecast of real GDP growth over quarters t+1..t+4,
%   from the latest Greenbook dated before the first day of the second month of quarter t,
%   that is, before SPF forecasters answer (Philadelphia Fed Greenbook data set).
%   Where the Greenbook does not reach t+4 (five early quarters) the available quarters
%   are scaled up. key = 4*year + quarter.
G = sl_read_csv(file);
dt = sl_col(G, 'DATE');
gy = floor(dt + 1e-9); gq = round((dt - gy) * 10);
gkey = 4 * gy + gq;                      % quarter the Greenbook was made in
gdate = sl_col(G, 'GBdate');             % yyyymmdd
F = zeros(size(G.num, 1), 10);
for h = 0:9, F(:, h + 1) = sl_col(G, sprintf('gRGDPF%d', h)); end
key = zeros(0, 1); FY_gb = zeros(0, 1);
for yy = 1981:2019
    for q = 1:4
        cutoff = yy * 10000 + (3 * (q - 1) + 2) * 100 + 1;
        r = find(gdate < cutoff, 1, 'last');
        f = nan(1, 4);
        for kk = 1:4
            h = (4 * yy + q + kk) - gkey(r);
            if h >= 0 && h <= 9, f(kk) = F(r, h + 1); end
        end
        key(end+1, 1) = 4 * yy + q;            %#ok<AGROW>
        FY_gb(end+1, 1) = 4 * mean(f(~isnan(f))); %#ok<AGROW>
    end
end
end
