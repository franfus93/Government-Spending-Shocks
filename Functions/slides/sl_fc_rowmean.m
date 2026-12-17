function m = sl_fc_rowmean(X)
% SL_FC_ROWMEAN  Mean of each row over the values that are not missing (NaN if all are missing).
ok = ~isnan(X); X(~ok) = 0;
m = sum(X, 2) ./ sum(ok, 2);
end
