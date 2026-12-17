function [hid, hq, c, fw, cdur] = cx_quarterly(file)
% CX_QUARTERLY  Household consumption by calendar quarter from a household-month file.
%   file  CSV with columns NEWIDunique, date (months since 1960m1), fwt, cons
%   Monthly consumption is summed within the quarter; household-quarters with fewer than three
%   months are dropped (step001 of the Coibion et al. do-files). hq: quarters since 1960Q1.
%   cdur: spending on small durables (furniture and household equipment, entertainment
%   equipment, jewellery), part of consumption; zero if the file has no column durables.
fid = fopen(file, 'r'); if fid < 0, error('cx_quarterly:input', 'Cannot open %s', file); end
names = strsplit(strtrim(fgetl(fid)), ',');
M = textscan(fid, repmat('%f', 1, numel(names)), 'Delimiter', ',', 'CollectOutput', true); fclose(fid);
M = M{1}; col = @(n) M(:, strcmp(names, n));
x = col('cons'); x(isnan(x)) = 0;
[key, ~, g] = unique([col('NEWIDunique'), floor(col('date') / 3)], 'rows');
c = accumarray(g, x); months = accumarray(g, 1); fw = accumarray(g, col('fwt'), [], @max);
cdur = zeros(size(c));
if any(strcmp(names, 'durables')), xd = col('durables'); xd(isnan(xd)) = 0; cdur = accumarray(g, xd); end
keep = months == 3;
hid = key(keep, 1); hq = key(keep, 2); c = c(keep); fw = fw(keep); cdur = cdur(keep);
fprintf('%s: %d household-months, %d household-quarters with three months\n', file, size(M, 1), sum(keep));
end
