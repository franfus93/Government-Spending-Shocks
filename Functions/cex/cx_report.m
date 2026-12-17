function cx_report(name, other, a, b)
% CX_REPORT  Print how close two series are over their common sample.
k = ~isnan(a) & ~isnan(b);
if sum(k) < 3, return; end
c = corrcoef(a(k), b(k));
fprintf('%-14s %-22s %6d %8.4f %+10.4f %10.4f\n', name, other, sum(k), c(1, 2), mean(a(k) - b(k)), max(abs(a(k) - b(k))));
end
