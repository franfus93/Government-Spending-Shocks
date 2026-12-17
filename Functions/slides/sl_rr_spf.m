function S = sl_rr_spf(file, d)
% SL_RR_SPF  Columns of an SPF file (YEAR, QUARTER, series...) matched to the quarters of d.
%   Returns a struct with one field per column of the file.
G = sl_read_csv(file);
gkey = 4 * sl_col(G, 'YEAR') + sl_col(G, 'QUARTER');
[tf, loc] = ismember(4 * d.YEAR + d.QUARTER, gkey);
for j = 1:numel(G.names)
    v = nan(numel(d.YEAR), 1); v(tf) = G.num(loc(tf), j); S.(sl_fieldname(G.names{j})) = v;
end
end
