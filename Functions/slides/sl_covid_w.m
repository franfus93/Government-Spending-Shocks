function w = sl_covid_w(d, y, opt)
% SL_COVID_W  Volatility scales for a VAR whose sample includes the Covid quarters.
%   Returns [] (no scaling) when opt.covid is false or absent, or when 2020Q2 is not in the
%   data d. Otherwise the scales of sl_covid_scale.m, estimated for this VAR (data y).
w = [];
if ~isfield(opt, 'covid') || ~opt.covid, return; end
t0 = find(d.YEAR == 2020 & d.QUARTER == 2, 1);
if isempty(t0) || t0 <= opt.p, return; end
[w, par] = sl_covid_scale(y, opt.p, opt.lam, t0, isfield(opt, 'trend') && opt.trend);
fprintf('  Covid volatility scales: 2020Q2 %.1f, 2020Q3 %.1f, 2020Q4 %.1f, then decaying at %.2f per quarter\n', par);
end
