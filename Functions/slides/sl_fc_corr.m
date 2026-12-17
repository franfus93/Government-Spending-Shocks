function c = sl_fc_corr(a, b)
% SL_FC_CORR  Correlation of two series.
c = corrcoef(a, b); c = c(1, 2);
end
