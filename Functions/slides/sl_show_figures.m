function tf = sl_show_figures()
% SL_SHOW_FIGURES  Whether the scripts show their figures on screen as well as saving them.
%   true (the default): every figure stays open in its own window, named after its file.
%   To save the files without opening windows, set the line below to false, or for one
%   session  >> setenv('SLIDES_SHOW_FIGURES', '0')
tf = true;
e = getenv('SLIDES_SHOW_FIGURES');
if ~isempty(e), tf = ~any(strcmpi(strtrim(e), {'0', 'false', 'off', 'no'})); end
end
