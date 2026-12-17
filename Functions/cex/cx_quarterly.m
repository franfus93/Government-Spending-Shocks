function [hid, hq, c, fw, cdur, csvc] = cx_quarterly(file, opt)
% CX_QUARTERLY  Household consumption by calendar quarter from a household-month file.
%   file  CSV with columns NEWIDunique, date (months since 1960m1), fwt, cons
%   Monthly consumption is summed within the quarter; household-quarters with fewer than three
%   months are dropped (step001 of the Coibion et al. do-files). hq: quarters since 1960Q1.
%   cdur: spending on small durables (furniture and household equipment, entertainment
%   equipment, jewellery), part of consumption; zero if the file has no column durables.
%   csvc: spending on the services items, counted once (in the authors' consumption measure
%   they are counted twice); zero if the file has no column services.
%   opt   optional struct of changes made to monthly consumption before it is summed. They
%         reproduce the series of Mangiante and Meichtry (see cex_inequality.m):
%     opt.food_home   [factor first_month last_month]: food at home (column foodhome) is
%                     multiplied by the factor in these months (months since 1960m1)
%     opt.drop_new_services  true: the services items whose code was introduced after 2010
%                     (column services_new) are left out
%     opt.twice_from  month: the spending reported in interviews held in this month or later
%                     is counted twice. The interview month is the month after each run of
%                     three consecutive reference months of a household.
fid = fopen(file, 'r'); if fid < 0, error('cx_quarterly:input', 'Cannot open %s', file); end
names = strsplit(strtrim(fgetl(fid)), ',');
M = textscan(fid, repmat('%f', 1, numel(names)), 'Delimiter', ',', 'CollectOutput', true); fclose(fid);
M = M{1}; col = @(n) M(:, strcmp(names, n));
x = col('cons'); x(isnan(x)) = 0;
if nargin > 1 && ~isempty(opt)
    dte = col('date');
    if isfield(opt, 'food_home') && any(strcmp(names, 'foodhome'))
        fh = col('foodhome'); fh(isnan(fh)) = 0;
        k = dte >= opt.food_home(2) & dte <= opt.food_home(3);
        x(k) = x(k) + (opt.food_home(1) - 1) * fh(k);
    end
    if isfield(opt, 'drop_new_services') && opt.drop_new_services && any(strcmp(names, 'services_new'))
        sn = col('services_new'); sn(isnan(sn)) = 0;
        x = x - 2 * sn;                                % they carry weight 2 in consumption
    end
    if isfield(opt, 'twice_from')
        [srt, o] = sortrows([col('NEWIDunique'), dte]);
        first = [true; srt(2:end, 1) ~= srt(1:end-1, 1)]; idx = (1:size(srt, 1))';
        start = idx .* first; for i = 2:numel(start), if start(i) == 0, start(i) = start(i - 1); end, end
        block = floor((idx - start) / 3);              % runs of three months: one interview each
        [~, ~, gb] = unique([srt(:, 1), block], 'rows');
        interview = accumarray(gb, srt(:, 2), [], @max) + 1;
        twice = false(size(x)); twice(o) = interview(gb) >= opt.twice_from;
        x(twice) = 2 * x(twice);
    end
end
[key, ~, g] = unique([col('NEWIDunique'), floor(col('date') / 3)], 'rows');
c = accumarray(g, x); months = accumarray(g, 1); fw = accumarray(g, col('fwt'), [], @max);
cdur = zeros(size(c));
if any(strcmp(names, 'durables')), xd = col('durables'); xd(isnan(xd)) = 0; cdur = accumarray(g, xd); end
csvc = zeros(size(c));
if any(strcmp(names, 'services')), xs = col('services'); xs(isnan(xs)) = 0; csvc = accumarray(g, xs); end
keep = months == 3;
hid = key(keep, 1); hq = key(keep, 2); c = c(keep); fw = fw(keep); cdur = cdur(keep); csvc = csvc(keep);
fprintf('%s: %d household-months, %d household-quarters with three months\n', file, size(M, 1), sum(keep));
end
