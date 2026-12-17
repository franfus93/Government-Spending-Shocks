function Q = sl_fc_bos(file)
% SL_FC_BOS  Philadelphia Fed Business Outlook Survey, diffusion indexes, as seen at each SPF round.
%   The survey of the FIRST month of each quarter is used: it is published in the third week of
%   that month, before SPF forecasters answer.
%   Q.key 4*year + quarter (1981-2019);  Q.GAF future general activity, Q.GAC current general
%   activity, Q.NOF future new orders, Q.NEF future employment, Q.dGAF change in GAF over the
%   three months before.
T = sl_read_csv(file);
mon = {'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'};
nr = size(T.text, 1); mkey = nan(nr, 1);                 % 12*year + month
for i = 1:nr
    f = regexp(T.text{i, 1}, '-', 'split');
    yy = str2double(f{2}); if yy >= 60, yy = 1900 + yy; else, yy = 2000 + yy; end
    mkey(i) = 12 * yy + find(strcmp(mon, f{1}));
end
names = {'GAF', 'GAC', 'NOF', 'NEF'}; n = 0;
for yy = 1981:2019
    for q = 1:4
        n = n + 1; Q.key(n, 1) = 4 * yy + q;
        r = find(mkey == 12 * yy + 3 * (q - 1) + 1);
        for j = 1:4, Q.(names{j})(n, 1) = T.num(r, strcmp(T.names, names{j})); end
        Q.dGAF(n, 1) = T.num(r, strcmp(T.names, 'GAF')) - T.num(mkey == mkey(r) - 3, strcmp(T.names, 'GAF'));
    end
end
end
