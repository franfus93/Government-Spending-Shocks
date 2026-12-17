function v = sl_lookup(key, okey, x)
% SL_LOOKUP  Values of x (dated okey) at the dates key; NaN where a date is missing.
v = nan(size(key));
ok = ~isnan(okey);
[tf, loc] = ismember(key, okey(ok));
x = x(ok); v(tf) = x(loc(tf));
end
