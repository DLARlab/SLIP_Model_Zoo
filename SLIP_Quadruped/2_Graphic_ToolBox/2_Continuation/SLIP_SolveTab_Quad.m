classdef SLIP_SolveTab_Quad < handle
%SLIP_SOLVETAB_QUAD The Solve tab of SLIP_Quadruped_GUI: one seed, solved to a periodic orbit.
%   TAB = SLIP_SolveTab_Quad(HOST) holds the tab's state (seed source,
%   applied noise, predicted and solved seeds); TAB.build(PARENT, FIG, AX)
%   builds in PARENT (a uitab):
%       Seed Info           selected branch, source (Cursor | Index input), index
%       Seed Entries        state, timing and parameters of the seed with a Tune
%                           column (SLIP_SeedEditorPanel_Quad)
%       Numerical Settings  root solver options (SLIP_RootSolverPanel_Quad)
%       Noise               perturbation of the tuned seed (SLIP_SeedNoisePanel_Quad)
%       Prediction          distance of the predicted seed from the tuned one;
%                           Plot / Remove Predicted
%       Solve               Solve For Solution (SolvePeriodicOrbit_Quadruped_v2,
%                           stored at its canonical apex), Plot / Remove / Save Solved
%   FIG is the window (dialogs); AX the State Plot axes (seed markers).
%   The tab can be created before its parent exists: methods called before
%   build() see no widgets, as the GUI's variables did before.
%
%   HOST fields (function handles into the manager, which read live state):
%       Session                   SLIP_Session_Quad (current solution, data folder)
%       ActiveDataset()           branch the operations act on (or [])
%       ActivateDataset(name)     select a branch for all tabs
%       SelectDataset(name)       mark a branch as selected
%       CursorSelection(name, results, index, position, handle), ParameterAt(results, index)
%       SolutionCoordinates(X)    [x, y, z] of X on the State Plot axes
%       RefreshSelection(), RefreshCursorInfo(), SelectionStatus()
%       SetStatus(message), SetBusy(busy)
%       ShowOrbit(X, Para, title, colour[, animate]), ResetPreview(title)
%       ContinuationSeedChanged(), ParameterLabelsChanged(), SolvedSeedChanged()
%
%   Read by the manager: SourceMode, ManualIndex (also set), NoiseState,
%   Predicted, Solved. Called by the manager: refresh(), refreshSummary(),
%   updateSourceControls(), applyManualIndex(showAlert, updateBranch),
%   reference(showAlert), updateSolverOptions(), refreshSelectionMarker(),
%   refreshMarkers(), updatePredictionDistance(), removePredicted(),
%   clearSolved(), layout(); SLIP_SolveTab_Quad.EmptyNoiseState(),
%   SLIP_SolveTab_Quad.NormalizeIndex(value, fallback).
%   See RootSolver for the same panels in a window of their own.

    properties
        Host
        Session
        Figure = []
        Axes = []
        SourceMode = 'Cursor'           % 'Cursor' | 'Index input'
        ManualIndex = 1                 % seed index of the Index input source
        SolverOptions                   % options of the Numerical Settings
        NoiseState                      % noise applied to the tuned seed
        Predicted                       % predicted seed (marker on the State Plot)
        Solved                          % solved seed
        EditorSignature = ""            % 'branch|index' shown in the Seed Entries
        SeedEditor = []                 % SLIP_SeedEditorPanel_Quad
        RootSolverPanel = []            % SLIP_RootSolverPanel_Quad
        NoisePanel = []                 % SLIP_SeedNoisePanel_Quad
        MinHeight = struct('Numerical', 360, 'Noise', 155, 'Prediction', 150, 'Solve', 205)
        UI = struct()
    end

    methods
        function obj = SLIP_SolveTab_Quad(host, parent, fig, ax)
            obj.Host = host;
            obj.Session = host.Session;
            obj.SolverOptions = RootSolverOptions_Quadruped_v2();   % defaults of the Numerical Settings
            obj.NoiseState = SLIP_SolveTab_Quad.EmptyNoiseState();
            obj.Predicted = SLIP_SolveTab_Quad.EmptyPredicted();
            obj.Solved = SLIP_SolveTab_Quad.EmptySolved();
            none = gobjects(0);
            obj.UI = struct('BranchField', none, 'SourceField', none, 'IndexField', none, ...
                'DistanceLabel', none, 'StateDistanceLabel', none, 'ParameterDistanceLabel', none, ...
                'SolvedInfoLabel', none, 'NoiseModeDropdown', none, 'StateNoiseInput', none, ...
                'ParameterNoiseInput', none, 'NumericalScroll', none, 'NumericalContent', none, ...
                'NoiseScroll', none, 'NoiseContent', none, 'PredictionScroll', none, ...
                'PredictionContent', none, 'SolveScroll', none, 'SolveContent', none);
            if nargin > 1
                obj.build(parent, fig, ax);
            end
        end

        function build(obj, parent, fig, ax)
            % the tab in PARENT; FIG for dialogs, AX (the State Plot) for the seed markers
            obj.Figure = fig;
            obj.Axes = ax;
            seedGrid = uigridlayout(parent, [2, 2]);
            seedGrid.RowHeight = {'fit', '1x'};
            seedGrid.ColumnWidth = {'1.18x', '1.05x'};
            seedGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            seedGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;
            seedGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            seedSummaryPanel = uipanel(seedGrid, 'Title', 'Seed Info');
            seedSummaryPanel.Layout.Row = 1;
            seedSummaryPanel.Layout.Column = [1 2];
            seedSummaryGrid = uigridlayout(seedSummaryPanel, [1, 6]);
            seedSummaryGrid.RowHeight = {'fit'};
            seedSummaryGrid.ColumnWidth = {'fit', '2.2x', 'fit', '0.9x', 'fit', '0.8x'};
            seedSummaryGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            seedSummaryGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            seedSummaryGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            selectedBranchLabel = uilabel(seedSummaryGrid, 'Text', 'Selected Branch');
            selectedBranchLabel.Layout.Row = 1;
            selectedBranchLabel.Layout.Column = 1;

            obj.UI.BranchField = uieditfield(seedSummaryGrid, 'text', ...
                'Value', '<none>', ...
                'Editable', 'off');
            obj.UI.BranchField.Layout.Row = 1;
            obj.UI.BranchField.Layout.Column = 2;

            seedSourceLabel = uilabel(seedSummaryGrid, 'Text', 'Source');
            seedSourceLabel.Layout.Row = 1;
            seedSourceLabel.Layout.Column = 3;

            obj.UI.SourceField = uidropdown(seedSummaryGrid, ...
                'Items', {'Cursor', 'Index input'}, ...
                'Value', obj.SourceMode, ...
                'ValueChangedFcn', @(src, event) obj.modeChanged(src));
            obj.UI.SourceField.Layout.Row = 1;
            obj.UI.SourceField.Layout.Column = 4;

            seedIndexLabel = uilabel(seedSummaryGrid, 'Text', 'Index');
            seedIndexLabel.Layout.Row = 1;
            seedIndexLabel.Layout.Column = 5;

            obj.UI.IndexField = uieditfield(seedSummaryGrid, 'text', ...
                'Value', '<none>', ...
                'Editable', 'off', ...
                'ValueChangedFcn', @(src, event) obj.indexChanged(src));
            obj.UI.IndexField.Layout.Row = 1;
            obj.UI.IndexField.Layout.Column = 6;

            seedEntriesPanel = uipanel(seedGrid, 'Title', 'Seed Entries');
            seedEntriesPanel.Layout.Row = 2;
            seedEntriesPanel.Layout.Column = 1;
            obj.SeedEditor = SLIP_SeedEditorPanel_Quad(seedEntriesPanel, struct( ...
                'EditedFcn', @() obj.editorEdited()));

            seedToolPanel = uipanel(seedGrid, 'BorderType', 'none');
            seedToolPanel.Layout.Row = 2;
            seedToolPanel.Layout.Column = 2;

            seedToolGrid = uigridlayout(seedToolPanel, [4, 1]);
            seedToolGrid.RowHeight = {'1.323x', '0.82x', '0.697x', '0.9x'};
            seedToolGrid.ColumnWidth = {'1x'};
            seedToolGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            seedToolGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;

            obj.UI.NumericalScroll = uipanel(seedToolGrid, ...
                'Title', 'Numerical Settings', ...
                'Scrollable', 'on');
            obj.UI.NumericalScroll.Layout.Row = 1;
            obj.UI.NumericalScroll.Layout.Column = 1;

            obj.UI.NumericalContent = uipanel(obj.UI.NumericalScroll, 'BorderType', 'none');

            obj.RootSolverPanel = SLIP_RootSolverPanel_Quad(obj.UI.NumericalContent, struct( ...
                'ChangedFcn', @() obj.updateSolverOptions()));

            obj.UI.NoiseScroll = uipanel(seedToolGrid, ...
                'Title', 'Noise', ...
                'Scrollable', 'on');
            obj.UI.NoiseScroll.Layout.Row = 2;
            obj.UI.NoiseScroll.Layout.Column = 1;

            obj.UI.NoiseContent = uipanel(obj.UI.NoiseScroll, 'BorderType', 'none');

            obj.NoisePanel = SLIP_SeedNoisePanel_Quad(obj.UI.NoiseContent, struct( ...
                'ChangedFcn', @() obj.noiseChanged(), ...
                'ApplyFcn', @() obj.applyNoise()));
            obj.UI.NoiseModeDropdown = obj.NoisePanel.ModeDropdown;
            obj.UI.StateNoiseInput = obj.NoisePanel.StateNoiseInput;
            obj.UI.ParameterNoiseInput = obj.NoisePanel.ParameterNoiseInput;

            obj.UI.PredictionScroll = uipanel(seedToolGrid, ...
                'Title', 'Prediction', ...
                'Scrollable', 'on');
            obj.UI.PredictionScroll.Layout.Row = 3;
            obj.UI.PredictionScroll.Layout.Column = 1;

            obj.UI.PredictionContent = uipanel(obj.UI.PredictionScroll, 'BorderType', 'none');

            seedPredictionGrid = uigridlayout(obj.UI.PredictionContent, [4, 2]);
            seedPredictionGrid.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            seedPredictionGrid.ColumnWidth = {'1x', '1x'};
            seedPredictionGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tool;
            seedPredictionGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            seedPredictionGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.DistanceLabel = uilabel(seedPredictionGrid, ...
                'Text', 'Prediction distance:', ...
                'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            obj.UI.DistanceLabel.Layout.Row = 1;
            obj.UI.DistanceLabel.Layout.Column = [1 2];

            obj.UI.StateDistanceLabel = uilabel(seedPredictionGrid, ...
                'Text', 'State: n/a', ...
                'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            obj.UI.StateDistanceLabel.Layout.Row = 2;
            obj.UI.StateDistanceLabel.Layout.Column = [1 2];

            obj.UI.ParameterDistanceLabel = uilabel(seedPredictionGrid, ...
                'Text', 'Para: n/a', ...
                'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            obj.UI.ParameterDistanceLabel.Layout.Row = 3;
            obj.UI.ParameterDistanceLabel.Layout.Column = [1 2];

            plotPredictedButton = uibutton(seedPredictionGrid, 'Text', 'Plot Predicted', ...
                'ButtonPushedFcn', @(src, event) obj.plotPredicted());
            plotPredictedButton.Layout.Row = 4;
            plotPredictedButton.Layout.Column = 1;

            removePredictedButton = uibutton(seedPredictionGrid, 'Text', 'Remove Predicted', ...
                'ButtonPushedFcn', @(src, event) obj.removePredicted());
            removePredictedButton.Layout.Row = 4;
            removePredictedButton.Layout.Column = 2;

            obj.UI.SolveScroll = uipanel(seedToolGrid, ...
                'Title', 'Solve', ...
                'Scrollable', 'on');
            obj.UI.SolveScroll.Layout.Row = 4;
            obj.UI.SolveScroll.Layout.Column = 1;

            obj.UI.SolveContent = uipanel(obj.UI.SolveScroll, 'BorderType', 'none');

            seedSolveGrid = uigridlayout(obj.UI.SolveContent, [4, 1]);
            seedSolveGrid.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            seedSolveGrid.ColumnWidth = {'1x'};
            seedSolveGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tool;
            seedSolveGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XS;
            seedSolveGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            solvePredictedButton = uibutton(seedSolveGrid, 'Text', 'Solve For Solution', ...
                'ButtonPushedFcn', @(src, event) obj.solve());
            solvePredictedButton.Layout.Row = 1;
            solvePredictedButton.Layout.Column = 1;

            obj.UI.SolvedInfoLabel = uilabel(seedSolveGrid, ...
                'Text', sprintf('Solved Solution Info:\nResidual: n/a\nGait type: n/a'), ...
                'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            obj.UI.SolvedInfoLabel.Layout.Row = 2;
            obj.UI.SolvedInfoLabel.Layout.Column = 1;

            solveButtonGrid = uigridlayout(seedSolveGrid, [1, 2]);
            solveButtonGrid.RowHeight = {'fit'};
            solveButtonGrid.ColumnWidth = {'1x', '1x'};
            solveButtonGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            solveButtonGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            solveButtonGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;
            solveButtonGrid.Layout.Row = 3;
            solveButtonGrid.Layout.Column = 1;

            plotSolvedButton = uibutton(solveButtonGrid, 'Text', 'Plot Solved', ...
                'ButtonPushedFcn', @(src, event) obj.plotSolved());
            plotSolvedButton.Layout.Row = 1;
            plotSolvedButton.Layout.Column = 1;

            removeSolvedButton = uibutton(solveButtonGrid, 'Text', 'Remove Solved', ...
                'ButtonPushedFcn', @(src, event) obj.removeSolved());
            removeSolvedButton.Layout.Row = 1;
            removeSolvedButton.Layout.Column = 2;

            saveSolvedButton = uibutton(seedSolveGrid, 'Text', 'Save Solved Solution', ...
                'ButtonPushedFcn', @(src, event) obj.saveSolved());
            saveSolvedButton.Layout.Row = 4;
            saveSolvedButton.Layout.Column = 1;
        end

        function refresh(obj)
            % the Index input source keeps its index inside the branch
            if ~strcmp(obj.SourceMode, 'Cursor')
                dataset = obj.Host.ActiveDataset();
                if ~isempty(dataset)
                    pointCount = size(dataset.results, 2);
                    idx = max(1, min(pointCount, round(obj.ManualIndex)));
                    if obj.ManualIndex ~= idx
                        obj.ManualIndex = idx;
                    end
                end
            end

            obj.refreshSummary();
            obj.refreshSelectionMarker();
            obj.noiseChanged();
            obj.populateEditor();
        end

        function refreshSummary(obj)
            seedSummary = obj.reference(false);
            sourceText = obj.SourceMode;

            if isempty(seedSummary)
                branchText = '<none>';
                if strcmp(obj.SourceMode, 'Cursor')
                    indexText = '<none>';
                else
                    indexText = sprintf('%d', obj.ManualIndex);
                end
            else
                branchText = seedSummary.datasetName;
                indexText = sprintf('%d', seedSummary.index);
            end

            SLIP_GUIStyle_Quad.SetText(obj.UI.BranchField, branchText);
            SLIP_GUIStyle_Quad.SetText(obj.UI.SourceField, sourceText);
            SLIP_GUIStyle_Quad.SetText(obj.UI.IndexField, indexText);
        end

        function updateSourceControls(obj)
            isManual = strcmp(obj.SourceMode, 'Index input');

            if isgraphics(obj.UI.SourceField) && isprop(obj.UI.SourceField, 'Value') && ...
                    ~strcmp(obj.UI.SourceField.Value, obj.SourceMode)
                obj.UI.SourceField.Value = obj.SourceMode;
            end

            if isgraphics(obj.UI.IndexField)
                if isManual
                    obj.UI.IndexField.Editable = 'on';
                    obj.UI.IndexField.Enable = 'on';
                    obj.UI.IndexField.Value = sprintf('%d', obj.ManualIndex);
                else
                    obj.UI.IndexField.Editable = 'off';
                    obj.UI.IndexField.Enable = 'on';
                end
            end

            obj.refresh();
            obj.Host.ContinuationSeedChanged();
            obj.refreshSummary();
            obj.refreshSelectionMarker();
            obj.Host.ParameterLabelsChanged();
            obj.updatePredictionDistance();
        end

        function applied = applyManualIndex(obj, showAlert, updateBranchSelection)
            if nargin < 2
                showAlert = true;
            end
            if nargin < 3
                updateBranchSelection = true;
            end

            applied = false;
            dataset = obj.Host.ActiveDataset();
            if isempty(dataset)
                if showAlert
                    uialert(obj.Figure, 'Select a plotted dataset before using manual index input.', 'Seed Info');
                end
                return;
            end

            nPts = size(dataset.results, 2);
            if nPts < 1
                return;
            end

            idx = max(1, min(nPts, round(obj.ManualIndex)));
            obj.ManualIndex = idx;
            [xCoord, yCoord, zCoord] = obj.Host.SolutionCoordinates(dataset.results(1:22, idx));
            obj.Session.CurrentSolution = obj.Host.CursorSelection(dataset.filename, dataset.results, idx, ...
                [xCoord, yCoord, zCoord], dataset.handle);
            if updateBranchSelection
                obj.Host.SelectDataset(dataset.filename);
            end
            obj.Host.RefreshSelection();
            obj.Host.RefreshCursorInfo();
            obj.Host.SelectionStatus();
            applied = true;
        end

        function seed = reference(obj, showAlert)
            if nargin < 2
                showAlert = true;
            end

            seed = [];
            if strcmp(obj.SourceMode, 'Cursor')
                if isempty(obj.Session.CurrentSolution.results)
                    if showAlert
                        uialert(obj.Figure, 'Click a point on a plotted branch to use cursor-based seeding.', 'Seed Info');
                    end
                    return;
                end

                seed = struct('datasetName', obj.Session.CurrentSolution.datasetName, ...
                    'index', obj.Session.CurrentSolution.index, ...
                    'X', obj.Session.CurrentSolution.X(:), ...
                    'Para', obj.Session.CurrentSolution.Para(:), ...
                    'results', obj.Session.CurrentSolution.results);
                return;
            end

            dataset = obj.Host.ActiveDataset();
            if isempty(dataset)
                if showAlert
                    uialert(obj.Figure, 'Select a plotted dataset before using manual index input.', 'Seed Info');
                end
                return;
            end

            nPts = size(dataset.results, 2);
            idx = max(1, min(nPts, round(obj.ManualIndex)));
            if obj.ManualIndex ~= idx
                obj.ManualIndex = idx;
            end

            seed = struct('datasetName', dataset.filename, ...
                'index', idx, ...
                'X', dataset.results(1:22, idx), ...
                'Para', obj.Host.ParameterAt(dataset.results, idx), ...
                'results', dataset.results);
        end

        function updateSolverOptions(obj)
            obj.SolverOptions = obj.RootSolverPanel.options();
        end

        function refreshSelectionMarker(obj)
            if strcmp(obj.SourceMode, 'Index input')
                obj.Host.RefreshSelection();
            end
        end

        function refreshMarkers(obj)
            obj.refreshMarker('predicted');
            obj.refreshMarker('solved');
        end

        function updatePredictionDistance(obj)
            stateText = 'State: n/a';
            paraText = 'Para: n/a';
            seed = obj.tunedSeed(false);
            candidate = obj.predictedCandidate(false);

            if ~isempty(seed) && ~isempty(candidate.X)
                deltaX = candidate.X(:) - seed.X(:);
                deltaPara = candidate.Para(:) - seed.Para(:);
                stateText = sprintf('State: %.3e', norm(deltaX));
                paraText = sprintf('Para: %.3e', norm(deltaPara));
            end

            if isgraphics(obj.UI.DistanceLabel)
                obj.UI.DistanceLabel.Text = 'Prediction distance:';
            end
            if isgraphics(obj.UI.StateDistanceLabel)
                obj.UI.StateDistanceLabel.Text = stateText;
            end
            if isgraphics(obj.UI.ParameterDistanceLabel)
                obj.UI.ParameterDistanceLabel.Text = paraText;
            end
        end

        function removePredicted(obj)
            hadPredictedMarker = SLIP_GUIStyle_Quad.HasGraphics(obj.Predicted.handle) || ...
                ~isempty(findobj(obj.Axes, 'Type', 'line', 'Tag', 'PredictedSeedCandidateMarker')) || ...
                ~isempty(findobj(obj.Axes, 'Type', 'text', 'Tag', 'PredictedSeedCandidateText')) || ...
                ~isempty(obj.Predicted.X);
            obj.clearPredicted();
            drawnow limitrate;
            if ~isempty(obj.Solved.X)
                obj.Host.ShowOrbit(obj.Solved.X, obj.Solved.Para, ...
                    sprintf('Solved seed: %s | %d', obj.Solved.datasetName, obj.Solved.index), SLIP_GUIStyle_Quad.Color.Solved, false);
            else
                obj.previewSeed(false);
            end
            if hadPredictedMarker
                obj.Host.SetStatus('Removed the predicted seed marker.');
            else
                obj.Host.SetStatus('No predicted seed marker to remove.');
            end
        end

        function clearSolved(obj)
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.handle)
                delete(obj.Solved.handle);
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.textHandle)
                delete(obj.Solved.textHandle);
            end
            obj.deleteMarkers('SolvedSeedCandidateMarker');
            obj.deleteTexts('SolvedSeedCandidateText');
            obj.Solved = SLIP_SolveTab_Quad.EmptySolved();
            obj.Host.SolvedSeedChanged();
            obj.updateSolvedDisplay();
        end

        function layout(obj)
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.NumericalScroll, obj.UI.NumericalContent, obj.MinHeight.Numerical);
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.NoiseScroll, obj.UI.NoiseContent, obj.MinHeight.Noise);
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.PredictionScroll, obj.UI.PredictionContent, obj.MinHeight.Prediction);
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.SolveScroll, obj.UI.SolveContent, obj.MinHeight.Solve);
        end
    end

    methods (Access = private)
        function modeChanged(obj, src)
            previousMode = obj.SourceMode;
            nextMode = char(src.Value);
            if strcmp(nextMode, 'Index input')
                if ~isempty(obj.Session.CurrentSolution.results) && ~isempty(obj.Session.CurrentSolution.index)
                    obj.ManualIndex = obj.Session.CurrentSolution.index;
                    obj.Host.ActivateDataset(obj.Session.CurrentSolution.datasetName);
                end
                obj.SourceMode = nextMode;
                obj.applyManualIndex(false);
            elseif strcmp(previousMode, 'Index input') && strcmp(nextMode, 'Cursor')
                obj.applyManualIndex(false);
                obj.SourceMode = nextMode;
            else
                obj.SourceMode = nextMode;
            end
            obj.updateSourceControls();
        end

        function indexChanged(obj, src)
            obj.ManualIndex = SLIP_SolveTab_Quad.NormalizeIndex(src.Value, obj.ManualIndex);
            if strcmp(obj.SourceMode, 'Index input')
                obj.applyManualIndex(false);
            end
            obj.updateSourceControls();
        end

        function editorEdited(obj)
            % a valid Tune entry (SLIP_SeedEditorPanel_Quad puts invalid ones back)
            obj.Host.ParameterLabelsChanged();
            obj.previewSeed();
            obj.noiseChanged();
        end

        function seedOut = editorValues(obj, seedIn)
            seedOut = seedIn;
            if isempty(seedIn) || strlength(obj.EditorSignature) == 0 || ...
                    obj.EditorSignature ~= SLIP_SolveTab_Quad.ReferenceSignature(seedIn)
                return;
            end

            seedOut = obj.SeedEditor.apply(seedIn);
        end

        function populateEditor(obj, forceReset)
            if nargin < 2
                forceReset = false;
            end

            seedBase = obj.reference(false);
            nextSignature = SLIP_SolveTab_Quad.ReferenceSignature(seedBase);

            if isempty(seedBase)
                if forceReset || strlength(obj.EditorSignature) > 0
                    obj.SeedEditor.clear();
                end
                obj.EditorSignature = "";
                obj.Host.ResetPreview('Orbit Preview');
                return;
            end

            if forceReset || obj.EditorSignature ~= nextSignature
                obj.SeedEditor.show(seedBase.X, seedBase.Para);
                obj.EditorSignature = nextSignature;
            end

            obj.previewSeed();
        end

        function previewSeed(obj, animatePreview)
            if nargin < 2
                animatePreview = true;
            end

            seedBase = obj.reference(false);
            if isempty(seedBase)
                obj.Host.ResetPreview('Orbit Preview');
                return;
            end

            seedEdited = obj.editorValues(seedBase);
            try
                [~, ~, gaitColor, ~] = Gait_Identification(seedEdited.X);
            catch
                gaitColor = SLIP_GUIStyle_Quad.Color.DefaultOrbit;
            end
            obj.Host.ShowOrbit(seedEdited.X, seedEdited.Para, ...
                sprintf('Seed preview: %s | %d', seedBase.datasetName, seedBase.index), gaitColor, animatePreview);
        end

        function seed = tunedSeed(obj, showAlert)
            if nargin < 2
                showAlert = true;
            end

            seed = obj.reference(showAlert);
            if isempty(seed)
                return;
            end
            seed = obj.editorValues(seed);
        end

        function solverSettings = solverSnapshot(obj)
            solverSettings = obj.RootSolverPanel.snapshot(obj.SolverOptions);
        end

        function tf = noiseMatchesSeed(obj, seed)
            tf = false;
            if isempty(seed) || isempty(obj.NoiseState.X)
                return;
            end

            if ~strcmp(obj.NoiseState.datasetName, seed.datasetName) || isempty(obj.NoiseState.index) || ...
                    obj.NoiseState.index ~= seed.index
                return;
            end

            if ~strcmp(obj.NoiseState.noiseMode, char(obj.UI.NoiseModeDropdown.Value))
                return;
            end

            if ~SLIP_SolveTab_Quad.NoiseSettingMatches(obj.NoiseState.stateNoise, obj.UI.StateNoiseInput.Value) || ...
                    ~SLIP_SolveTab_Quad.NoiseSettingMatches(obj.NoiseState.parameterNoise, obj.UI.ParameterNoiseInput.Value)
                return;
            end

            if numel(obj.NoiseState.seedX) ~= numel(seed.X) || numel(obj.NoiseState.seedPara) ~= numel(seed.Para)
                return;
            end

            tf = norm(obj.NoiseState.seedX(:) - seed.X(:)) <= 1e-10 && ...
                norm(obj.NoiseState.seedPara(:) - seed.Para(:)) <= 1e-10;
        end

        function noiseChanged(obj)
            obj.updatePredictionDistance();
        end

        function statusText = noiseStatus(obj, seed)
            stateDistanceText = 'n/a';
            paraDistanceText = 'n/a';
            candidate = obj.predictedCandidate(false);
            if ~isempty(seed) && ~isempty(candidate.X)
                stateDistanceText = sprintf('%.3e', norm(candidate.X(:) - seed.X(:)));
                paraDistanceText = sprintf('%.3e', norm(candidate.Para(:) - seed.Para(:)));
            end

            statusText = sprintf(['Noise added to: %s index %d\n' ...
                'Noise type: %s\n' ...
                'Noise value: state %.4g, para %.4g\n' ...
                'Prediction distance: state %s, para %s'], ...
                seed.datasetName, seed.index, char(string(obj.UI.NoiseModeDropdown.Value)), ...
                obj.UI.StateNoiseInput.Value, obj.UI.ParameterNoiseInput.Value, stateDistanceText, paraDistanceText);
        end

        function applyNoise(obj)
            seed = obj.tunedSeed(true);
            if isempty(seed)
                return;
            end

            stateNoiseValue = obj.UI.StateNoiseInput.Value;
            parameterNoiseValue = obj.UI.ParameterNoiseInput.Value;
            if abs(stateNoiseValue) <= eps && abs(parameterNoiseValue) <= eps
                obj.NoiseState = SLIP_SolveTab_Quad.EmptyNoiseState();
            else
                [noisyX, noisyPara] = obj.NoisePanel.perturb(seed.X, seed.Para);
                obj.NoiseState = struct('datasetName', seed.datasetName, ...
                    'index', seed.index, ...
                    'seedX', seed.X(:), ...
                    'seedPara', seed.Para(:), ...
                    'noiseMode', char(obj.UI.NoiseModeDropdown.Value), ...
                    'stateNoise', stateNoiseValue, ...
                    'parameterNoise', parameterNoiseValue, ...
                    'X', noisyX(:), ...
                    'Para', noisyPara(:));
            end

            obj.clearPredicted();
            obj.noiseChanged();
            obj.Host.SetStatus(obj.noiseStatus(seed));
        end

        function candidate = predictedCandidate(obj, showAlert)
            if nargin < 2
                showAlert = true;
            end

            candidate = SLIP_SolveTab_Quad.EmptyPredicted();
            seed = obj.tunedSeed(showAlert);
            if isempty(seed)
                return;
            end

            candidate.datasetName = seed.datasetName;
            candidate.index = seed.index;
            if obj.noiseMatchesSeed(seed)
                candidate.X = obj.NoiseState.X(:);
                candidate.Para = obj.NoiseState.Para(:);
            else
                candidate.X = seed.X(:);
                candidate.Para = seed.Para(:);
            end
        end

        function clearPredicted(obj)
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Predicted.handle)
                delete(obj.Predicted.handle);
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Predicted.textHandle)
                delete(obj.Predicted.textHandle);
            end
            obj.deleteMarkers('PredictedSeedCandidateMarker');
            obj.deleteTexts('PredictedSeedCandidateText');
            obj.Predicted = SLIP_SolveTab_Quad.EmptyPredicted();
        end

        function plotPredicted(obj)
            candidate = obj.predictedCandidate();
            if isempty(candidate.X)
                return;
            end

            obj.removePredicted();
            obj.Predicted = candidate;
            obj.refreshMarker('predicted');
            obj.Host.ShowOrbit(candidate.X, candidate.Para, ...
                sprintf('Predicted seed: %s | %d', candidate.datasetName, candidate.index), SLIP_GUIStyle_Quad.Color.Predicted);
            obj.Host.SetStatus(sprintf('Plotted predicted seed guess from %s index %d.', candidate.datasetName, candidate.index));
        end

        function solve(obj)
            obj.updateSolverOptions();
            candidate = obj.predictedCandidate();
            if isempty(candidate.X)
                return;
            end
            obj.Predicted = candidate;
            obj.refreshMarker('predicted');

            obj.Host.SetBusy(true);
            try
                baseSeed = obj.reference(true);
                if isempty(baseSeed)
                    obj.Host.SetBusy(false);
                    return;
                end
                baseSeed = obj.editorValues(baseSeed);
                solverSettings = obj.solverSnapshot();
                [Xguess, ParaGuess, guessMode] = SeedSolveGuess_Quadruped_v2(baseSeed, candidate);
                [xSolved, seedSolveInfo] = SolvePeriodicOrbit_Quadruped_v2(Xguess, ParaGuess, obj.SolverOptions);
                fSolved = seedSolveInfo.fval;
                exitflag = seedSolveInfo.exitflag;
                output = seedSolveInfo.output;
                if ~seedSolveInfo.accepted
                    error('The predicted seed did not converge to a valid periodic solution.');
                end
                % One representative per orbit: store the solution at its canonical apex.
                [xCanonical, sectionInfo, sectionText] = CanonicalApexSolution_Quadruped_v2(xSolved, ParaGuess);
                if isfield(sectionInfo, 'shifted') && sectionInfo.shifted
                    xSolved = xCanonical;
                    fSolved = Quadrupedal_ZeroFun_v2(xSolved, ParaGuess, 'skipSolve');
                end

                try
                    [gaitType, gaitAbbr, ~, ~] = Gait_Identification([xSolved(:); ParaGuess(:)]);
                catch
                    gaitType = "Unknown";
                    gaitAbbr = "n/a";
                end
                contactText = SLIP_SolveTab_Quad.ContactText(xSolved, ParaGuess);

                seedInfo = struct('sourceMode', obj.SourceMode, ...
                    'datasetName', baseSeed.datasetName, ...
                    'index', baseSeed.index, ...
                    'X', baseSeed.X(:), ...
                    'Para', baseSeed.Para(:));
                predictedInfo = struct('datasetName', candidate.datasetName, ...
                    'index', candidate.index, ...
                    'X', candidate.X(:), ...
                    'Para', candidate.Para(:), ...
                    'noiseApplied', norm(candidate.X(:) - baseSeed.X(:)) > 1e-10 || ...
                        norm(candidate.Para(:) - baseSeed.Para(:)) > 1e-10);

                if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.handle)
                    delete(obj.Solved.handle);
                end
                if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.textHandle)
                    delete(obj.Solved.textHandle);
                end
                obj.Solved = struct('datasetName', candidate.datasetName, ...
                    'index', candidate.index, ...
                    'X', xSolved(:), ...
                    'Para', ParaGuess(:), ...
                    'residualNorm', ResidualNorm_Quadruped_v2(fSolved), ...
                    'residualVector', fSolved(:), ...
                    'gaitType', char(string(gaitType)), ...
                    'gaitAbbr', char(string(gaitAbbr)), ...
                    'seedInfo', seedInfo, ...
                    'predictedInfo', predictedInfo, ...
                    'solverSettings', solverSettings, ...
                    'solverOutput', output, ...
                    'exitflag', exitflag, ...
                    'guessMode', char(string(guessMode)), ...
                    'sectionInfo', sectionInfo, ...
                    'sectionText', sectionText, ...
                    'contactText', contactText, ...
                    'handle', gobjects(0), 'textHandle', gobjects(0));
                obj.Host.SolvedSeedChanged();
                solvedText = obj.updateSolvedDisplay();
                obj.Host.ShowOrbit(xSolved, ParaGuess, ...
                    sprintf('Solved seed: %s | %d', candidate.datasetName, candidate.index), SLIP_GUIStyle_Quad.Color.Solved);
                obj.Host.SetStatus(solvedText);
            catch ME
                uialert(obj.Figure, ME.message, 'Seed Solve Error');
                obj.Host.SetStatus(['Seed solve failed: ' ME.message]);
            end
            obj.Host.SetBusy(false);
        end

        function solvedText = updateSolvedDisplay(obj)
            solvedText = sprintf('Solved Solution Info:\nResidual: n/a\nGait type: n/a');
            if ~isempty(obj.Solved.X)
                residualText = 'n/a';
                gaitText = 'n/a';
                if isfield(obj.Solved, 'residualNorm') && ~isempty(obj.Solved.residualNorm) ...
                        && isfinite(obj.Solved.residualNorm)
                    residualText = sprintf('%.3e', obj.Solved.residualNorm);
                end
                if isfield(obj.Solved, 'gaitAbbr') && ~isempty(obj.Solved.gaitAbbr)
                    gaitText = char(string(obj.Solved.gaitAbbr));
                else
                    try
                        [~, gaitAbbr, ~, ~] = Gait_Identification(obj.Solved.X);
                        gaitText = char(string(gaitAbbr));
                    catch
                        gaitText = 'n/a';
                    end
                end
                solvedText = sprintf('Solved Solution Info:\nResidual: %s\nGait type: %s', residualText, gaitText);
                if isfield(obj.Solved, 'sectionText') && ~isempty(obj.Solved.sectionText)
                    solvedText = sprintf('%s\nSection: %s', solvedText, obj.Solved.sectionText);
                end
                if isfield(obj.Solved, 'contactText') && ~isempty(obj.Solved.contactText)
                    solvedText = sprintf('%s\nContact: %s', solvedText, obj.Solved.contactText);
                end
            end
            SLIP_GUIStyle_Quad.SetText(obj.UI.SolvedInfoLabel, solvedText);
        end

        function plotSolved(obj)
            if isempty(obj.Solved.X)
                uialert(obj.Figure, 'Solve for a solution first before plotting the solved result.', 'Solved Seed');
                return;
            end

            obj.refreshMarker('solved');
            obj.Host.ShowOrbit(obj.Solved.X, obj.Solved.Para, ...
                sprintf('Solved seed: %s | %d', obj.Solved.datasetName, obj.Solved.index), SLIP_GUIStyle_Quad.Color.Solved);
            obj.Host.SetStatus(sprintf('Plotted solved solution from %s index %d.', obj.Solved.datasetName, obj.Solved.index));
        end

        function removeSolved(obj)
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.handle)
                delete(obj.Solved.handle);
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.Solved.textHandle)
                delete(obj.Solved.textHandle);
            end
            obj.deleteMarkers('SolvedSeedCandidateMarker');
            obj.deleteTexts('SolvedSeedCandidateText');
            obj.Solved.handle = gobjects(0);
            obj.Solved.textHandle = gobjects(0);
            obj.Host.SolvedSeedChanged();
            if ~isempty(obj.Predicted.X)
                obj.Host.ShowOrbit(obj.Predicted.X, obj.Predicted.Para, ...
                    sprintf('Predicted seed: %s | %d', obj.Predicted.datasetName, obj.Predicted.index), SLIP_GUIStyle_Quad.Color.Predicted, false);
            else
                obj.previewSeed(false);
            end
            obj.Host.SetStatus('Removed the solved solution marker.');
        end

        function saveSolved(obj)
            if isempty(obj.Solved.X)
                uialert(obj.Figure, 'Solve for a solution first before saving the solved result.', 'Save Solved Solution');
                return;
            end

            datasetText = SLIP_GUIStyle_Quad.SafeFilename(regexprep(char(string(obj.Solved.datasetName)), ...
                '\.mat$', '', 'ignorecase'), 'seed');
            gaitText = SLIP_GUIStyle_Quad.SafeFilename(obj.Solved.gaitAbbr, 'NA');
            defaultFileName = sprintf('Solved_%s_%d_%s.mat', datasetText, obj.Solved.index, gaitText);
            [fileName, filePath] = uiputfile({'*.mat', 'MAT-files (*.mat)'}, ...
                'Save Solved Solution', fullfile(ResultFolder(obj.Session.DataFolder, 'Solved'), defaultFileName));
            if isequal(fileName, 0) || isequal(filePath, 0)
                obj.Host.SetStatus('Save solved solution cancelled.');
                return;
            end

            fullPath = fullfile(filePath, fileName);
            if isempty(regexpi(fullPath, '\.mat$'))
                fullPath = [fullPath, '.mat'];
            end

            results = [obj.Solved.X(:); obj.Solved.Para(:)];
            solvedSolutionInfo = struct( ...
                'datasetName', obj.Solved.datasetName, ...
                'index', obj.Solved.index, ...
                'gaitType', obj.Solved.gaitType, ...
                'gaitAbbr', obj.Solved.gaitAbbr, ...
                'residualNorm', obj.Solved.residualNorm, ...
                'residualVector', obj.Solved.residualVector, ...
                'seedInfo', obj.Solved.seedInfo, ...
                'predictedInfo', obj.Solved.predictedInfo, ...
                'solverSettings', obj.Solved.solverSettings, ...
                'solverOutput', obj.Solved.solverOutput, ...
                'exitflag', obj.Solved.exitflag, ...
                'guessMode', obj.Solved.guessMode, ...
                'savedAt', datestr(now, 31));
            section_info = obj.Solved.sectionInfo;
            save(fullPath, 'results', 'solvedSolutionInfo', 'section_info');
            obj.Host.SetStatus(['Saved solved solution to ' fullPath]);
        end

        function refreshMarker(obj, candidateName)
            markerGray = SLIP_GUIStyle_Quad.Color.Candidate;
            switch candidateName
                case 'predicted'
                    candidate = obj.Predicted;
                    markerColor = 'none';
                    edgeColor = markerGray;
                    markerTag = 'PredictedSeedCandidateMarker';
                    textTag = 'PredictedSeedCandidateText';
                    labelText = ' Predicted Solution';
                otherwise
                    candidate = obj.Solved;
                    markerColor = markerGray;
                    edgeColor = markerGray;
                    markerTag = 'SolvedSeedCandidateMarker';
                    textTag = 'SolvedSeedCandidateText';
                    labelText = ' Solved Solution';
            end

            if isempty(candidate.X)
                return;
            end

            [xCoord, yCoord, zCoord] = obj.Host.SolutionCoordinates(candidate.X);
            xOffset = 0.02 * max(diff(obj.Axes.XLim), eps);
            yOffset = 0.02 * max(diff(obj.Axes.YLim), eps);
            zOffset = 0.02 * max(diff(obj.Axes.ZLim), eps);
            if SLIP_GUIStyle_Quad.HasGraphics(candidate.handle)
                candidate.handle.XData = xCoord;
                candidate.handle.YData = yCoord;
                candidate.handle.ZData = zCoord;
                candidate.handle.MarkerFaceColor = markerColor;
                candidate.handle.MarkerEdgeColor = edgeColor;
                candidate.handle.Tag = markerTag;
            else
                candidate.handle = obj.plotMarker(candidate.X, markerColor, edgeColor, markerTag);
            end

            if SLIP_GUIStyle_Quad.HasGraphics(candidate.textHandle)
                candidate.textHandle.Position = [xCoord + xOffset, yCoord + yOffset, zCoord + zOffset];
                candidate.textHandle.String = labelText;
                candidate.textHandle.Color = markerGray;
                candidate.textHandle.Tag = textTag;
            else
                obj.deleteTexts(textTag);
                candidate.textHandle = text(obj.Axes, xCoord + xOffset, yCoord + yOffset, zCoord + zOffset, labelText, ...
                    'Interpreter', 'none', 'Color', markerGray, ...
                    'BackgroundColor', SLIP_GUIStyle_Quad.Color.LabelBackground, 'Margin', 1, ...
                    'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
                    'HitTest', 'off', 'Tag', textTag);
            end

            switch candidateName
                case 'predicted'
                    obj.Predicted = candidate;
                otherwise
                    obj.Solved = candidate;
            end
        end

        function markerHandle = plotMarker(obj, solutionVector, markerColor, edgeColor, markerTag)
            if nargin >= 5 && ~isempty(markerTag)
                obj.deleteMarkers(markerTag);
            end
            [xCoord, yCoord, zCoord] = obj.Host.SolutionCoordinates(solutionVector);
            markerHandle = plot3(obj.Axes, xCoord, yCoord, zCoord, 'o', ...
                'LineStyle', 'none', 'MarkerSize', 9, ...
                'MarkerFaceColor', markerColor, 'MarkerEdgeColor', edgeColor, ...
                'LineWidth', 1.2);
            if nargin >= 5 && ~isempty(markerTag)
                markerHandle.Tag = markerTag;
            end
        end

        function deleteMarkers(obj, markerTag)
            markerHandles = findobj(obj.Axes, 'Type', 'line', 'Tag', markerTag);
            if ~isempty(markerHandles)
                delete(markerHandles);
            end
        end

        function deleteTexts(obj, textTag)
            textHandles = findobj(obj.Axes, 'Type', 'text', 'Tag', textTag);
            if ~isempty(textHandles)
                delete(textHandles);
            end
        end
    end

    methods (Static)
        function noiseState = EmptyNoiseState()
            noiseState = struct('datasetName', '', 'index', [], 'seedX', [], 'seedPara', [], ...
                'noiseMode', '', 'stateNoise', [], 'parameterNoise', [], 'X', [], 'Para', []);
        end

        function indexValue = NormalizeIndex(rawValue, fallbackValue)
            if nargin < 2 || isempty(fallbackValue)
                fallbackValue = 1;
            end

            if isnumeric(rawValue)
                parsedValue = rawValue;
            else
                parsedValue = str2double(string(rawValue));
            end

            if ~(isscalar(parsedValue) && isfinite(parsedValue))
                parsedValue = fallbackValue;
            end
            indexValue = max(1, round(parsedValue));
        end

        function signature = ReferenceSignature(seed)
            if isempty(seed)
                signature = "";
            else
                signature = string(sprintf('%s|%d', seed.datasetName, seed.index));
            end
        end

        function tf = NoiseSettingMatches(storedValue, currentValue)
            if isempty(storedValue)
                tf = false;
                return;
            end
            tolerance = max(1e-12, 1e-9 * max(1, abs(currentValue)));
            tf = abs(storedValue - currentValue) <= tolerance;
        end

        function candidate = EmptyPredicted()
            candidate = struct('datasetName', '', 'index', [], 'X', [], 'Para', [], ...
                'handle', gobjects(0), 'textHandle', gobjects(0));
        end

        function candidate = EmptySolved()
            candidate = struct('datasetName', '', 'index', [], 'X', [], 'Para', [], ...
                'residualNorm', [], 'residualVector', [], 'gaitType', '', 'gaitAbbr', '', ...
                'seedInfo', struct(), 'predictedInfo', struct(), 'solverSettings', struct(), ...
                'solverOutput', struct(), 'exitflag', [], 'guessMode', '', ...
                'sectionInfo', struct(), 'sectionText', '', 'contactText', '', ...
                'handle', gobjects(0), 'textHandle', gobjects(0));
        end

        function text = ContactText(X, Para)
            % verdicts of the three contact rules for a solved orbit (ContactAdmissibility)
            text = '';
            try
                adm = ContactAdmissibility([X(:); Para(:)]);
                if ~adm.valid, return; end
                yesNo = {'no', 'yes'};
                text = sprintf('legs push %s (min force %.3g), mean speed %.4g, retraction %s', ...
                    yesNo{adm.push + 1}, adm.minLegForce, adm.meanSpeed, yesNo{adm.retract + 1});
            catch
            end
        end
    end
end
