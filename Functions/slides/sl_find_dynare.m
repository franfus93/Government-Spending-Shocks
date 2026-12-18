function found = sl_find_dynare()
% SL_FIND_DYNARE  Put Dynare on the path if it is not there already.
%   Looks for the "matlab" folder of a Dynare installation in the usual places (C:\dynare on
%   Windows, /Applications/Dynare on a Mac, /usr/lib/dynare and /opt/dynare on Linux) and in
%   the folder given by the environment variable DYNARE_PATH. With several versions installed,
%   the one with the highest name is used. Returns the folder added ('' if Dynare was already
%   on the path); stops with an explanation if Dynare cannot be found.
found = '';
if exist('dynare', 'file') == 2, return; end
cand = {};
e = getenv('DYNARE_PATH');
if ~isempty(e), cand = [cand, {e, fullfile(e, 'matlab')}]; end
roots = {'C:\dynare', 'C:\Program Files\dynare', 'D:\dynare', '/Applications/Dynare', '/opt/dynare'};
for i = 1:numel(roots)
    if ~exist(roots{i}, 'dir'), continue; end
    d = dir(roots{i}); d = d([d.isdir]); names = sort({d.name});
    for j = numel(names):-1:1                       % highest version first
        if names{j}(1) == '.', continue; end
        cand{end+1} = fullfile(roots{i}, names{j}, 'matlab'); %#ok<AGROW>
    end
end
cand = [cand, {'/usr/lib/dynare/matlab', '/usr/share/dynare/matlab', '/usr/local/lib/dynare/matlab'}];
for i = 1:numel(cand)
    if exist(fullfile(cand{i}, 'dynare.m'), 'file')
        addpath(cand{i}); found = cand{i};
        fprintf('Dynare found in %s\n', found);
        return;
    end
end
error('sl_find_dynare:missing', ['Dynare was not found. Install it from www.dynare.org, or tell MATLAB where it is before ' ...
    'running this script, for example:  addpath(''C:\\dynare\\6.2\\matlab'')']);
end
