function [sa, s] = cx_x11(y)
% CX_X11  Additive seasonal adjustment of a quarterly series with the X-11 filters.
%   sa seasonally adjusted series, s seasonal component. Leading and trailing NaN are kept.
%   Steps: (1) trend by a centred 2x4 moving average; (2) seasonal component by a 3x3 moving
%   average of each quarter's detrended values, centred to sum to zero over a year; (3) trend
%   by a 5-term Henderson filter on the adjusted series; (4) seasonal component by a 3x5
%   moving average, centred. At the ends of the sample the filters use the available
%   observations with weights rescaled to sum to one.
%   This is the core of X-11. It leaves out what X-12 adds on top: the replacement of extreme
%   values and the asymmetric end-point filters, so results differ slightly from X-12.
sa = nan(size(y)); s = sa; ok = find(~isnan(y));
if isempty(ok), return; end
y0 = y(ok(1):ok(end)); y0 = y0(:);
if any(isnan(y0)), error('cx_x11:gap', 'Missing values inside the sample'); end
t1 = filt(y0, [1 2 2 2 1] / 8);
s1 = centre(seasonal(y0 - t1, [1 2 3 2 1] / 9));
t2 = filt(y0 - s1, [-0.073 0.294 0.558 0.294 -0.073]);
s2 = centre(seasonal(y0 - t2, [1 2 3 3 3 2 1] / 15));
s(ok(1):ok(end)) = s2; sa(ok(1):ok(end)) = y0 - s2;
end

function z = filt(x, w)
% symmetric filter; at the ends the weights that fall inside the sample are rescaled
n = numel(x); h = (numel(w) - 1) / 2; z = zeros(n, 1);
for t = 1:n
    k = max(1, t - h):min(n, t + h); ww = w(k - t + h + 1);
    z(t) = sum(ww(:) .* x(k)) / sum(ww);
end
end

function s = seasonal(si, w)
% moving average across years, quarter by quarter
s = zeros(size(si));
for q = 1:4, idx = q:4:numel(si); s(idx) = filt(si(idx), w); end
end

function s = centre(s)
s = s - filt(s, [1 2 2 2 1] / 8);
end
