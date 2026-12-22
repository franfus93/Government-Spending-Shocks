%% model_figures.m  -  The figures of the theoretical model
%
%  "Fiscal foresight and the distributional effects of government spending"
%  (Dhamija, Fusari and Tara)
%
%  Solves the two-agent New Keynesian model (Functions/model/tank.mod, a copy of the model file
%  in "TANK Model/") with Dynare, in the monetary-led and in the fiscally-led regime, and draws
%  the responses to a news shock (left column) and to a surprise shock (right column) in the
%  style of the empirical figure of the paper, with the same five variables:
%
%    model_monetary.png   monetary-led regime
%    model_fiscal.png     fiscally-led regime
%    model_realrate.png   news shock: real rate, cumulative expected real rate and inequality in the
%                         two regimes (left: monetary-led, right: fiscally-led)
%    model_monetary_full.png, model_fiscal_full.png
%                         the other variables (appendix): inflation (annualised percentage points),
%                         real wage, hours, taxes, government debt and the consumption of the two
%                         groups of households (% of their steady-state values)
%
%  The news shock is drawn in blue and the surprise shock in red, as in the figures of the data.
%
%  Units. Both shocks raise government spending by 1% of steady-state output when the spending
%  takes place (in quarter 0 for the surprise shock, in quarter 4 for the news shock, which is
%  announced in quarter 0). Government spending is in % of steady-state output; output and
%  consumption in % of their steady-state values; interest rates in percentage points at annual
%  rates; consumption inequality is 100 x the log of the ratio of savers' to hand-to-mouth
%  households' consumption. The interest rate is the nominal policy rate; with RATE = '1year' it
%  is the average of the policy rate expected over the current and the next three quarters, to
%  be compared with the 1-year yield of the VAR. The shaded area marks the quarters between the
%  announcement of the news shock and its implementation.
%
%  Output in Figures/. The main numbers are printed.
%
%  Needs Dynare (written with Dynare 6). The script looks for it in the usual installation
%  folders; if it is somewhere else, add its "matlab" folder to the path first, for example
%    >> addpath('C:\dynare\6.2\matlab')
%  Then run from the repository root:
%    >> model_figures
%  Also runs in GNU Octave.

clear; close all;
MF.root = fileparts(mfilename('fullpath'));
addpath(fullfile(MF.root, 'Functions', 'slides'));
sl_find_dynare();                % puts Dynare on the path, if it is installed in one of the usual places

%% ------------------------------------------------------------------ settings
MF.HORIZON = 16;                % quarters shown (0 to HORIZON); at most 36
MF.HORIZON_RATE = 16;           % quarters shown in the figure of the real rate; at most 36
MF.LAG = 4;                     % quarters between the announcement and the spending (as in tank.mod)
MF.SAME_SCALE = true;           % true: the two panels of a row have the same vertical axis
MF.RATE = 'policy';             % the interest rate shown: 'policy' (the nominal policy rate) or '1year' (the
                                % average of the policy rate expected over four quarters, as the 1-year yield of the VAR)
%% ---------------------------------------------------------------------------

%  Dynare writes the parameters of the model as variables of the workspace: everything this
%  script needs is kept in the structure MF, so that nothing is overwritten.
MF.out = getenv('SLIDES_FIGURE_DIR'); if isempty(MF.out), MF.out = fullfile(MF.root, 'Figures'); end
MF.here = pwd; MF.name = {'monetary', 'fiscal'}; MF.flag = [1 0];
MF.vars = {'G', 'r', 'rr', 'C', 'Cs', 'Cb', 'Y', 'Pai', 'w', 'N', 'tau', 'b'}; MF.shock = {'eg_news', 'eg'};
cd(fullfile(MF.root, 'Functions', 'model'));
for mf_i = 1:2
    dynare('tank.mod', sprintf('-Dmodel_regime=%d', MF.flag(mf_i)), 'noclearall', 'nolog', 'nograph');
    MF.names = cellstr(M_.endo_names);
    for mf_j = 1:numel(MF.vars)
        MF.ss.(MF.vars{mf_j}) = oo_.steady_state(strcmp(MF.names, MF.vars{mf_j}));
        for mf_s = 1:2
            MF.irf{mf_i, mf_s}.(MF.vars{mf_j}) = oo_.irfs.([MF.vars{mf_j} '_' MF.shock{mf_s}])(:)';
        end
    end
end
cd(MF.here);

%% responses in the units of the figures
H = max(MF.HORIZON, MF.HORIZON_RATE) + 1; ss = MF.ss; R = cell(2, 2);
for i = 1:2
    for s = 1:2
        x = MF.irf{i, s};
        if s == 1, t0 = MF.LAG + 1; else, t0 = 1; end
        k = 0.01 * ss.Y / x.G(t0);                         % the shock that raises spending by 1% of output
        f = fieldnames(x); for j = 1:numel(f), x.(f{j}) = k * x.(f{j}); end
        for j = 1:numel(f), x.(f{j})(abs(x.(f{j})) < 1e-10) = 0; end     % numerical noise, e.g. taxes in the fiscally-led regime
        y1 = zeros(1, H); for t = 1:H, y1(t) = 400 * mean(x.r(t:t+3)); end
        cum = cumsum(400 * x.rr) / 4;                      % cumulated real rate, percentage points
        % cumulative expected real rate: the sum of the real rates expected from each quarter onwards,
        % in percentage points. In quarter 0 it is the object of Corollary 1.
        fwd = zeros(1, H); for t = 1:H, fwd(t) = sum(400 * x.rr(t:end)) / 4; end
        R{i, s} = struct('G', 100 * x.G(1:H) / ss.Y, 'Y', 100 * x.Y(1:H) / ss.Y, 'C', 100 * x.C(1:H) / ss.C, ...
            'y1', y1, 'r', 400 * x.r(1:H), 'rr', 400 * x.rr(1:H), 'cum', cum(1:H), 'cumall', cum(end), 'fwd', fwd, ...
            'ineq', 100 * (x.Cs(1:H) / ss.Cs - x.Cb(1:H) / ss.Cb), ...
            'pi', 400 * x.Pai(1:H), 'w', 100 * x.w(1:H) / ss.w, 'N', 100 * x.N(1:H) / ss.N, 'tau', 100 * x.tau(1:H) / ss.tau, ...
            'b', 100 * x.b(1:H) / ss.b, 'Cs', 100 * x.Cs(1:H) / ss.Cs, 'Cb', 100 * x.Cb(1:H) / ss.Cb);
    end
end

%% the main numbers
NAMES = {'Monetary-led regime', 'Fiscally-led regime'}; SH = {'news', 'surprise'};
for i = 1:2
    fprintf('\n%s\n', NAMES{i});
    for s = 1:2
        z = R{i, s};
        fprintf('  %-8s on impact: output %+.2f, consumption %+.2f, 1-year rate %+.2f, inequality %+.2f', SH{s}, z.Y(1), z.C(1), z.y1(1), z.ineq(1));
        fprintf(';  real rate cumulated over all quarters %+.2f', z.cumall);
        if s == 1, fprintf(', which times 2.5 is %+.2f, %.0f%% of the response of inequality', 2.5 * z.cumall, 100 * 2.5 * z.cumall / z.ineq(1)); end
        fprintf('\n');
        fprintf('           quarters 0 to 4: policy rate %s, 1-year rate %s, real rate %s, inflation %s\n', mat2str(round(100 * z.r(1:5)) / 100), ...
            mat2str(round(100 * z.y1(1:5)) / 100), mat2str(round(100 * z.rr(1:5)) / 100), mat2str(round(100 * z.pi(1:5)) / 100));
        fprintf('           consumption %s, inequality %s, cumulative real rate %s\n', mat2str(round(100 * z.C(1:5)) / 100), ...
            mat2str(round(100 * z.ineq(1:5)) / 100), mat2str(round(100 * z.fwd(1:5)) / 100));
    end
end

%% figures: one per regime, the two shocks side by side
LAB = {'Government Spending', 'Nominal Interest Rate', 'Consumption', 'Output', 'Consumption Inequality'};
FLD = {'G', 'r', 'C', 'Y', 'ineq'};
if strcmp(MF.RATE, '1year'), LAB{2} = '1-Year Rate'; FLD{2} = 'y1';
elseif ~strcmp(MF.RATE, 'policy'), error('model_figures:rate', 'RATE must be ''policy'' or ''1year''');
end
for i = 1:2
    A = cell(1, 5); B = A;
    for j = 1:5, A{j} = R{i, 1}.(FLD{j})(1:MF.HORIZON+1); B{j} = R{i, 2}.(FLD{j})(1:MF.HORIZON+1); end
    sl_figure_model(A, B, LAB, {'News shock', 'Surprise shock'}, fullfile(MF.out, ['model_' MF.name{i} '.png']), MF.SAME_SCALE, [MF.LAG NaN]);
end

%% figures for the appendix: the other variables of the model, one figure per regime
LAB = {'Inflation', 'Real Wage', 'Hours', 'Taxes', 'Government Debt', 'Consumption (S)', 'Consumption (H)'};
FLD = {'pi', 'w', 'N', 'tau', 'b', 'Cs', 'Cb'};
for i = 1:2
    A = cell(1, numel(FLD)); B = A;
    for j = 1:numel(FLD), A{j} = R{i, 1}.(FLD{j})(1:MF.HORIZON+1); B{j} = R{i, 2}.(FLD{j})(1:MF.HORIZON+1); end
    sl_figure_model(A, B, LAB, {'News shock', 'Surprise shock'}, fullfile(MF.out, ['model_' MF.name{i} '_full.png']), MF.SAME_SCALE, [MF.LAG NaN]);
end

%% figure: the interest rates after a news shock, in the two regimes
LAB = {'Real Rate', 'Cumulative Real Rate', 'Consumption Inequality'}; FLD = {'rr', 'fwd', 'ineq'};
A = cell(1, 3); B = A;
for j = 1:3, A{j} = R{1, 1}.(FLD{j})(1:MF.HORIZON_RATE+1); B{j} = R{2, 1}.(FLD{j})(1:MF.HORIZON_RATE+1); end
sl_figure_model(A, B, LAB, NAMES, fullfile(MF.out, 'model_realrate.png'), false, [MF.LAG MF.LAG], sl_shock_colours('news'));
