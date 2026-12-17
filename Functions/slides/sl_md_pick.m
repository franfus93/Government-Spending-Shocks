function row = sl_md_pick(row, s, fields)
% SL_MD_PICK  Append to the struct row the listed fields of s, in the order given.
for j = 1:numel(fields), row.(fields{j}) = s.(fields{j}); end
end
