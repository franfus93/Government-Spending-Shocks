function S = cx_series(A, B, label, breaks, whole, opt)
% CX_SERIES  Quarterly inequality series from the two household sources, spliced and adjusted.
%   A, B   structs with fields hid, hq, c, fw (household, quarter, consumption, weight):
%          A the authors' household file, B the households built from the raw survey files
%   label  text printed with the checks
%   breaks optional [year quarter] rows: the quarters replaced by the mean of the adjacent
%          quarters because household identifiers change (default: 1982Q1 and 1986Q1, as in
%          the authors' code). The survey redesigns of 1996 and 2005 cause the same problem.
%   whole  optional, true: the trimming limits are the 1st and 99th percentiles (not weighted)
%          of all the household-quarters used, A to 2010Q4 and B from 2011Q1, instead of those
%          of A. Default false.
%   opt    optional struct passed to cx_moments.m: opt.previous = false uses every household with
%          three months in the quarter; opt.byquarter = true trims within each quarter. With
%          opt.previous = false no quarter is replaced for a break in identifiers.
%   Steps: trimming limits from A (1st and 99th percentiles of positive consumption); moments by
%   quarter for each source (cx_moments.m); A to 2010Q4 and B from 2011Q1; the two quarters with
%   a break in household identifiers (1982Q1, 1986Q1) and quarters without interviews replaced
%   by the mean of the adjacent quarters; the series stop before quarters with fewer than 1000
%   households; seasonal adjustment (cx_x11.m).
%   S.qs quarters since 1960Q1, S.raw and S.adj (one column per measure, see cx_moments.m),
%   S.nh households, S.source (1 = A, 2 = B), S.year, S.quarter
if nargin < 4 || isempty(breaks), breaks = [1982 1; 1986 1]; end
pos = A.c > 0;
lim = cx_wpctile(A.c(pos), A.fw(pos), [1 99]);
if nargin > 4 && ~isempty(whole) && whole
    SPL = (2011 - 1960) * 4; pool = sort([A.c(pos & A.hq < SPL); B.c(B.c > 0 & B.hq >= SPL)]); n = numel(pool);
    lim = interp1((1:n)', pool, 1 + (n - 1) * [0.01 0.99]);
end
fprintf('\n%s: trimming limits (1982-84 dollars per quarter) %.0f and %.0f\n', label, lim);
if nargin < 6, opt = []; end
if ~isempty(opt) && isfield(opt, 'previous') && ~opt.previous, breaks = zeros(0, 2); end   % no matching, no break
[qa, ra, na] = cx_moments(A.hid, A.hq, A.c, A.fw, lim, opt);
[qb, rb, nb] = cx_moments(B.hid, B.hq, B.c, B.fw, lim, opt);   % same limits, so that the earlier series are unchanged

% how close the two sources are where they overlap (not seasonally adjusted). From 2007Q2: in
% the earlier quarters the raw-file series are higher, for a reason not yet identified; those
% quarters are not used, the splice is in 2011.
LAB = {'sd_ln', 'p9010_ln', 'p9050_ln', 'p5010_ln', 'gini', 'gini_nozero', 'gini_ln'};
[tf, loc] = ismember(qb, qa); ov = tf & ~isnan(rb(:, 1)) & qb >= (2007 - 1960) * 4 + 1; ov(tf) = ov(tf) & ~isnan(ra(loc(tf), 1));
fprintf('overlap of the two household files, %dQ%d to %dQ%d, not seasonally adjusted\n', 1960 + floor(min(qb(ov)) / 4), ...
    mod(min(qb(ov)), 4) + 1, 1960 + floor(max(qb(ov)) / 4), mod(max(qb(ov)), 4) + 1);
fprintf('%-14s %-22s %6s %8s %10s %10s\n', 'series', 'compared with', 'obs', 'corr', 'mean gap', 'max gap');
for j = 1:numel(LAB), cx_report(LAB{j}, 'authors'' households', rb(ov, j), ra(loc(ov), j)); end

% splice
SPLICE = (2011 - 1960) * 4;                      % 2011Q1
qs = (min(qa):max(qb))'; keep_b = qb >= SPLICE & nb > 0;
raw = nan(numel(qs), 7); nh = zeros(numel(qs), 1); source = ones(numel(qs), 1);
[~, ia] = ismember(qa(qa < SPLICE), qs); raw(ia, :) = ra(qa < SPLICE, :); nh(ia) = na(qa < SPLICE);
[~, ib] = ismember(qb(keep_b), qs); raw(ib, :) = rb(keep_b, :); nh(ib) = nb(keep_b); source(qs >= SPLICE) = 2;
MINHH = 1000;                                    % (2025Q3 and 2025Q4: interviews were suspended in late 2025)
T = find(nh >= MINHH, 1, 'last');
fprintf('series end in %dQ%d; later quarters have fewer than %d households\n', 1960 + floor(qs(T) / 4), mod(qs(T), 4) + 1, MINHH);
qs = qs(1:T); raw = raw(1:T, :); nh = nh(1:T); source = source(1:T);
year = 1960 + floor(qs / 4); quarter = mod(qs, 4) + 1;
for t = find(ismember([year, quarter], breaks, 'rows'))'         % their "time==10 | time==26", and any added
    raw(t, :) = (raw(t - 1, :) + raw(t + 1, :)) / 2;
end
gap = find(isnan(raw(:, 1)) & (1:T)' > 1 & (1:T)' < T)';
for t = gap, raw(t, :) = (raw(t - 1, :) + raw(t + 1, :)) / 2; fprintf('%dQ%d interpolated: too few households\n', year(t), quarter(t)); end

% seasonal adjustment
adj = nan(size(raw));
for j = 1:size(raw, 2), adj(:, j) = cx_x11(raw(:, j)); end
S = struct('qs', qs, 'raw', raw, 'adj', adj, 'nh', nh, 'source', source, 'year', year, 'quarter', quarter);
end
