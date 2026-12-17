function [news, sur] = sl_irfs(d, cols, newsname, opt)
% SL_IRFS  Responses to the news shock and to the surprise shock.
%   cols      cell of variable names in VAR order (fields of d)
%   newsname  the news variable (its innovation is the news shock)
%   news, sur arrays (draw, horizon, variable), variables in the order of cols
y = zeros(numel(d.YEAR), numel(cols));
for j = 1:numel(cols), y(:, j) = d.(cols{j}); end
if any(isnan(y(:))), error('sl_irfs:nan', 'Missing values in the VAR data'); end
opt.w = sl_covid_w(d, y, opt);
irf = sl_minnesota_irf(y, opt);
news = irf(:, :, :, strcmp(cols, newsname));
sur  = irf(:, :, :, strcmp(cols, 'FEDGOV'));
end
