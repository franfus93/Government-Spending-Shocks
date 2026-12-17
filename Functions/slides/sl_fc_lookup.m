function v = sl_fc_lookup(key, okey, x)
% SL_FC_LOOKUP  Values of x (dated by okey) at the dates in key; NaN where a date is missing.
%   Dates are coded as 4*year + quarter throughout.
v = nan(size(key));
[tf, loc] = ismember(key, okey);
v(tf) = x(loc(tf));
end
