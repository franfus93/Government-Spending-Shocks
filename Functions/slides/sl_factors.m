function fac = sl_factors(file, kmax)
% SL_FACTORS  Principal-component factors from FRED-QD with the EM algorithm of Stock and
%   Watson for missing values and the Bai-Ng criterion for the number of factors
%   (McCracken and Ng). Same steps as Functions/get_factors.m, written without toolbox
%   functions: transform each series with its code, drop the first two rows, remove
%   outliers, standardise, iterate.
%
%   NOTE ON DATES. As in get_factors.m, the rows kept are the FRED-QD quarters 1981Q3 to
%   2019Q3 (153 rows), which are then lined up with the VAR sample 1981Q4 to 2019Q4. The
%   factors therefore enter one quarter earlier than their FRED-QD date.
Q = sl_read_csv(file);
tcode = Q.num(2, 2:end);                 % row "transform"
raw = Q.num(2:end, 2:end);               % transform row followed by the data, as in get_factors.m
Tq = 155;                                % 1981.5 : 0.25 : 2020.0
raw = raw(1:Tq, :);
[T, N] = size(raw);
yt = nan(T, N);
for i = 1:N
    x = raw(:, i); y = nan(T, 1);
    switch tcode(i)
        case 1, y = x;
        case 2, y(2:end) = x(2:end) - x(1:end-1);
        case 3, y(3:end) = x(3:end) - 2 * x(2:end-1) + x(1:end-2);
        case 4, if min(x(~isnan(x))) > 1e-6, y = log(x); end
        case 5, if min(x(~isnan(x))) > 1e-6, lx = log(x); y(2:end) = lx(2:end) - lx(1:end-1); end
        case 6, if min(x(~isnan(x))) > 1e-6, lx = log(x); y(3:end) = lx(3:end) - 2 * lx(2:end-1) + lx(1:end-2); end
        case 7, y1 = zeros(T, 1); y1(2:end) = (x(2:end) - x(1:end-1)) ./ x(1:end-1); y(3:end) = y1(3:end) - y1(2:end-1);
    end
    yt(:, i) = y;
end
yt = yt(3:end, :);
% outliers: more than 10 interquartile ranges from the median
[T, N] = size(yt);
for i = 1:N
    v = yt(~isnan(yt(:, i)), i);
    if isempty(v), continue; end
    qq = sl_pctile(v, [25 50 75]);
    yt(abs(yt(:, i) - qq(2)) > 10 * (qq(3) - qq(1)), i) = NaN;
end
% EM algorithm
miss = isnan(yt);
x2 = yt;
for i = 1:N, x2(miss(:, i), i) = mean(yt(~miss(:, i), i)); end
[x3, mu, sd] = standardise(x2);
[fhat, lam] = pc(x3, kmax);
chat0 = fhat * lam'; err = 999; it = 0;
while err > 1e-6 && it < 50
    it = it + 1;
    fill = chat0 .* sd + mu;
    x2 = yt; x2(miss) = fill(miss);
    [x3, mu, sd] = standardise(x2);
    r = baing(x3, kmax);
    if r == 0, r = kmax; end
    [fhat, lam] = pc(x3, r);
    chat = fhat * lam';
    err = sum(sum((chat - chat0).^2)) / sum(sum(chat0.^2));
    chat0 = chat;
end
fac = fhat;
end

function [z, mu, sd] = standardise(x)
T = size(x, 1);
mu = repmat(mean(x, 1), T, 1);
sd = repmat(std(x, 0, 1), T, 1);
z = (x - mu) ./ sd;
end

function [fhat, lam] = pc(X, nfac)
N = size(X, 2);
[U, ~, ~] = svd(X' * X);
lam = U(:, 1:nfac) * sqrt(N);
fhat = X * lam / N;
end

function r = baing(X, kmax)
% Bai and Ng (2002) criterion PC_p2
[T, N] = size(X);
NT = N * T; NT1 = N + T;
CT = (NT1 / NT) * log(min(N, T)) * (1:kmax);
if T < N
    [U, ~, ~] = svd(X * X');
    F0 = sqrt(T) * U; L0 = X' * F0 / T;
else
    [U, ~, ~] = svd(X' * X);
    L0 = sqrt(N) * U; F0 = X * L0 / N;
end
IC = zeros(1, kmax + 1);
for i = 1:kmax
    e = X - F0(:, 1:i) * L0(:, 1:i)';
    IC(i) = log(mean(sum(e .* e / T, 1))) + CT(i);
end
IC(kmax + 1) = log(mean(sum(X .* X / T, 1)));
[~, r] = min(IC);
if r > kmax, r = 0; end
end
