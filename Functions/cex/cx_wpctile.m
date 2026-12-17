function q = cx_wpctile(x, w, p)
% CX_WPCTILE  Weighted percentiles as Stata's "summarize [fw=w], detail" computes them.
%   x values, w frequency weights, p percentiles (0-100). x must have no missing values.
%   With W the sum of weights and P = W*p/100, the percentile is the first sorted value whose
%   cumulative weight exceeds P, or the mean of that value and the one before it when the
%   cumulative weight of the one before equals P exactly.
[x, o] = sort(x(:)); cw = cumsum(w(o)); W = cw(end);
q = nan(size(p));
for j = 1:numel(p)
    P = W * p(j) / 100;
    i = find(cw > P, 1, 'first');
    if isempty(i), i = numel(x); end
    if i > 1 && cw(i - 1) == P, q(j) = (x(i - 1) + x(i)) / 2; else, q(j) = x(i); end
end
end
