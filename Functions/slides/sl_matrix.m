function y = sl_matrix(d, cols)
% SL_MATRIX  The series named in cols, as the columns of a matrix.
y = zeros(numel(d.YEAR), numel(cols));
for j = 1:numel(cols), y(:, j) = d.(cols{j}); end
end
