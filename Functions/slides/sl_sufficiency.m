function out = sl_sufficiency(d, cols, newsname, fac, skip, p, w, trend)
% SL_SUFFICIENCY  Informational sufficiency test of Forni and Gambetti (2014).
%   The two shocks, from the OLS VAR(p) with recursive identification, are regressed on
%   1 to 4 lags of each FRED-QD factor in turn (factors skip+1 to 7). An F test is run for
%   each regression. out.surprise and out.news hold the p-values (factor by factor, four lag
%   lengths each); a rejection at 10% means the factor predicts the shock.
%   out.surprise_joint and out.news_joint hold the p-values of the same test with all these
%   factors in the regression together, for 1 to 4 lags.
%   w: optional volatility scales (sl_covid_w.m).
%   trend: optional, true to include a linear trend in the VAR.
y = zeros(numel(d.YEAR), numel(cols));
for j = 1:numel(cols), y(:, j) = d.(cols{j}); end
T = size(y, 1);
X = ones(T - p, 1);
for l = 1:p, X = [X, y(p-l+1:T-l, :)]; end %#ok<AGROW>
if nargin > 7 && ~isempty(trend) && trend, X = [X, (p+1:T)' / T]; end
if nargin > 6 && ~isempty(w)                       % volatility scales: weighted least squares
    wr = w(p+1:end); X = X ./ repmat(wr, 1, size(X, 2)); yy = y(p+1:end, :) ./ repmat(wr, 1, size(y, 2));
else, yy = y(p+1:end, :);
end
u = yy - X * (X \ yy);
L = chol(u' * u / (size(u, 1) - size(X, 2)), 'lower');
eta = (L \ u')';
idx = [find(strcmp(cols, 'FEDGOV')), find(strcmp(cols, newsname))];
names = {'surprise', 'news'};
for s = 1:2
    e = eta(:, idx(s)); tss = sum((e - mean(e)).^2); pv = [];
    for k = skip+1:7
        for j = 1:4
            Z = ones(T - p, 1);
            for l = 1:j, Z = [Z, fac(p-l+1:T-l, k)]; end %#ok<AGROW>
            rss = sum((e - Z * (Z \ e)).^2);
            Fst = ((tss - rss) / j) / (rss / (numel(e) - j - 1));
            pv(end+1) = 1 - sl_fcdf(Fst, j, numel(e) - j - 1); %#ok<AGROW>
        end
    end
    out.(names{s}) = pv;
    pj = zeros(1, 4);                                  % all the factors together
    for j = 1:4
        Z = ones(T - p, 1);
        for l = 1:j, Z = [Z, fac(p-l+1:T-l, skip+1:7)]; end %#ok<AGROW>
        k = size(Z, 2) - 1; rss = sum((e - Z * (Z \ e)).^2);
        pj(j) = 1 - sl_fcdf(((tss - rss) / k) / (rss / (numel(e) - k - 1)), k, numel(e) - k - 1);
    end
    out.([names{s} '_joint']) = pj;
end
end
