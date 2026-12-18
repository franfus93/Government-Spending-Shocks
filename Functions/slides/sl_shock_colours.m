function c = sl_shock_colours(which)
% SL_SHOCK_COLOURS  The colours of the two shocks, the same in every figure of the paper.
%   c = sl_shock_colours()            2 x 3: news (blue) in the first row, surprise (red) in the second
%   c = sl_shock_colours('news')      2 x 3 with the colour of the news shock in both rows
%   c = sl_shock_colours('surprise')  2 x 3 with the colour of the surprise shock in both rows
NEWS = [0.11 0.31 0.55]; SURPRISE = [0.70 0.17 0.17];
c = [NEWS; SURPRISE];
if nargin > 0
    switch which
        case 'news', c = [NEWS; NEWS];
        case 'surprise', c = [SURPRISE; SURPRISE];
        otherwise, error('sl_shock_colours:option', 'Use ''news'' or ''surprise''');
    end
end
end
