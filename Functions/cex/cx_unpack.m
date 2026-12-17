function cx_unpack(src, name)
% CX_UNPACK  Unzip an input file of the inequality scripts on the first run.
if ~exist(fullfile(src, [name '.csv']), 'file') && exist(fullfile(src, [name '.zip']), 'file')
    fprintf('unpacking %s.zip\n', name); unzip(fullfile(src, [name '.zip']), src);
end
end
