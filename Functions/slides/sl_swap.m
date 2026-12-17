function ex = sl_swap(extras, old, new)
% SL_SWAP  The list extras with the variable old replaced by new; new is added at the end if
%   old is not in the list.
ex = extras; k = strcmp(ex, old);
if any(k), ex{k} = new; else, ex{end+1} = new; end
end
