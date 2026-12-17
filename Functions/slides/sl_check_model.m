function M = sl_check_model(root, tag)
% SL_CHECK_MODEL  The two models of the slides, for the specification checks.
%   tag  'bvar'  (slides_bvar.m)  or  'favar' (slides_favar.m: no bond yield, three FRED-QD factors)
%   M.d data, M.extras macro variables after consumption, M.nf number of factors, M.tag, M.name
M.tag = tag; M.name = upper(tag);
if strcmp(tag, 'bvar')
    M.extras = {'SUR', 'x10YBOND', 'FED_FUNDS', 'CSCICP03USM665S'}; M.nf = 0;
else
    M.extras = {'SUR', 'FED_FUNDS', 'CSCICP03USM665S'}; M.nf = 3;
end
M.d = sl_load_data(root, M.nf);
end
