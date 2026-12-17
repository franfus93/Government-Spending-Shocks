function f = sl_fieldname(name)
% SL_FIELDNAME  Turn a column name into a valid field name: characters other than letters,
%   digits and underscores become underscores (RAMEY.1 -> RAMEY_1), and a name that does not
%   start with a letter gets the prefix x.
f = regexprep(strtrim(name), '[^A-Za-z0-9_]', '_');
if isempty(f) || ~isletter(f(1)), f = ['x' f]; end
end
