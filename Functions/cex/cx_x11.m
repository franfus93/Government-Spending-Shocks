function [sa, s, info] = cx_x11(y)
% CX_X11  Additive X-11 seasonal adjustment of a quarterly series.
%   sa seasonally adjusted series, s seasonal component, info.filter the seasonal filter used
%   and info.weights the final weights of the irregular (below 1 for extreme values).
%   Leading and trailing NaN are kept; the first observation is taken to be a first quarter
%   only for the grouping by quarter, which does not depend on the label.
%
%   The method is that of X-11 as run by X-12-ARIMA without a regARIMA model (Ladiray and
%   Quenneville, 2001, "Seasonal adjustment with the X-11 method"):
%     B  preliminary estimates and weights for extreme values of the irregular
%     C  the same on the series corrected with the B weights: final weights
%     D  final seasonal component, on the series corrected with the C weights
%   In each part: trend by a centred 2x4 moving average; seasonal component by a 3x3 moving
%   average of each quarter; trend by a Henderson filter on the adjusted series; seasonal
%   component by a 3x5 moving average (in part D the 3x3, 3x5 or 3x9 average chosen by the
%   moving seasonality ratio). Asymmetric weights are used at the ends of the sample (the
%   X-11 ones for the 3x3 and 3x5 averages, Musgrave's for the Henderson filters).
%   An irregular beyond 1.5 standard deviations (five-year moving) is given a weight falling
%   linearly to zero at 2.5 standard deviations.
sa = nan(size(y)); s = sa; info = struct('filter', '', 'weights', sa);
ok = find(~isnan(y)); if isempty(ok), return; end
o = y(ok(1):ok(end)); o = o(:);
if any(isnan(o)), error('cx_x11:gap', 'Missing values inside the sample'); end

% ---- part B
[sB, tB] = pass(o, o, 5, 5, [], true);
wB = xweights(o - sB - tB);
% ---- part C
c1 = o - (o - sB - tB) .* (1 - wB);
[sC, tC] = pass(c1, o, 5, 5, [], false);
wC = xweights(o - sC - tC);
% ---- part D
d1 = o - (o - sC - tC) .* (1 - wC);
t0 = filt2x4(d1); si = d1 - t0;
s0 = centre(fill_ends(seasonal(si, 3), isnan(t0)));
a0 = d1 - s0;
% Henderson filter for the final trend: 5 terms if the ratio of the irregular to the trend
% movements is below 3.5, otherwise 7 terms
c5 = henderson(a0, 5); ic = mean(abs(diff(a0 - c5))) / mean(abs(diff(c5)));
if ic < 3.5, h = 5; else, h = 7; end
tD = henderson(a0, h);
siD = replace_extremes(o - tD, wC);
% seasonal filter by the moving seasonality ratio
sp = centre(seasonal(siD, 5)); ir = siD - sp;
ny = floor(numel(o) / 4); r = zeros(4, 2);
for q = 1:4
    idx = q:4:4 * ny;
    r(q, :) = [mean(abs(diff(ir(idx)))), mean(abs(diff(sp(idx))))];
end
msr = sum(r(:, 1)) / sum(r(:, 2));
if msr < 2.5, m = 3; elseif msr < 5.5, m = 5; else, m = 9; end   % X-12 leaves 3x5 in the two grey zones as well
sD = centre(seasonal(siD, m));
s(ok(1):ok(end)) = sD; sa(ok(1):ok(end)) = o - sD;
info.filter = sprintf('3x%d seasonal, %d-term Henderson', m, h); info.weights(ok(1):ok(end)) = wC;
end

function [s, t] = pass(x, o, h, m, w, robust) %#ok<INUSL>
% one B or C pass: x the (corrected) series, o the original; returns seasonal and trend
t0 = filt2x4(x); si = x - t0;
if robust, si = robust_si(si, 3, isnan(t0)); end
s0 = centre(fill_ends(seasonal(si, 3), isnan(t0)));
t = henderson(x - s0, h);
si = x - t;
if robust, si = robust_si(si, m, false(size(si))); end
s = centre(seasonal(si, m));
end

function si = robust_si(si, m, miss)
% replace extreme values of the detrended series before averaging (tables B4 and B9)
s0 = centre(fill_ends(seasonal(si, m), miss));
ir = si - s0; ir(miss) = 0;
w = xweights(ir); w(miss) = 1;
si = replace_extremes(si, w);
end

function t = filt2x4(x)
% centred 2x4 moving average; NaN for the two observations at each end
n = numel(x); t = nan(n, 1); w = [1 2 2 2 1] / 8;
for i = 3:n - 2, t(i) = w * x(i - 2:i + 2); end
end

function s = fill_ends(s, miss)
% seasonal values lost at the ends take the value of the same quarter in the nearest year
n = numel(s); i1 = find(~miss, 1, 'first'); i2 = find(~miss, 1, 'last');
for i = i1 - 1:-1:1, s(i) = s(i + 4); end
for i = i2 + 1:n, s(i) = s(i - 4); end
end

function s = seasonal(si, m)
% 3xm moving average across years for each quarter, ignoring NaN ends, with the X-11
% asymmetric weights when fewer years are available on one side
s = nan(size(si));
for q = 1:4
    idx = q:4:numel(si); v = si(idx); k = find(~isnan(v)); if isempty(k), continue; end
    v(k) = seasonal_ma(v(k), m); s(idx) = v;
end
end

function z = seasonal_ma(v, m)
n = numel(v); z = zeros(n, 1);
switch m
    case 3, sym = [1 2 3 2 1] / 9;         asym = {[5 11 11] / 27, [3 7 10 7] / 27};
    case 5, sym = [1 2 3 3 3 2 1] / 15;    asym = {[9 17 17 17] / 60, [4 11 15 15 15] / 60, [4 8 13 13 13 9] / 60};
    case 9, sym = conv([1 1 1] / 3, ones(1, 9) / 9); asym = {};
end
h = (numel(sym) - 1) / 2;
for t = 1:n
    a = min(h, n - t); b = min(h, t - 1);          % years available after and before
    if a == h && b == h
        z(t) = sym * v(t - h:t + h);
    elseif ~isempty(asym) && a < h && b >= numel(asym{a + 1}) - a - 1
        w = asym{a + 1}; z(t) = w * v(t + a - numel(w) + 1:t + a);
    elseif ~isempty(asym) && b < h && a >= numel(asym{b + 1}) - b - 1
        w = fliplr(asym{b + 1}); z(t) = w * v(t - b:t - b + numel(w) - 1);
    else                                           % short series or 3x9: truncated weights, rescaled
        w = sym(h + 1 - b:h + 1 + a); z(t) = w * v(t - b:t + a) / sum(w);
    end
end
end

function s = centre(s)
% subtract a centred 2x4 moving average, whose end values are repeated at the ends
c = filt2x4(s); k = find(~isnan(c));
c(1:k(1) - 1) = c(k(1)); c(k(end) + 1:end) = c(k(end));
s = s - c;
end

function t = henderson(x, h)
% Henderson trend filter of 5 or 7 terms, with Musgrave's asymmetric weights at the ends
if h == 5, w = [-0.07343 0.29371 0.55944 0.29371 -0.07343]; R = 0.001;
else,      w = [-0.05874 0.05874 0.29371 0.41259 0.29371 0.05874 -0.05874]; R = 4.5; end
n = numel(x); m = (h - 1) / 2; t = zeros(n, 1); D = 4 / (pi * R^2);
for i = 1:n
    a = min(m, n - i); b = min(m, i - 1);
    if a == m && b == m, t(i) = w * x(i - m:i + m); continue; end
    if a < m, M = m + 1 + a; ww = w; else, M = m + 1 + b; ww = fliplr(w); end
    j = (1:M)'; rest = (M + 1:h)';
    v = ww(1:M)' + sum(ww(rest)) / M + ((j - (M + 1) / 2) * D / (1 + M * (M - 1) * (M + 1) * D / 12)) * sum((rest - (M + 1) / 2) .* ww(rest)');
    if a < m, t(i) = v' * x(i + a - M + 1:i + a); else, t(i) = flipud(v)' * x(i - b:i - b + M - 1); end
end
end

function w = xweights(ir)
% weights of the irregular: 1 within 1.5 standard deviations, 0 beyond 2.5, linear in between;
% the standard deviation is computed over five years centred on each year, twice, the second
% time without the values beyond 2.5 standard deviations
n = numel(ir); ny = ceil(n / 4); yr = ceil((1:n)' / 4); sig = zeros(ny, 1); keep = true(n, 1);
for it = 1:2
    for k = 1:ny
        c = min(max(k, 3), max(ny - 2, 3)); in = yr >= c - 2 & yr <= c + 2 & keep;
        sig(k) = sqrt(mean(ir(in).^2));
    end
    keep = abs(ir) <= 2.5 * sig(yr);
end
sg = sig(yr); w = min(1, max(0, 2.5 - abs(ir) ./ sg));
end

function si = replace_extremes(si, w)
% a value with weight below 1 is replaced by the mean of its weighted self and the four
% nearest full-weight values of the same quarter
for q = 1:4
    idx = (q:4:numel(si))'; v = si(idx); ww = w(idx); full = find(ww >= 1 & ~isnan(v));
    for k = find(ww < 1 & ~isnan(v))'
        if isempty(full), continue; end
        [~, o] = sort(abs(full - k)); near = full(o(1:min(4, numel(o))));
        v(k) = (ww(k) * v(k) + sum(v(near))) / (ww(k) + numel(near));
    end
    si(idx) = v;
end
end
