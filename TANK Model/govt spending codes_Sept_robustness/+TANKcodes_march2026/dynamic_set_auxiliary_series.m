function ds = dynamic_set_auxiliary_series(ds, params)
%
% Computes auxiliary variables of the dynamic model
%
ds.AUX_EXO_LAG_33_0=ds.eg_news;
ds.AUX_EXO_LAG_33_1=ds.AUX_EXO_LAG_33_0(-1);
ds.AUX_EXO_LAG_33_2=ds.AUX_EXO_LAG_33_1(-1);
ds.AUX_EXO_LAG_33_3=ds.AUX_EXO_LAG_33_2(-1);
end
