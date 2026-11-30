function varargout = RootSolver(source, second)
%ROOTSOLVER Solve one periodic orbit from a tuned or perturbed seed, in a window of its own.
%   RootSolver(FILE, INDEX) takes column INDEX of the branch file FILE (a
%   .mat file holding RESULTS, 29xN) as the seed and opens the Solve
%   controls of SLIP_Quadruped_GUI:
%       Seed Entries        13 states, 9 timings and 7 parameters, each with
%                           a Tune value (SLIP_SeedEditorPanel_Quad)
%       Numerical Settings  fsolve settings (SLIP_RootSolverPanel_Quad)
%       Noise               Percent / Absolute noise on the states and the
%                           parameters, Apply Noise (SLIP_SeedNoisePanel_Quad)
%       Solve               Solve For Solution: guess (SeedSolveGuess_Quadruped_v2),
%                           solve (SolvePeriodicOrbit_Quadruped_v2), canonical
%                           apex (CanonicalApexSolution_Quadruped_v2)
%   and an orbit preview of the seed, the predicted seed and the solution.
%   RootSolver(RESULTS, INDEX) uses a branch matrix; RootSolver(X, PARA) a
%   single seed (X 22x1, PARA 7x1).
%
%   APP = RootSolver(...) returns a struct with Figure, Editor, Solver,
%   Noise, Preview, Solve() and Result(): [X, INFO] = APP.Solve() solves
%   as the button does; APP.Result() is the last solution (X, Para,
%   residualNorm, gait, sectionText, guessMode, info) or [] .
%
%   Example:
%       app = RootSolver('P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical/BD1_10_20_2_BE.mat', 120);

    if nargin < 2, second = 1; end
    [seed, name] = LoadSeed(source, second);
    candidate = [];
    result = [];

    fig = uifigure('Name', ['Root Solver - ' name], 'Position', [100 80 1080 760]);
    root = uigridlayout(fig, [1, 2]);
    root.ColumnWidth = {'1.1x', '1x'};
    root.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
    root.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XL;

    entriesPanel = uipanel(root, 'Title', 'Seed Entries');
    editor = SLIP_SeedEditorPanel_Quad(entriesPanel, struct('EditedFcn', @() Edited()));

    side = uigridlayout(root, [5, 1]);
    side.RowHeight = {'fit', 'fit', 'fit', 'fit', '1x'};
    side.Padding = SLIP_GUIStyle_Quad.Padding.None;
    side.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
    solverPanel = uipanel(side, 'Title', 'Numerical Settings');
    solver = SLIP_RootSolverPanel_Quad(solverPanel);
    noisePanel = uipanel(side, 'Title', 'Noise');
    noise = SLIP_SeedNoisePanel_Quad(noisePanel, struct('ApplyFcn', @() ApplyNoise()));
    solvePanel = uipanel(side, 'Title', 'Solve');
    g = uigridlayout(solvePanel, [1, 3]);
    g.ColumnWidth = {'1x', '1x', '1x'};
    g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    uibutton(g, 'Text', 'Solve For Solution', 'ButtonPushedFcn', @(~, ~) Solve());
    uibutton(g, 'Text', 'Reset Entries', 'ButtonPushedFcn', @(~, ~) ResetEntries());
    uibutton(g, 'Text', 'Plot Seed', 'ButtonPushedFcn', @(~, ~) ShowSeed(true));
    infoLabel = uilabel(side, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top');
    previewPanel = uipanel(side, 'Title', 'Orbit Preview');
    g = uigridlayout(previewPanel, [1, 1]);
    g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    preview = SLIP_ContinuationPreview_Quad(uiaxes(g));

    editor.show(seed.X, seed.Para);
    SetInfo(sprintf('Seed: %s\nGait: %s', name, SeedGait_Quadruped_v2(seed.X).text));
    ShowSeed(false);

    if nargout > 0
        varargout{1} = struct('Figure', fig, 'Editor', editor, 'Solver', solver, ...
            'Noise', noise, 'Preview', preview, 'Solve', @() Solve(), ...
            'Result', @() CurrentResult());
    end

    function Edited()
        candidate = [];          % noise applies to the entries it was drawn on
        ShowSeed(false);
    end

    function ResetEntries()
        candidate = [];
        editor.show(seed.X, seed.Para);
        ShowSeed(false);
    end

    function ShowSeed(animate)
        tuned = editor.apply(seed);
        preview.showOrbit(tuned.X, tuned.Para, sprintf('Seed: %s', name), GaitColor(tuned.X), animate);
    end

    function ApplyNoise()
        tuned = editor.apply(seed);
        [X, Para] = noise.perturb(tuned.X, tuned.Para);
        candidate = struct('X', X, 'Para', Para);
        s = noise.settings();
        SetInfo(sprintf('Noise applied (%s): state %g, parameter %g\nState distance: %.3e\nParameter distance: %.3e', ...
            s.Mode, s.StateNoise, s.ParameterNoise, norm(X - tuned.X), norm(Para - tuned.Para)));
        preview.showOrbit(X, Para, 'Predicted seed', [0.65 0.65 0.65], false);
    end

    function [X, info] = Solve()
        X = []; info = [];
        base = editor.apply(seed);
        predicted = base;
        if ~isempty(candidate), predicted = candidate; end
        try
            [Xguess, ParaGuess, guessMode] = SeedSolveGuess_Quadruped_v2(base, predicted);
            [X, info] = SolvePeriodicOrbit_Quadruped_v2(Xguess, ParaGuess, solver.options());
            if ~info.accepted
                error('The predicted seed did not converge to a valid periodic solution.');
            end
            [Xc, sectionInfo, sectionText] = CanonicalApexSolution_Quadruped_v2(X, ParaGuess);
            fval = info.fval;
            if isfield(sectionInfo, 'shifted') && sectionInfo.shifted
                X = Xc;
                fval = Quadrupedal_ZeroFun_v2(X, ParaGuess, 'skipSolve');
            end
            gait = SeedGait_Quadruped_v2(X);
            result = struct('X', X, 'Para', ParaGuess, 'residualNorm', ResidualNorm_Quadruped_v2(fval), ...
                'gait', gait.text, 'sectionText', sectionText, 'guessMode', char(string(guessMode)), 'info', info);
            SetInfo(sprintf('Solved Solution Info:\nResidual: %.3e\nGait type: %s\nSection: %s\nGuess: %s', ...
                result.residualNorm, gait.abbr, sectionText, result.guessMode));
            preview.showOrbit(X, ParaGuess, 'Solved seed', [0 0 0], false);
        catch ME
            SetInfo(['Seed solve failed: ' ME.message]);
        end
    end

    function r = CurrentResult()
        r = result;
    end

    function SetInfo(text)
        infoLabel.Text = text;
        drawnow limitrate;
    end
end

function [seed, name] = LoadSeed(source, second)
    if isnumeric(source) && numel(source) == 22 && numel(second) == 7
        seed = struct('X', EventTimingRegulation(source(:)), 'Para', second(:));
        name = 'seed';
        return;
    end
    if isnumeric(source)
        results = source;
        name = 'branch';
    else
        file = char(string(source));
        S = load(file, 'results');
        if ~isfield(S, 'results')
            error('RootSolver:File', '%s holds no variable "results".', file);
        end
        results = S.results;
        [~, stem, extension] = fileparts(file);
        name = [stem extension];
    end
    if size(results, 1) < 29
        error('RootSolver:Branch', 'A seed needs states, timings and parameters (29 rows).');
    end
    index = min(max(round(second), 1), size(results, 2));
    seed = struct('X', results(1:22, index), 'Para', results(23:29, index));
    name = sprintf('%s | %d', name, index);
end

function color = GaitColor(X)
    try
        [~, ~, color] = Gait_Identification(EventTimingRegulation(X(:)));
    catch
        color = [0 0.4470 0.7410];
    end
end
