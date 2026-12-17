%% cex_build_households.m  -  Household consumption from the raw Consumer Expenditure Survey files
%
%  "Fiscal anticipation and consumption inequality" (Dhamija, Fusari and Tara)
%
%  The household file of Coibion, Gorodnichenko, Kueng and Silvia (2017) ends in early 2011.
%  This script builds the same consumption measure from the public-use Interview files of the
%  Bureau of Labor Statistics, so that cex_inequality.m can continue the inequality series.
%
%  For every interview, the three months before the interview month are reference months.
%  Consumption in a month is the sum of the monthly expenditure records (MTBI files) over the
%  expenditure codes listed in Data/cex/ucc_consumption_map.csv, each times its weight, divided
%  by the all-items consumer price index (Data/cex/cpi_all_items.csv, 1982-84 = 1).
%
%  The list of codes was recovered by matching the authors' households to the raw files for
%  2006-2010: their consumption equals nondurables plus services plus small durables, where
%  "nondurables" already contains the services items, so services carry weight 2. Codes
%  introduced after 2010 are assigned from the BLS hierarchical groupings and data dictionary
%  (column "source" of the mapping file). Households that report no food spending in one of
%  their interviews are left out, as in the authors' file.
%
%  Two changes in the survey cannot be removed by the mapping:
%   - from the second quarter of 2023 dining out is asked in one question that includes alcohol,
%     and reported spending on food away from home is markedly higher than before;
%   - from the second quarter of 2024 food at home is no longer collected and is approximated
%     from total grocery purchases (see below).
%
%  Input: the yearly Interview zip files (intrvw06.zip, intrvw07.zip, ...) downloaded from
%   https://www.bls.gov/cex/pumd_data.htm, in the folder given by the environment variable
%   CEX_RAW_DIR (default Data/cex/raw). They are not in the repository (about 1.5 GB).
%  Output: Data/cex/CEX_households_raw.csv (household, month, weight, consumption, and the part of
%   consumption that is small durables: furniture, entertainment equipment, jewellery, and the
%   services items counted once, and the services items whose code was introduced after 2010), in the
%   format of CGK_Expenditures.csv. A zipped copy is in the repository, so this script only
%   needs to be rerun to add years.
%
%  Run from the repository root:  >> cex_build_households
%  Needs no toolbox. Also runs in GNU Octave.

clear; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'Functions', 'slides'), fullfile(root, 'Functions', 'cex'));
raw = getenv('CEX_RAW_DIR'); if isempty(raw), raw = fullfile(root, 'Data', 'cex', 'raw'); end
FIRST = 2006;                                   % first year file to read

map = sl_read_csv(fullfile(root, 'Data', 'cex', 'ucc_consumption_map.csv'));
ucc = sl_col(map, 'ucc'); wgt = sl_col(map, 'weight');
isfood = ismember(map.text(:, strcmp(map.names, 'component')), {'foodhome', 'foodaway'});
isdur = ismember(map.text(:, strcmp(map.names, 'component')), {'furniture', 'entertainD', 'jewelry'});   % the small durables
% services codes that are not in the authors' file because they were introduced after 2010
isnew = strncmp(map.text(:, strcmp(map.names, 'source')), 'assigned', 8) & wgt == 2;
cpi = sl_read_csv(fullfile(root, 'Data', 'cex', 'cpi_all_items.csv'));
cpi_date = (sl_col(cpi, 'year') - 1960) * 12 + sl_col(cpi, 'month') - 1;      % months since 1960m1
cpi_val = sl_col(cpi, 'cpi') / 100;

zips = dir(fullfile(raw, 'intrvw*.zip'));
yy = arrayfun(@(z) sscanf(z.name, 'intrvw%d'), zips); yy = yy + 1900 + 100 * (yy < 79);
[yy, o] = sort(yy); zips = zips(o); zips = zips(yy >= FIRST);
if isempty(zips), error('cex_build_households:input', 'No intrvwYY.zip files for %d or later in %s', FIRST, raw); end

done = {}; H = []; food = zeros(0, 2);                              % H: household, month, weight, consumption
tmp = tempname; mkdir(tmp);
for z = 1:numel(zips)
    files = unzip(fullfile(raw, zips(z).name), tmp);
    for j = 1:numel(files)                                              % some versions return paths relative to tmp
        if ~exist(files{j}, 'file'), files{j} = fullfile(tmp, files{j}); end
    end
    isf = ~cellfun(@isempty, regexpi(files, 'fmli\d{3}x?\.csv$'));
    for f = files(isf)
        [~, name] = fileparts(f{1}); q = lower(name(5:7));              % quarter of interview, e.g. 191
        % a first-quarter file appears in two year files; the later one (suffix x) is the final
        % version and replaces the earlier one, unless it holds fewer interviews (2025Q1)
        k = find(strcmp(done, q)); replace = false;
        if ~isempty(k)
            if numel(name) <= 7, continue; end
            Fx = cx_read_columns(f{1}, {'NEWID'});
            if size(Fx, 1) < sum(H(:, 5) == str2double(q)) / 3
                fprintf('%s: kept the earlier version, the later one has fewer interviews\n', name); continue;
            end
            replace = true;
        end
        if replace, H(H(:, 5) == str2double(q), :) = []; end
        k2 = find(~cellfun(@isempty, regexpi(files, ['mtbi' name(5:end) '\.csv$'])), 1);
        if isempty(k2), error('cex_build_households:input', 'No expenditure file for %s', name); end
        mt = files{k2};
        F = cx_read_columns(f{1}, {'NEWID', 'FINLWT21', 'QINTRVMO', 'QINTRVYR'});
        M = cx_read_columns(mt, {'NEWID', 'UCC', 'COST', 'REF_MO', 'REF_YR'});
        idate = (F(:, 4) - 1960) * 12 + F(:, 3) - 1;
        % Food at home (code 790240) is not collected after the first quarter of 2024; only total
        % grocery purchases (790210), which include non-food items, remain. From then on food at
        % home is total grocery purchases times the ratio of the two over the last four quarters
        % in which both were collected.
        s240 = sum(M(M(:, 2) == 790240, 3)); s210 = sum(M(M(:, 2) == 790210, 3));
        if s240 > 0
            food = [food; s240, s210]; food = food(max(1, end - 3):end, :); %#ok<AGROW>
        elseif ~isempty(food)
            share = sum(food(:, 1)) / sum(food(:, 2));
            k = M(:, 2) == 790210; M(k, 2) = 790240; M(k, 3) = M(k, 3) * share;
            fprintf('%s: food at home taken as %.3f of grocery purchases\n', name, share);
        end
        [tf, loc] = ismember(M(:, 2), ucc);
        M = M(tf, :); w = wgt(loc(tf)); fd = isfood(loc(tf)); du = isdur(loc(tf)); nw = isnew(loc(tf));
        mdate = (M(:, 5) - 1960) * 12 + M(:, 4) - 1;
        n = size(F, 1); Hq = zeros(3 * n, 9);
        [tf, loc] = ismember(M(:, 1), F(:, 1));
        food_int = accumarray(loc(tf & fd), M(tf & fd, 3), [n, 1]);     % food spending reported in the interview
        for lag = 1:3                                                   % the three reference months
            rows = (lag - 1) * n + (1:n);
            d = idate - lag;
            [tf, loc] = ismember([M(:, 1), mdate], [F(:, 1), d], 'rows');
            c = accumarray(loc(tf), M(tf, 3) .* w(tf), [n, 1]);
            cdu = accumarray(loc(tf & du), M(tf & du, 3) .* w(tf & du), [n, 1]);   % of which small durables
            csv = accumarray(loc(tf & w == 2), M(tf & w == 2, 3), [n, 1]);         % services items, counted once
            csn = accumarray(loc(tf & nw), M(tf & nw, 3), [n, 1]);                 % of which codes introduced after 2010
            [~, ic] = ismember(d, cpi_date);
            if any(ic == 0), error('cex_build_households:cpi', 'No consumer price index for a month in %s', name); end
            Hq(rows, :) = [1e7 + floor(F(:, 1) / 10), d, round(F(:, 2)), c ./ cpi_val(ic), repmat(str2double(q), n, 1), food_int, cdu ./ cpi_val(ic), csv ./ cpi_val(ic), csn ./ cpi_val(ic)];
        end
        H = [H; Hq]; done{end+1} = q; %#ok<AGROW>
        fprintf('%s: %d interviews, mean monthly consumption %.0f (1982-84 dollars)\n', name, n, mean(Hq(:, 4)));
    end
    rmdir(tmp, 's'); mkdir(tmp);
end
rmdir(tmp, 's');
% The authors' file leaves out households that report no food spending in one of their
% interviews (found by comparing it with the raw files for 2006-2010); the same is done here.
nofood = unique(H(H(:, 6) <= 0, 1));
fprintf('%d of %d households dropped: no food spending in an interview\n', numel(nofood), numel(unique(H(:, 1))));
H = H(~ismember(H(:, 1), nofood), :);
H = sortrows(H(:, [1 2 3 4 7 8 9]), [1 2]);
out = fullfile(root, 'Data', 'cex', 'CEX_households_raw.csv');
fid = fopen(out, 'w'); fprintf(fid, 'NEWIDunique,date,fwt,cons,durables,services,services_new\n'); fprintf(fid, '%d,%d,%d,%.6g,%.6g,%.6g,%.6g\n', H'); fclose(fid);
fprintf('written: %s (%d household-months, %d to %d)\n', out, size(H, 1), 1960 + floor(min(H(:, 2)) / 12), 1960 + floor(max(H(:, 2)) / 12));
