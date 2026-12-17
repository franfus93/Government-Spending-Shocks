function sl_report(tag, z)
% SL_REPORT  Print the median and 68% band at impact, quarter 4 and quarter 8, and the
%   posterior probability that the response cumulated over the first year is positive.
q = sl_pctile(z, [16 50 84]);
fprintf('  %-34s impact %+.2f [%+.2f, %+.2f]   quarter 4 %+.2f [%+.2f, %+.2f]   quarter 8 %+.2f [%+.2f, %+.2f]   P(cumulated over first year > 0) %.2f\n', ...
    tag, q(2,1), q(1,1), q(3,1), q(2,5), q(1,5), q(3,5), q(2,9), q(1,9), q(3,9), mean(sum(z(:, 1:5), 2) > 0));
end
