function v = sl_at(tq, x, yy, q)
% SL_AT  Value of a quarterly series at a given year and quarter (time as in sl_shock_series).
[~, j] = min(abs(tq - (yy + (3 * q - 1) / 12)));
v = x(j);
end
