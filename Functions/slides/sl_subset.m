function s = sl_subset(d, keep)
% SL_SUBSET  Keep the rows of every series in the data struct for which keep is true.
s = d; n = numel(d.YEAR); fn = fieldnames(d);
for j = 1:numel(fn)
    if size(d.(fn{j}), 1) == n, s.(fn{j}) = d.(fn{j})(keep, :); end
end
end
