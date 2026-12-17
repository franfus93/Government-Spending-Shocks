function row = sl_rr_row(block, spec, stat, z)
% SL_RR_ROW  One table row for a statistic z (a column of draws): median, 68% band and the
%   share of positive draws, with three descriptive fields first.
[~, p, q] = sl_rr_band(z);
row = struct('block', block, 'spec', spec, 'stat', stat, 'median', q(2), 'lo', q(1), 'hi', q(3), 'P_pos', p);
end
