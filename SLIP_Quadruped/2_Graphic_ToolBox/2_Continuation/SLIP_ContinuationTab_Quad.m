classdef SLIP_ContinuationTab_Quad < handle
%SLIP_CONTINUATIONTAB_QUAD The Continuation tab of SLIP_Quadruped_GUI: 1D, Para and 2D subtabs.
%   TAB = SLIP_ContinuationTab_Quad(HOST) holds the tab's state (seed 1
%   source, second seed, radius, pause/stop control, file names);
%   TAB.build(PARENT, FIG, AX) builds in PARENT (a uitab) three subtabs:
%       1D    NumericalContinuation1D_Quadruped_v2 from a validated seed pair
%       Para  move one parameter to a target (ParameterInterimSearch_Quadruped_v2,
%             ReconditionSeedPair_Quadruped_v2), then continue in 1D
%       2D    NumericalContinuation2D_Quadruped_v2 over a list of parameter values
%   Each subtab has a Continuation Preview (HOST.BuildPreview), Seed Selection
%   (Cursor | Index input | Percentage input | Solver, shared by the three),
%   Seed Solving (second seed at a state radius, SeedAtRadius_Quadruped_v2;
%   seed pair markers on the State Plot; the contact rules of the runs,
%   shared by the three subtabs and by the Floquet tab's rays: preset
%   Physical / Bifurcation search, pulling legs, negative speed, retraction,
%   ContinuationAdmissibilitySettings) and its Run / Pause / Stop panel.
%   Results are saved in subfolders of the data folder (HOST.Session.DataFolder,
%   ResultFolder): 1D and Para in _Continuation (with their temporary file
%   and debug log), 2D scans in _Scans/<run>.
%   FIG is the window (dialogs); AX the State Plot axes (seed pair markers).
%
%   HOST fields (values, and function handles into the manager that read live state):
%       Session, Preview          SLIP_Session_Quad; SLIP_ContinuationPreview_Quad
%       SolverOptions             optimset of the continuation solvers
%       ParameterOptions          display names of the parameters
%       ParameterIndex(name), ParameterKey(name)
%       ActiveDataset(), ParameterAt(results, index), SolutionCoordinates(X)
%       SetStatus(message), BuildPreview(grid, row), LayoutChanged()
%       BusyChanged()             after setBusy (the Floquet tab's controls)
%       SolvedSeed()              the Solve tab's solved seed (Solver source)
%       SolveSourceChanged()      after a radius change (the Solve tab's controls)
%
%   Read by the manager: SeedSourceMode, SecondSeed. Called by the manager:
%   updateSeedSourceControls(), updateParameterLabels(), clearSecondSeed(showStatus),
%   refreshSeedPair(), solvedSeedChanged(), setBusy(isBusy, owner), layout(),
%   options(title, temporaryFile) (run options with this tab's status,
%   preview and Pause/Stop), SLIP_ContinuationTab_Quad.SaveResult(...).
%   See ContinuationMonitor for a preview and status window of its own.

    properties
        Host
        Session
        Preview
        Figure = []
        Axes = []
        SolverOptions
        ParameterOptions = {}
        SeedSourceMode = 'Cursor'       % 'Cursor' | 'Index input' | 'Percentage input' | 'Solver'
        SeedIndex = 1                   % seed 1 of the Index input source
        SeedPercent = 5                 % seed 1 of the Percentage input source
        Radius = 0.05                   % state distance of the second seed
        SecondSeed                      % the solved second seed (and its markers)
        ScanParameterName = ''          % 2D Scan status line
        ScanParameterIndex = []
        ScanParameterValue = NaN
        ScanValuesSignature = ''        % branch, parameter and value the default list was made for
        SuggestedFileName = ''          % Para file name suggested last
        FileNameTyped = false           % the Para file name was typed
        ContactRules = struct()         % ContinuationAdmissibilitySettings of the runs
        MinHeight = struct('Action1D', 190, 'ActionPara', 250, 'Action2D', 250)
        UI = struct()
    end

    methods
        function obj = SLIP_ContinuationTab_Quad(host, parent, fig, ax)
            obj.Host = host;
            obj.Session = host.Session;
            obj.Preview = host.Preview;
            obj.SolverOptions = host.SolverOptions;
            obj.ParameterOptions = host.ParameterOptions;
            obj.SecondSeed = SLIP_ContinuationTab_Quad.EmptySecondSeed();
            obj.ContactRules = ContinuationAdmissibilitySettings();
            obj.UI.ContactRules = {};
            none = gobjects(0);
            names = {'File1D', 'Pause1D', 'Stop1D', 'Action1D', 'ActionContent1D', ...
                'ActionPara', 'ActionContentPara', 'FilePara', 'PausePara', 'StopPara', ...
                'Action2D', 'ActionContent2D', 'Pause2D', 'Stop2D', ...
                'Source1D', 'ValueLabel1D', 'Value1D', 'Context1D', 'Radius1D', ...
                'SourcePara', 'ValueLabelPara', 'ValuePara', 'ContextPara', 'RadiusPara', ...
                'Source2D', 'ValueLabel2D', 'Value2D', 'Context2D', 'Radius2D', ...
                'ParameterDropdown', 'TargetInput', 'ScanParameterDropdown', 'ScanValuesInput'};
            for k = 1:numel(names)
                obj.UI.(names{k}) = none;
            end
            if nargin > 1
                obj.build(parent, fig, ax);
            end
        end

        function build(obj, parent, fig, ax)
            % the tab in PARENT; FIG for dialogs, AX (the State Plot) for the seed pair markers
            obj.Figure = fig;
            obj.Axes = ax;
            continuationRootGrid = uigridlayout(parent, [1, 1]);
            continuationRootGrid.RowHeight = {'1x'};
            continuationRootGrid.ColumnWidth = {'1x'};
            continuationRootGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;

            obj.UI.SubTabs = uitabgroup(continuationRootGrid);
            obj.UI.SubTabs.Layout.Row = 1;
            obj.UI.SubTabs.Layout.Column = 1;
            obj.UI.Tab1D = uitab(obj.UI.SubTabs, 'Title', '1D');
            obj.UI.TabPara = uitab(obj.UI.SubTabs, 'Title', 'Para');
            obj.UI.Tab2D = uitab(obj.UI.SubTabs, 'Title', '2D');
            obj.UI.SubTabs.SelectionChangedFcn = @(src, event) obj.Host.LayoutChanged();

            continuationGrid = uigridlayout(obj.UI.Tab1D, [4, 1]);
            continuationGrid.RowHeight = {SLIP_GUIStyle_Quad.Size.PreviewRow, 'fit', 'fit', '1x'};
            continuationGrid.ColumnWidth = {'1x'};
            continuationGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            continuationGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            obj.Host.BuildPreview(continuationGrid, 1);

            continuationSeedPanel = uipanel(continuationGrid, 'Title', 'Seed Selection');
            continuationSeedPanel.Layout.Row = 2;
            continuationSeedPanel.Layout.Column = 1;
            [obj.UI.Source1D, obj.UI.ValueLabel1D, ...
                obj.UI.Value1D, obj.UI.Context1D] = ...
                obj.buildSeedSelection(continuationSeedPanel);

            continuationSeedSolvePanel = uipanel(continuationGrid, 'Title', 'Seed Solving');
            continuationSeedSolvePanel.Layout.Row = 3;
            continuationSeedSolvePanel.Layout.Column = 1;
            [obj.UI.Radius1D, obj.UI.SolveSeed1D, obj.UI.RemoveSeed1D, ...
                obj.UI.PlotPair1D, obj.UI.RemovePair1D] = ...
                obj.buildSeedSolving(continuationSeedSolvePanel);

            obj.UI.Action1D = uipanel(continuationGrid, ...
                'Title', '1D Continuation', ...
                'Scrollable', 'on');
            obj.UI.Action1D.Layout.Row = 4;
            obj.UI.Action1D.Layout.Column = 1;
            obj.UI.ActionContent1D = uipanel(obj.UI.Action1D, ...
                'BorderType', 'none', ...
                'Position', [1, 1, 200, obj.MinHeight.Action1D]);
            continuationActionGrid = uigridlayout(obj.UI.ActionContent1D, [4, 1]);
            continuationActionGrid.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            continuationActionGrid.ColumnWidth = {'1x'};
            continuationActionGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            continuationActionGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            continuationInstructionLabel = uilabel(continuationActionGrid, ...
                'Text', 'Choose the first seed, solve a validated second seed at the requested state-only radius, then run 1D continuation.', ...
                'WordWrap', 'on');
            continuationInstructionLabel.Layout.Row = 1;
            continuationInstructionLabel.Layout.Column = 1;

            continuationSummaryLabel = uilabel(continuationActionGrid, ...
                'Text', 'Run a GUI-embedded 1D continuation and keep the preview synchronized across the continuation tabs.', ...
                'WordWrap', 'on');
            continuationSummaryLabel.Layout.Row = 2;
            continuationSummaryLabel.Layout.Column = 1;

            continuationFileGrid = uigridlayout(continuationActionGrid, [1, 3]);
            continuationFileGrid.Layout.Row = 3;
            continuationFileGrid.Layout.Column = 1;
            continuationFileGrid.RowHeight = {'fit'};
            continuationFileGrid.ColumnWidth = {'fit', '1x', 'fit'};
            continuationFileGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            continuationFileGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            continuationFileLabel = uilabel(continuationFileGrid, 'Text', 'Solution file');
            continuationFileLabel.Layout.Row = 1;
            continuationFileLabel.Layout.Column = 1;

            obj.UI.File1D = uieditfield(continuationFileGrid, 'text', ...
                'Value', '', 'Placeholder', 'automatic: <gait>_<kl>_<ks>_<J>', ...
                'Tooltip', ['Final branch filename without the .mat extension. Empty: named after the ' ...
                'branch found, <gait>_<kl>_<ks>_<J>.mat (BranchFileName). Saved in the _Continuation subfolder; temporary progress in solution_temp.mat there.']);
            obj.UI.File1D.Layout.Row = 1;
            obj.UI.File1D.Layout.Column = 2;

            continuationFileExtensionLabel = uilabel(continuationFileGrid, 'Text', '.mat');
            continuationFileExtensionLabel.Layout.Row = 1;
            continuationFileExtensionLabel.Layout.Column = 3;

            continuationButtonGrid = uigridlayout(continuationActionGrid, [1, 3]);
            continuationButtonGrid.Layout.Row = 4;
            continuationButtonGrid.Layout.Column = 1;
            continuationButtonGrid.RowHeight = {'fit'};
            continuationButtonGrid.ColumnWidth = {'1x', '1x', '1x'};
            continuationButtonGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            continuationButtonGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.Run1D = uibutton(continuationButtonGrid, 'Text', 'Run', ...
                'ButtonPushedFcn', @(src, event) obj.run1D());
            obj.UI.Run1D.Layout.Row = 1;
            obj.UI.Run1D.Layout.Column = 1;

            obj.UI.Pause1D = uibutton(continuationButtonGrid, 'Text', 'Pause', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.togglePause('1D'));
            obj.UI.Pause1D.Layout.Row = 1;
            obj.UI.Pause1D.Layout.Column = 2;

            obj.UI.Stop1D = uibutton(continuationButtonGrid, 'Text', 'Stop', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.requestStop('1D'));
            obj.UI.Stop1D.Layout.Row = 1;
            obj.UI.Stop1D.Layout.Column = 3;

            parameterTabGrid = uigridlayout(obj.UI.TabPara, [4, 1]);
            parameterTabGrid.RowHeight = {SLIP_GUIStyle_Quad.Size.PreviewRow, 'fit', 'fit', '1x'};
            parameterTabGrid.ColumnWidth = {'1x'};
            parameterTabGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            parameterTabGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            obj.Host.BuildPreview(parameterTabGrid, 1);

            parameterSeedPanel = uipanel(parameterTabGrid, 'Title', 'Seed Selection');
            parameterSeedPanel.Layout.Row = 2;
            parameterSeedPanel.Layout.Column = 1;
            [obj.UI.SourcePara, obj.UI.ValueLabelPara, ...
                obj.UI.ValuePara, obj.UI.ContextPara] = ...
                obj.buildSeedSelection(parameterSeedPanel);

            parameterSeedSolvePanel = uipanel(parameterTabGrid, 'Title', 'Seed Solving');
            parameterSeedSolvePanel.Layout.Row = 3;
            parameterSeedSolvePanel.Layout.Column = 1;
            [obj.UI.RadiusPara, obj.UI.SolveSeedPara, ...
                obj.UI.RemoveSeedPara, obj.UI.PlotPairPara, ...
                obj.UI.RemovePairPara] = ...
                obj.buildSeedSolving(parameterSeedSolvePanel);

            obj.UI.ActionPara = uipanel(parameterTabGrid, ...
                'Title', 'Parameter Varying', ...
                'Scrollable', 'on');
            obj.UI.ActionPara.Layout.Row = 4;
            obj.UI.ActionPara.Layout.Column = 1;

            obj.UI.ActionContentPara = uipanel(obj.UI.ActionPara, ...
                'BorderType', 'none', ...
                'Position', [1, 1, 200, obj.MinHeight.ActionPara]);
            parameterOpGrid = uigridlayout(obj.UI.ActionContentPara, [6, 2]);
            parameterOpGrid.RowHeight = {'fit', 'fit', 'fit', 'fit', 'fit', 'fit'};
            parameterOpGrid.ColumnWidth = {'fit', '1x'};
            parameterOpGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            parameterOpGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
            parameterOpGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            parameterInstructionLabel = uilabel(parameterOpGrid, ...
                'Text', 'Select one parameter on the active branch, move it to a new target value, and continue from the updated seed pair.', ...
                'WordWrap', 'on');
            parameterInstructionLabel.Layout.Row = 1;
            parameterInstructionLabel.Layout.Column = [1 2];

            parameterVaryingLabel = uilabel(parameterOpGrid, 'Text', 'Parameter', 'Interpreter', 'latex');
            parameterVaryingLabel.Layout.Row = 2;
            parameterVaryingLabel.Layout.Column = 1;

            obj.UI.ParameterDropdown = uidropdown(parameterOpGrid, ...
                'Items', obj.ParameterOptions, ...
                'Value', obj.ParameterOptions{1}, ...
                'ValueChangedFcn', @(src, event) obj.parameterChanged());
            obj.UI.ParameterDropdown.Layout.Row = 2;
            obj.UI.ParameterDropdown.Layout.Column = 2;

            obj.UI.ParameterCurrentLabel = uilabel(parameterOpGrid, 'Text', 'Current value: n/a', 'WordWrap', 'on');
            obj.UI.ParameterCurrentLabel.Layout.Row = 3;
            obj.UI.ParameterCurrentLabel.Layout.Column = [1 2];

            targetParameterLabel = uilabel(parameterOpGrid, 'Text', 'Target Value');
            targetParameterLabel.Layout.Row = 4;
            targetParameterLabel.Layout.Column = 1;

            obj.UI.TargetInput = uieditfield(parameterOpGrid, 'numeric', ...
                'Value', 0, ...
                'ValueChangedFcn', @(src, event) obj.parameterChanged());
            obj.UI.TargetInput.Layout.Row = 4;
            obj.UI.TargetInput.Layout.Column = 2;

            parameterFileGrid = uigridlayout(parameterOpGrid, [1, 3]);
            parameterFileGrid.Layout.Row = 5;
            parameterFileGrid.Layout.Column = [1 2];
            parameterFileGrid.RowHeight = {'fit'};
            parameterFileGrid.ColumnWidth = {'fit', '1x', 'fit'};
            parameterFileGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            parameterFileGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            parameterFileLabel = uilabel(parameterFileGrid, 'Text', 'Solution file');
            parameterFileLabel.Layout.Row = 1;
            parameterFileLabel.Layout.Column = 1;

            obj.UI.FilePara = uieditfield(parameterFileGrid, 'text', ...
                'Value', 'ParameterVarying_kl_0', ...
                'Tooltip', 'Final parameter-varying branch filename without the .mat extension.', ...
                'ValueChangedFcn', @(src, event) obj.fileNameEdited());
            obj.UI.FilePara.Layout.Row = 1;
            obj.UI.FilePara.Layout.Column = 2;

            parameterFileExtensionLabel = uilabel(parameterFileGrid, 'Text', '.mat');
            parameterFileExtensionLabel.Layout.Row = 1;
            parameterFileExtensionLabel.Layout.Column = 3;

            parameterButtonGrid = uigridlayout(parameterOpGrid, [1, 3]);
            parameterButtonGrid.Layout.Row = 6;
            parameterButtonGrid.Layout.Column = [1 2];
            parameterButtonGrid.RowHeight = {'fit'};
            parameterButtonGrid.ColumnWidth = {'1x', '1x', '1x'};
            parameterButtonGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            parameterButtonGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.RunPara = uibutton(parameterButtonGrid, 'Text', 'Run', ...
                'ButtonPushedFcn', @(src, event) obj.runPara());
            obj.UI.RunPara.Layout.Row = 1;
            obj.UI.RunPara.Layout.Column = 1;

            obj.UI.PausePara = uibutton(parameterButtonGrid, 'Text', 'Pause', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.togglePause('Para'));
            obj.UI.PausePara.Layout.Row = 1;
            obj.UI.PausePara.Layout.Column = 2;

            obj.UI.StopPara = uibutton(parameterButtonGrid, 'Text', 'Stop', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.requestStop('Para'));
            obj.UI.StopPara.Layout.Row = 1;
            obj.UI.StopPara.Layout.Column = 3;

            scanTabGrid = uigridlayout(obj.UI.Tab2D, [4, 1]);
            scanTabGrid.RowHeight = {SLIP_GUIStyle_Quad.Size.PreviewRow, 'fit', 'fit', '1x'};
            scanTabGrid.ColumnWidth = {'1x'};
            scanTabGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            scanTabGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            obj.Host.BuildPreview(scanTabGrid, 1);

            scanSeedPanel = uipanel(scanTabGrid, 'Title', 'Seed Selection');
            scanSeedPanel.Layout.Row = 2;
            scanSeedPanel.Layout.Column = 1;
            [obj.UI.Source2D, obj.UI.ValueLabel2D, ...
                obj.UI.Value2D, obj.UI.Context2D] = ...
                obj.buildSeedSelection(scanSeedPanel);

            scanSeedSolvePanel = uipanel(scanTabGrid, 'Title', 'Seed Solving');
            scanSeedSolvePanel.Layout.Row = 3;
            scanSeedSolvePanel.Layout.Column = 1;
            [obj.UI.Radius2D, obj.UI.SolveSeed2D, ...
                obj.UI.RemoveSeed2D, obj.UI.PlotPair2D, ...
                obj.UI.RemovePair2D] = ...
                obj.buildSeedSolving(scanSeedSolvePanel);

            obj.UI.Action2D = uipanel(scanTabGrid, ...
                'Title', '2D Scan', ...
                'Scrollable', 'on');
            obj.UI.Action2D.Layout.Row = 4;
            obj.UI.Action2D.Layout.Column = 1;

            obj.UI.ActionContent2D = uipanel(obj.UI.Action2D, ...
                'BorderType', 'none', ...
                'Position', [1, 1, 200, obj.MinHeight.Action2D]);
            scanGrid = uigridlayout(obj.UI.ActionContent2D, [5, 2]);
            scanGrid.RowHeight = {'fit', 'fit', 'fit', 70, 'fit'};
            scanGrid.ColumnWidth = {'fit', '1x'};
            scanGrid.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
            scanGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
            scanGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            scanInstructionLabel = uilabel(scanGrid, ...
                'Text', 'Choose a parameter and provide the target values for a two-directional scan from the validated seed pair.', ...
                'WordWrap', 'on');
            scanInstructionLabel.Layout.Row = 1;
            scanInstructionLabel.Layout.Column = [1 2];

            parameterScanLabel = uilabel(scanGrid, 'Text', 'Parameter', 'Interpreter', 'latex');
            parameterScanLabel.Layout.Row = 2;
            parameterScanLabel.Layout.Column = 1;

            obj.UI.ScanParameterDropdown = uidropdown(scanGrid, ...
                'Items', obj.ParameterOptions, ...
                'Value', obj.ParameterOptions{1}, ...
                'ValueChangedFcn', @(src, event) obj.updateParameterLabels());
            obj.UI.ScanParameterDropdown.Layout.Row = 2;
            obj.UI.ScanParameterDropdown.Layout.Column = 2;

            obj.UI.ScanCurrentLabel = uilabel(scanGrid, 'Text', 'Current value: n/a', 'WordWrap', 'on');
            obj.UI.ScanCurrentLabel.Layout.Row = 3;
            obj.UI.ScanCurrentLabel.Layout.Column = [1 2];

            scanValuesLabel = uilabel(scanGrid, ...
                'Text', 'Value List', ...
                'VerticalAlignment', 'top');
            scanValuesLabel.Layout.Row = 4;
            scanValuesLabel.Layout.Column = 1;

            obj.UI.ScanValuesInput = uitextarea(scanGrid, ...
                'Value', {'0.8 0.9 1.0 1.1 1.2'}, ...
                'Tooltip', 'Defaults to 0.8, 0.9, 1.0, 1.1, and 1.2 times the loaded parameter value. Enter custom values separated by spaces, commas, semicolons, or line breaks.');
            obj.UI.ScanValuesInput.Layout.Row = 4;
            obj.UI.ScanValuesInput.Layout.Column = 2;

            scanButtonGrid = uigridlayout(scanGrid, [1, 3]);
            scanButtonGrid.Layout.Row = 5;
            scanButtonGrid.Layout.Column = [1 2];
            scanButtonGrid.RowHeight = {'fit'};
            scanButtonGrid.ColumnWidth = {'1x', '1x', '1x'};
            scanButtonGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            scanButtonGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.Run2D = uibutton(scanButtonGrid, 'Text', 'Run', ...
                'ButtonPushedFcn', @(src, event) obj.run2D());
            obj.UI.Run2D.Layout.Row = 1;
            obj.UI.Run2D.Layout.Column = 1;

            obj.UI.Pause2D = uibutton(scanButtonGrid, 'Text', 'Pause', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.togglePause('2D'));
            obj.UI.Pause2D.Layout.Row = 1;
            obj.UI.Pause2D.Layout.Column = 2;

            obj.UI.Stop2D = uibutton(scanButtonGrid, 'Text', 'Stop', ...
                'Enable', 'off', ...
                'ButtonPushedFcn', @(src, event) obj.requestStop('2D'));
            obj.UI.Stop2D.Layout.Row = 1;
            obj.UI.Stop2D.Layout.Column = 3;
        end

        function updateSeedSourceControls(obj)
            sourceDropdowns = [obj.UI.Source1D, ...
                obj.UI.SourcePara, ...
                obj.UI.Source2D];
            for iControl = 1:numel(sourceDropdowns)
                if isgraphics(sourceDropdowns(iControl)) && ...
                        ~strcmp(sourceDropdowns(iControl).Value, obj.SeedSourceMode)
                    sourceDropdowns(iControl).Value = obj.SeedSourceMode;
                end
            end

            obj.updateSeedValueControl(obj.UI.ValueLabel1D, obj.UI.Value1D);
            obj.updateSeedValueControl(obj.UI.ValueLabelPara, obj.UI.ValuePara);
            obj.updateSeedValueControl(obj.UI.ValueLabel2D, obj.UI.Value2D);

            radiusInputs = [obj.UI.Radius1D, obj.UI.RadiusPara, ...
                obj.UI.Radius2D];
            for iControl = 1:numel(radiusInputs)
                if isgraphics(radiusInputs(iControl))
                    radiusInputs(iControl).Value = obj.Radius;
                end
            end

            obj.refreshSeedContext();
        end

        function updateParameterLabels(obj)
            parameterPara = [];
            parameterContextName = '';
            parameterSeed = obj.firstSeed(false);
            if ~isempty(parameterSeed)
                parameterPara = parameterSeed.Para;
                parameterContextName = parameterSeed.datasetName;
            end

            paramIdx = obj.Host.ParameterIndex(obj.UI.ParameterDropdown.Value);
            if ~isempty(parameterPara) && ~isempty(paramIdx)
                obj.UI.ParameterCurrentLabel.Text = sprintf('Current value (%s): %.6g', ...
                    parameterContextName, parameterPara(paramIdx));
            else
                obj.UI.ParameterCurrentLabel.Text = 'Current value: n/a';
            end

            scanPara = [];
            scanContextName = '';
            scanSeed = obj.firstSeed(false);
            if ~isempty(scanSeed)
                scanPara = scanSeed.Para;
                scanContextName = scanSeed.datasetName;
            else
                scanDataset = obj.Host.ActiveDataset();
                if ~isempty(scanDataset)
                    scanPara = obj.Host.ParameterAt(scanDataset.results, 1);
                    scanContextName = scanDataset.filename;
                end
            end

            scanIdx = obj.Host.ParameterIndex(obj.UI.ScanParameterDropdown.Value);
            if ~isempty(scanPara) && ~isempty(scanIdx)
                loadedScanValue = scanPara(scanIdx);
                obj.UI.ScanCurrentLabel.Text = sprintf('Current value (%s): %.6g', ...
                    scanContextName, loadedScanValue);
                scanDefaultSignature = sprintf('%s|%d|%.17g', ...
                    scanContextName, scanIdx, loadedScanValue);
                if ~strcmp(scanDefaultSignature, obj.ScanValuesSignature)
                    defaultScanValues = loadedScanValue .* [0.8, 0.9, 1.0, 1.1, 1.2];
                    obj.UI.ScanValuesInput.Value = {strtrim(sprintf('%.12g ', defaultScanValues))};
                    obj.ScanValuesSignature = scanDefaultSignature;
                end
            else
                obj.UI.ScanCurrentLabel.Text = 'Current value: n/a';
                obj.ScanValuesSignature = '';
            end
            obj.suggestFileName(parameterSeed);
        end

        function clearSecondSeed(obj, showStatus)
            if nargin < 2
                showStatus = true;
            end
            obj.removeSeedPairPlot();
            obj.SecondSeed = SLIP_ContinuationTab_Quad.EmptySecondSeed();
            if showStatus
                obj.Host.SetStatus('Cleared the solved continuation second seed.');
            end
            obj.refreshSeedContext();
        end

        function refreshSeedPair(obj)
            if isempty(obj.SecondSeed.X1) || isempty(obj.SecondSeed.X2)
                return;
            end
            if ~SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed1Handle) && ...
                    ~SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed2Handle)
                return;
            end

            [x1, y1, z1] = obj.Host.SolutionCoordinates(obj.SecondSeed.X1);
            [x2, y2, z2] = obj.Host.SolutionCoordinates(obj.SecondSeed.X2);
            xOffset = 0.02 * max(diff(obj.Axes.XLim), eps);
            yOffset = 0.02 * max(diff(obj.Axes.YLim), eps);
            zOffset = 0.02 * max(diff(obj.Axes.ZLim), eps);

            if SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed1Handle)
                obj.SecondSeed.seed1Handle.XData = x1;
                obj.SecondSeed.seed1Handle.YData = y1;
                obj.SecondSeed.seed1Handle.ZData = z1;
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed2Handle)
                obj.SecondSeed.seed2Handle.XData = x2;
                obj.SecondSeed.seed2Handle.YData = y2;
                obj.SecondSeed.seed2Handle.ZData = z2;
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed1TextHandle)
                obj.SecondSeed.seed1TextHandle.Position = [x1 + xOffset, y1 + yOffset, z1 + zOffset];
                obj.SecondSeed.seed1TextHandle.String = ' Seed 1';
            end
            if SLIP_GUIStyle_Quad.HasGraphics(obj.SecondSeed.seed2TextHandle)
                obj.SecondSeed.seed2TextHandle.Position = [x2 + xOffset, y2 + yOffset, z2 + zOffset];
                obj.SecondSeed.seed2TextHandle.String = ' Seed 2';
            end
        end

        function setBusy(obj, isBusy, controlOwner)
            if nargin < 3
                controlOwner = '';
            end
            obj.Session.Busy = isBusy;
            if isBusy
                obj.Figure.Pointer = 'watch';
                state = 'off';
                obj.Session.PauseRequested = false;
                obj.Session.StopRequested = false;
                obj.Session.BusyOwner = char(string(controlOwner));
            else
                obj.Figure.Pointer = 'arrow';
                state = 'on';
                obj.Session.PauseRequested = false;
                obj.Session.StopRequested = false;
                obj.Session.BusyOwner = '';
            end
            obj.UI.Run1D.Enable = state;
            obj.UI.RunPara.Enable = state;
            obj.UI.Run2D.Enable = state;
            seedActionButtons = [obj.UI.SolveSeed1D, obj.UI.RemoveSeed1D, ...
                obj.UI.PlotPair1D, obj.UI.RemovePair1D, ...
                obj.UI.SolveSeedPara, obj.UI.RemoveSeedPara, ...
                obj.UI.PlotPairPara, obj.UI.RemovePairPara, ...
                obj.UI.SolveSeed2D, obj.UI.RemoveSeed2D, ...
                obj.UI.PlotPair2D, obj.UI.RemovePair2D];
            for iControl = 1:numel(seedActionButtons)
                if isgraphics(seedActionButtons(iControl))
                    seedActionButtons(iControl).Enable = state;
                end
            end
            if isgraphics(obj.UI.File1D)
                obj.UI.File1D.Enable = state;
            end
            if isgraphics(obj.UI.FilePara)
                obj.UI.FilePara.Enable = state;
            end
            if isgraphics(obj.UI.ParameterDropdown)
                obj.UI.ParameterDropdown.Enable = state;
            end
            if isgraphics(obj.UI.TargetInput)
                obj.UI.TargetInput.Enable = state;
            end
            if isgraphics(obj.UI.ScanParameterDropdown)
                obj.UI.ScanParameterDropdown.Enable = state;
            end
            if isgraphics(obj.UI.ScanValuesInput)
                obj.UI.ScanValuesInput.Enable = state;
            end
            if isgraphics(obj.UI.Pause1D)
                obj.UI.Pause1D.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, '1D'));
                obj.UI.Pause1D.Text = 'Pause';
            end
            if isgraphics(obj.UI.Stop1D)
                obj.UI.Stop1D.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, '1D'));
            end
            if isgraphics(obj.UI.PausePara)
                obj.UI.PausePara.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, 'Para'));
                obj.UI.PausePara.Text = 'Pause';
            end
            if isgraphics(obj.UI.StopPara)
                obj.UI.StopPara.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, 'Para'));
            end
            if isgraphics(obj.UI.Pause2D)
                obj.UI.Pause2D.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, '2D'));
                obj.UI.Pause2D.Text = 'Pause';
            end
            if isgraphics(obj.UI.Stop2D)
                obj.UI.Stop2D.Enable = SLIP_GUIStyle_Quad.OnOff(isBusy && strcmp(obj.Session.BusyOwner, '2D'));
            end
            obj.Host.BusyChanged();
            drawnow limitrate;
        end

        function contactPresetChanged(obj, value)
            switch value
                case 'Physical'
                    obj.ContactRules = ContinuationAdmissibilitySettings();
                case 'Bifurcation search'
                    obj.ContactRules = ContinuationAdmissibilitySettings(struct('Preset', 'search'));
            end
            obj.syncContactRules();
        end

        function contactRuleChanged(obj, field, value)
            obj.ContactRules.(field) = logical(value);
            obj.syncContactRules();
        end

        function syncContactRules(obj)
            % show the shared settings in every subtab, with the preset they match
            s = obj.ContactRules;
            if isequal(s, ContinuationAdmissibilitySettings())
                preset = 'Physical';
            elseif isequal(s, ContinuationAdmissibilitySettings(struct('Preset', 'search')))
                preset = 'Bifurcation search';
            else
                preset = 'Custom';
            end
            for k = 1:numel(obj.UI.ContactRules)
                c = obj.UI.ContactRules{k};
                if ~isvalid(c.Preset), continue; end
                c.Preset.Value = preset;
                c.Tension.Value = s.AllowTension;
                c.Speed.Value = s.AllowNegativeSpeed;
                c.Retraction.Value = s.RequireRetraction;
            end
        end

        function continuationOptions = options(obj, branchTitle, temporaryFile)
            callbacks = struct();
            callbacks.onAcceptedPoint = [];
            callbacks.onStatus = @(state) obj.handleStatus(state, branchTitle);
            callbacks.onFinish = @(state) obj.handleFinish(state, branchTitle);
            callbacks.onControl = @() obj.pollControl();

            continuationOptions = struct();
            continuationOptions.ResetFigureOnStart = false;
            continuationOptions.ClearCommandWindow = false;
            continuationOptions.SaveTempSol = true;
            continuationOptions.TemporarySolutionFile = temporaryFile;
            continuationOptions.DeleteTempSolOnFinish = true;
            continuationOptions.RequireTemporarySave = true;
            continuationOptions.IlluSols = false;
            continuationOptions.DisplayCommandStatus = false;
            continuationOptions.DirectionPauseSeconds = 0;
            continuationOptions.FailurePauseSeconds = 0;
            continuationOptions.RadiusReductionPauseSeconds = 0;
            continuationOptions.PromptVelocityZeroCrossing = false;
            continuationOptions.AllowTension = obj.ContactRules.AllowTension;
            continuationOptions.AllowNegativeSpeed = obj.ContactRules.AllowNegativeSpeed;
            continuationOptions.RequireRetraction = obj.ContactRules.RequireRetraction;
            continuationOptions.BranchTitle = branchTitle;
            continuationOptions.Callbacks = callbacks;
        end

        function solvedSeedChanged(obj)
            % the Solve tab's solved seed changed: a second seed taken from it is stale
            if strcmp(obj.SeedSourceMode, 'Solver')
                obj.clearSecondSeed(false);
                obj.updateSeedSourceControls();
            end
        end

        function layout(obj)
            % after a resize or a tab change: the scrollable Run panels fill their subtab
            obj.layout1D();
            obj.layoutPara();
            obj.layout2D();
        end
    end

    methods (Access = private)
        function [sourceDropdown, valueLabel, valueInput, contextLabel] = buildSeedSelection(obj, parentPanel)
            continuationSeedGrid = uigridlayout(parentPanel, [2, 4]);
            continuationSeedGrid.RowHeight = {'fit', 'fit'};
            continuationSeedGrid.ColumnWidth = {'fit', '1x', 'fit', '1x'};
            continuationSeedGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            continuationSeedGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            continuationSeedGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            sourceLabel = uilabel(continuationSeedGrid, 'Text', 'Source');
            sourceLabel.Layout.Row = 1;
            sourceLabel.Layout.Column = 1;

            sourceDropdown = uidropdown(continuationSeedGrid, ...
                'Items', {'Cursor', 'Index input', 'Percentage input', 'Solver'}, ...
                'Value', obj.SeedSourceMode, ...
                'ValueChangedFcn', @(src, event) obj.seedSourceChanged(src));
            sourceDropdown.Layout.Row = 1;
            sourceDropdown.Layout.Column = 2;

            valueLabel = uilabel(continuationSeedGrid, 'Text', 'Index');
            valueLabel.Layout.Row = 1;
            valueLabel.Layout.Column = 3;

            valueInput = uieditfield(continuationSeedGrid, 'numeric', ...
                'Value', obj.SeedIndex, ...
                'ValueDisplayFormat', '%.0f', ...
                'ValueChangedFcn', @(src, event) obj.seedValueChanged(src));
            valueInput.Layout.Row = 1;
            valueInput.Layout.Column = 4;

            contextLabel = uilabel(continuationSeedGrid, ...
                'Text', 'Cursor source: click a branch point to choose seed 1.', ...
                'WordWrap', 'on');
            contextLabel.Layout.Row = 2;
            contextLabel.Layout.Column = [1 4];
        end

        function [radiusInput, solveButton, removeButton, plotButton, removePlotButton] = buildSeedSolving(obj, parentPanel)
            seedSolveGrid = uigridlayout(parentPanel, [4, 4]);
            seedSolveGrid.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            seedSolveGrid.ColumnWidth = {'fit', '1x', '1x', '1x'};
            seedSolveGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            seedSolveGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            seedSolveGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            radiusLabel = uilabel(seedSolveGrid, 'Text', 'Radius');
            radiusLabel.Layout.Row = 1;
            radiusLabel.Layout.Column = 1;

            radiusInput = uieditfield(seedSolveGrid, 'numeric', ...
                'Value', obj.Radius, ...
                'LowerLimit', 1e-6, ...
                'ValueChangedFcn', @(src, event) obj.radiusChanged(src));
            radiusInput.Layout.Row = 1;
            radiusInput.Layout.Column = 2;

            solveButton = uibutton(seedSolveGrid, 'Text', 'Solve Second Seed', ...
                'ButtonPushedFcn', @(src, event) obj.solveSecondSeed(true));
            solveButton.Layout.Row = 1;
            solveButton.Layout.Column = 3;

            removeButton = uibutton(seedSolveGrid, 'Text', 'Remove Solved Second Seed', ...
                'ButtonPushedFcn', @(src, event) obj.clearSecondSeed(true));
            removeButton.Layout.Row = 1;
            removeButton.Layout.Column = 4;

            solveInfo = uilabel(seedSolveGrid, ...
                'Text', 'Second seed solver uses periodicity constraints plus a state-only radius constraint.', ...
                'WordWrap', 'on');
            solveInfo.Layout.Row = 2;
            solveInfo.Layout.Column = [1 4];

            seedPlotGrid = uigridlayout(seedSolveGrid, [1, 2]);
            seedPlotGrid.Layout.Row = 3;
            seedPlotGrid.Layout.Column = [1 4];
            seedPlotGrid.RowHeight = {'fit'};
            seedPlotGrid.ColumnWidth = {'1x', '1x'};
            seedPlotGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            seedPlotGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            plotButton = uibutton(seedPlotGrid, 'Text', 'Plot Sol Pair', ...
                'ButtonPushedFcn', @(src, event) obj.plotSeedPair());
            plotButton.Layout.Row = 1;
            plotButton.Layout.Column = 1;

            removePlotButton = uibutton(seedPlotGrid, 'Text', 'Remove Plots', ...
                'ButtonPushedFcn', @(src, event) obj.removeSeedPairPlot());
            removePlotButton.Layout.Row = 1;
            removePlotButton.Layout.Column = 2;

            obj.buildContactRules(seedSolveGrid, 4);
        end

        function buildContactRules(obj, grid, row)
            % contact rules of the runs (ContinuationAdmissibilitySettings), one set for all subtabs
            rulesGrid = uigridlayout(grid, [2, 3]);
            rulesGrid.Layout.Row = row;
            rulesGrid.Layout.Column = [1 4];
            rulesGrid.RowHeight = {'fit', 'fit'};
            rulesGrid.ColumnWidth = {'1x', '1x', '1x'};
            rulesGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            rulesGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            rulesGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            rulesLabel = uilabel(rulesGrid, 'Text', 'Contact rules');
            rulesLabel.Layout.Row = 1;
            rulesLabel.Layout.Column = 1;
            c = struct();
            c.Preset = uidropdown(rulesGrid, 'Items', {'Physical', 'Bifurcation search', 'Custom'}, ...
                'Tooltip', ['Physical: legs push, speed not negative, legs land retracting. ' ...
                'Bifurcation search: legs may pull and speeds turn negative; retraction still required.'], ...
                'ValueChangedFcn', @(src, event) obj.contactPresetChanged(src.Value));
            c.Preset.Layout.Row = 1;
            c.Preset.Layout.Column = [2 3];
            c.Tension = uicheckbox(rulesGrid, 'Text', 'Pulling legs', ...
                'Tooltip', 'Allow solutions whose stance legs pull on the ground (leg force < 0).', ...
                'ValueChangedFcn', @(src, event) obj.contactRuleChanged('AllowTension', src.Value));
            c.Tension.Layout.Row = 2;
            c.Tension.Layout.Column = 1;
            c.Speed = uicheckbox(rulesGrid, 'Text', 'Negative speed', ...
                'Tooltip', 'Allow the mean speed to turn negative (gaits in place always pass).', ...
                'ValueChangedFcn', @(src, event) obj.contactRuleChanged('AllowNegativeSpeed', src.Value));
            c.Speed.Layout.Row = 2;
            c.Speed.Layout.Column = 2;
            c.Retraction = uicheckbox(rulesGrid, 'Text', 'Retraction', ...
                'Tooltip', ['Require every leg to land swinging against the direction of travel ' ...
                '(not tested below mean speed 0.05).'], ...
                'ValueChangedFcn', @(src, event) obj.contactRuleChanged('RequireRetraction', src.Value));
            c.Retraction.Layout.Row = 2;
            c.Retraction.Layout.Column = 3;
            obj.UI.ContactRules{end+1} = c;
            obj.syncContactRules();
        end

        function seedSourceChanged(obj, src)
            obj.SeedSourceMode = char(string(src.Value));
            if strcmp(obj.SeedSourceMode, 'Index input') && ...
                    ~isempty(obj.Session.CurrentSolution.results) && ~isempty(obj.Session.CurrentSolution.index)
                obj.SeedIndex = obj.Session.CurrentSolution.index;
            end
            obj.clearSecondSeed(false);
            obj.updateSeedSourceControls();
            obj.updateParameterLabels();
        end

        function seedValueChanged(obj, src)
            switch obj.SeedSourceMode
                case 'Index input'
                    obj.SeedIndex = SLIP_SolveTab_Quad.NormalizeIndex(src.Value, obj.SeedIndex);
                case 'Percentage input'
                    obj.SeedPercent = max(0, min(100, src.Value));
                otherwise
                    obj.updateSeedSourceControls();
                    return;
            end
            obj.clearSecondSeed(false);
            obj.updateSeedSourceControls();
            obj.updateParameterLabels();
        end

        function radiusChanged(obj, src)
            obj.Radius = max(1e-6, src.Value);
            obj.clearSecondSeed(false);
            obj.updateSeedSourceControls();
            obj.Host.SolveSourceChanged();
        end

        function updateSeedValueControl(obj, valueLabel, valueInput)
            if ~(isgraphics(valueLabel) && isgraphics(valueInput))
                return;
            end

            switch obj.SeedSourceMode
                case 'Index input'
                    valueLabel.Text = 'Index';
                    valueInput.ValueDisplayFormat = '%.0f';
                    valueInput.Value = obj.SeedIndex;
                    valueInput.Editable = 'on';
                    valueInput.Enable = 'on';
                case 'Percentage input'
                    valueLabel.Text = 'Percentage';
                    valueInput.ValueDisplayFormat = '%.3g%%';
                    valueInput.Value = obj.SeedPercent;
                    valueInput.Editable = 'on';
                    valueInput.Enable = 'on';
                case 'Cursor'
                    valueLabel.Text = 'Cursor Index';
                    valueInput.ValueDisplayFormat = '%.0f';
                    if ~isempty(obj.Session.CurrentSolution.index)
                        valueInput.Value = obj.Session.CurrentSolution.index;
                    else
                        valueInput.Value = obj.SeedIndex;
                    end
                    valueInput.Editable = 'off';
                    valueInput.Enable = 'off';
                otherwise
                    solved = obj.Host.SolvedSeed();
                    valueLabel.Text = 'Solved Index';
                    valueInput.ValueDisplayFormat = '%.0f';
                    if ~isempty(solved.index)
                        valueInput.Value = solved.index;
                    else
                        valueInput.Value = 0;
                    end
                    valueInput.Editable = 'off';
                    valueInput.Enable = 'off';
            end
        end

        function radiusValue = radius(obj)
            radiusValue = max(1e-6, obj.Radius);
        end

        function parameterChanged(obj)
            obj.FileNameTyped = false;
            obj.updateParameterLabels();
        end

        function fileNameEdited(obj)
            if ~isgraphics(obj.UI.FilePara)
                return;
            end
            obj.FileNameTyped = ~isempty(strtrim(char(string(obj.UI.FilePara.Value))));
            if ~obj.FileNameTyped
                obj.updateParameterLabels();
            end
        end

        function suggestFileName(obj, seed)
            % [C<k>_]<family>_<kl>_<ks>_<J>[_<key><value>] at the target
            % value (BranchFileName): continuum prefix and family of the
            % seed's branch file when it is named by the convention, else
            % the seed's gait (same name as a 2D scan)
            if ~isgraphics(obj.UI.FilePara)
                return;
            end

            suggestedName = 'ParameterVarying';
            paramIdx = obj.Host.ParameterIndex(obj.UI.ParameterDropdown.Value);
            targetValue = obj.UI.TargetInput.Value;
            if ~isempty(seed) && ~isempty(paramIdx) && isnumeric(targetValue) && ...
                    isscalar(targetValue) && isfinite(targetValue)
                try
                    parts = BranchNameParts(seed.datasetName);
                    if parts.valid
                        family = [parts.prefix parts.family];
                    else
                        gait = SeedGait_Quadruped_v2(seed.X);
                        family = gait.abbr;
                    end
                    Para = seed.Para(:);
                    Para(paramIdx) = targetValue;
                    name = BranchFileName([seed.X(:); Para], family);
                    suggestedName = name(1:end - 4);
                catch
                    % a suggestion must never stop the seed update
                end
            end

            currentName = strtrim(char(string(obj.UI.FilePara.Value)));
            if ~obj.FileNameTyped || isempty(currentName) || ...
                    strcmp(currentName, obj.SuggestedFileName)
                obj.UI.FilePara.Value = suggestedName;
                obj.FileNameTyped = false;
            end
            obj.SuggestedFileName = suggestedName;
        end

        function seed = firstSeed(obj, showAlert)
            if nargin < 2
                showAlert = true;
            end

            seed = [];
            switch obj.SeedSourceMode
                case 'Cursor'
                    if isempty(obj.Session.CurrentSolution.results)
                        if showAlert
                            uialert(obj.Figure, 'Click a branch point before using cursor-based continuation seeding.', 'Continuation Seed Selection');
                        end
                        return;
                    end
                    seed = struct('datasetName', obj.Session.CurrentSolution.datasetName, ...
                        'sourceMode', obj.SeedSourceMode, ...
                        'index', obj.Session.CurrentSolution.index, ...
                        'percent', [], ...
                        'X', obj.Session.CurrentSolution.X(:), ...
                        'Para', obj.Session.CurrentSolution.Para(:), ...
                        'results', obj.Session.CurrentSolution.results);

                case 'Index input'
                    dataset = obj.Host.ActiveDataset();
                    if isempty(dataset)
                        if showAlert
                            uialert(obj.Figure, 'Select a plotted dataset before using manual index input for continuation.', 'Continuation Seed Selection');
                        end
                        return;
                    end
                    nPts = size(dataset.results, 2);
                    idx = max(1, min(nPts, round(obj.SeedIndex)));
                    obj.SeedIndex = idx;
                    seed = struct('datasetName', dataset.filename, ...
                        'sourceMode', obj.SeedSourceMode, ...
                        'index', idx, ...
                        'percent', [], ...
                        'X', dataset.results(1:22, idx), ...
                        'Para', obj.Host.ParameterAt(dataset.results, idx), ...
                        'results', dataset.results);

                case 'Percentage input'
                    dataset = obj.Host.ActiveDataset();
                    if isempty(dataset)
                        if showAlert
                            uialert(obj.Figure, 'Select a plotted dataset before using percentage input for continuation.', 'Continuation Seed Selection');
                        end
                        return;
                    end
                    nPts = size(dataset.results, 2);
                    pct = max(0, min(100, obj.SeedPercent));
                    obj.SeedPercent = pct;
                    idx = SLIP_ContinuationTab_Quad.PercentageToIndex(pct, nPts);
                    seed = struct('datasetName', dataset.filename, ...
                        'sourceMode', obj.SeedSourceMode, ...
                        'index', idx, ...
                        'percent', pct, ...
                        'X', dataset.results(1:22, idx), ...
                        'Para', obj.Host.ParameterAt(dataset.results, idx), ...
                        'results', dataset.results);

                otherwise
                    solved = obj.Host.SolvedSeed();
                    if isempty(solved.X)
                        if showAlert
                            uialert(obj.Figure, 'Solve a solution in the Solve tab before using Solver as the continuation seed source.', 'Continuation Seed Selection');
                        end
                        return;
                    end
                    if isempty(solved.datasetName)
                        datasetName = 'Solved solution';
                    else
                        datasetName = solved.datasetName;
                    end
                    seed = struct('datasetName', datasetName, ...
                        'sourceMode', obj.SeedSourceMode, ...
                        'index', solved.index, ...
                        'percent', [], ...
                        'X', solved.X(:), ...
                        'Para', solved.Para(:), ...
                        'results', []);
            end
        end

        function refreshSeedContext(obj)
            contextLabels = [obj.UI.Context1D, ...
                obj.UI.ContextPara, ...
                obj.UI.Context2D];
            if ~any(isgraphics(contextLabels))
                return;
            end

            seed = obj.firstSeed(false);
            if isempty(seed)
                switch obj.SeedSourceMode
                    case 'Cursor'
                        contextText = 'Cursor source: click a branch point to choose seed 1.';
                    case 'Index input'
                        contextText = 'Index source: select a plotted dataset and enter seed 1 index.';
                    case 'Percentage input'
                        contextText = 'Percentage source: select a plotted dataset and enter branch percentage for seed 1.';
                    otherwise
                        contextText = 'Solver source: solve a solution in the Solve tab first.';
                end
            else
                if isempty(seed.index)
                    indexText = 'n/a';
                else
                    indexText = sprintf('%d', seed.index);
                end
                if isempty(seed.percent)
                    percentText = '';
                else
                    percentText = sprintf(' | %.3g%%', seed.percent);
                end
                if obj.secondSeedIsCurrent(seed, obj.radius())
                    pairText = sprintf(' | seed 2 solved, distance %.6g', obj.SecondSeed.distance);
                else
                    pairText = ' | seed 2 not solved';
                end
                contextText = sprintf('%s source: %s | index %s%s | seed 1 dx %.6g%s', ...
                    obj.SeedSourceMode, seed.datasetName, indexText, percentText, seed.X(1), pairText);
            end

            for iControl = 1:numel(contextLabels)
                if isgraphics(contextLabels(iControl))
                    contextLabels(iControl).Text = contextText;
                end
            end
        end

        function isCurrent = secondSeedIsCurrent(obj, seed, radiusValue)
            isCurrent = false;
            if isempty(seed) || isempty(obj.SecondSeed.X1) || isempty(obj.SecondSeed.X2)
                return;
            end
            if numel(obj.SecondSeed.Para) ~= numel(seed.Para)
                return;
            end

            tolerance = 1e-9;
            isCurrent = strcmp(obj.SecondSeed.sourceMode, seed.sourceMode) && ...
                strcmp(obj.SecondSeed.datasetName, seed.datasetName) && ...
                isequaln(obj.SecondSeed.index, seed.index) && ...
                abs(obj.SecondSeed.radius - radiusValue) <= max(1e-10, tolerance * max(1, radiusValue)) && ...
                norm(obj.SecondSeed.X1(:) - seed.X(:)) <= 1e-8 && ...
                norm(obj.SecondSeed.Para(:) - seed.Para(:)) <= 1e-8;
        end

        function solved = solveSecondSeed(obj, showAlert)
            if nargin < 2
                showAlert = true;
            end
            solved = false;
            if obj.Session.Busy
                return;
            end

            seed = obj.firstSeed(showAlert);
            if isempty(seed)
                return;
            end
            if isempty(seed.Para)
                if showAlert
                    uialert(obj.Figure, 'The selected seed does not include parameter values.', 'Second Seed Solver');
                end
                return;
            end

            radiusValue = obj.radius();
            obj.clearSecondSeed(false);
            obj.Host.SetStatus(sprintf('Second seed solver starting.\nSeed 1: %s index %s\nTarget state distance: %.6g', ...
                seed.datasetName, SLIP_ContinuationTab_Quad.IndexText(seed.index), radiusValue));

            obj.setBusy(true);
            try
                solverOPTS = optimset(obj.SolverOptions, 'Display', 'off', 'TolFun', 1e-12, 'TolX', 1e-12);
                [xSecond, solveInfo] = SeedAtRadius_Quadruped_v2(seed, radiusValue, solverOPTS, ...
                    struct('StatusFcn', @(message) obj.Host.SetStatus(message)));
                if solveInfo.periodicResidualNorm >= 1e-9
                    error('Second seed periodic residual %.3e is not below 1e-9.', solveInfo.periodicResidualNorm);
                end

                obj.SecondSeed = struct('datasetName', seed.datasetName, ...
                    'sourceMode', seed.sourceMode, ...
                    'index', seed.index, ...
                    'percent', seed.percent, ...
                    'X1', seed.X(:), ...
                    'X2', xSecond(:), ...
                    'Para', seed.Para(:), ...
                    'radius', radiusValue, ...
                    'residualNorm', solveInfo.periodicResidualNorm, ...
                    'distance', solveInfo.distance, ...
                    'distanceError', solveInfo.distanceError, ...
                    'seed1GaitType', solveInfo.seed1GaitType, ...
                    'seed1GaitAbbr', solveInfo.seed1GaitAbbr, ...
                    'gaitType', solveInfo.seed2GaitType, ...
                    'gaitAbbr', solveInfo.seed2GaitAbbr, ...
                    'exitflag', solveInfo.exitflag, ...
                    'solverOutput', solveInfo.output, ...
                    'solverAttempt', solveInfo.attemptName, ...
                    'seed1Handle', gobjects(0), ...
                    'seed2Handle', gobjects(0), ...
                    'seed1TextHandle', gobjects(0), ...
                    'seed2TextHandle', gobjects(0));
                solved = true;
                obj.Host.SetStatus(obj.secondSeedStatus('success'));
            catch ME
                obj.SecondSeed = SLIP_ContinuationTab_Quad.EmptySecondSeed();
                if showAlert
                    uialert(obj.Figure, ME.message, 'Second Seed Solver');
                end
                obj.Host.SetStatus(sprintf('Second seed solver failed.\nSeed 1: %s index %s\nReason: %s', ...
                    seed.datasetName, SLIP_ContinuationTab_Quad.IndexText(seed.index), ME.message));
            end
            obj.setBusy(false);
            obj.refreshSeedContext();
        end

        function statusText = secondSeedStatus(obj, statusKind)
            if strcmp(statusKind, 'success')
                statusText = sprintf(['Second seed solver succeeded.\n' ...
                    'Seed 1: %s index %s\n' ...
                    'Residual: %.3e\n' ...
                    'Gait type: %s (matched)\n' ...
                    'x velocity: %.6g\n' ...
                    'Distance from seed 1: %.6g'], ...
                    obj.SecondSeed.datasetName, ...
                    SLIP_ContinuationTab_Quad.IndexText(obj.SecondSeed.index), ...
                    obj.SecondSeed.residualNorm, ...
                    SLIP_ContinuationTab_Quad.GaitText(obj.SecondSeed), ...
                    obj.SecondSeed.X2(1), ...
                    obj.SecondSeed.distance);
            else
                statusText = 'Second seed solver status unavailable.';
            end
        end

        function removeSeedPairPlot(obj)
            handlesToDelete = [obj.SecondSeed.seed1Handle, obj.SecondSeed.seed2Handle, ...
                obj.SecondSeed.seed1TextHandle, obj.SecondSeed.seed2TextHandle];
            for iHandle = 1:numel(handlesToDelete)
                if isgraphics(handlesToDelete(iHandle))
                    delete(handlesToDelete(iHandle));
                end
            end
            obj.SecondSeed.seed1Handle = gobjects(0);
            obj.SecondSeed.seed2Handle = gobjects(0);
            obj.SecondSeed.seed1TextHandle = gobjects(0);
            obj.SecondSeed.seed2TextHandle = gobjects(0);
        end

        function plotSeedPair(obj)
            seed = obj.firstSeed(true);
            if isempty(seed)
                return;
            end
            if ~obj.secondSeedIsCurrent(seed, obj.radius())
                uialert(obj.Figure, 'Solve a valid second seed before plotting the continuation seed pair.', 'Seed Displaying');
                return;
            end

            obj.removeSeedPairPlot();
            [obj.SecondSeed.seed1Handle, obj.SecondSeed.seed1TextHandle] = ...
                obj.plotSeedPoint(obj.SecondSeed.X1, ' Seed 1');
            [obj.SecondSeed.seed2Handle, obj.SecondSeed.seed2TextHandle] = ...
                obj.plotSeedPoint(obj.SecondSeed.X2, ' Seed 2');
            obj.Host.SetStatus(sprintf('Plotted continuation seed pair.\nSeed 1: %s index %s\nSeed 2 distance: %.6g', ...
                obj.SecondSeed.datasetName, SLIP_ContinuationTab_Quad.IndexText(obj.SecondSeed.index), ...
                obj.SecondSeed.distance));
        end

        function [markerHandle, textHandle] = plotSeedPoint(obj, solutionVector, labelText)
            [xCoord, yCoord, zCoord] = obj.Host.SolutionCoordinates(solutionVector);
            xOffset = 0.02 * max(diff(obj.Axes.XLim), eps);
            yOffset = 0.02 * max(diff(obj.Axes.YLim), eps);
            zOffset = 0.02 * max(diff(obj.Axes.ZLim), eps);
            markerHandle = plot3(obj.Axes, xCoord, yCoord, zCoord, 'o', ...
                'LineStyle', 'none', ...
                'MarkerSize', 10, ...
                'MarkerFaceColor', SLIP_GUIStyle_Quad.Color.Marker, ...
                'MarkerEdgeColor', SLIP_GUIStyle_Quad.Color.Marker, ...
                'LineWidth', 1.2, ...
                'HitTest', 'off', ...
                'Tag', 'ContinuationSeedPairMarker');
            textHandle = text(obj.Axes, xCoord + xOffset, yCoord + yOffset, zCoord + zOffset, labelText, ...
                'Interpreter', 'none', ...
                'Color', SLIP_GUIStyle_Quad.Color.Marker, ...
                'BackgroundColor', SLIP_GUIStyle_Quad.Color.LabelBackground, ...
                'Margin', 1, ...
                'HorizontalAlignment', 'left', ...
                'VerticalAlignment', 'bottom', ...
                'HitTest', 'off', ...
                'Tag', 'ContinuationSeedPairText');
        end

        function seedPair = resolveSeedPair(obj, operationName)
            if nargin < 2
                operationName = '1D Continuation';
            end
            seedPair = [];
            seed = obj.firstSeed(true);
            if isempty(seed)
                return;
            end
            radiusValue = obj.radius();
            if ~obj.secondSeedIsCurrent(seed, radiusValue)
                uialert(obj.Figure, sprintf('Solve the second seed at the current seed source and radius before running %s.', ...
                    operationName), operationName);
                obj.Host.SetStatus(sprintf(['%s waiting for a solved second seed.\n' ...
                    'Seed 1: %s index %s\nRadius: %.6g'], ...
                    operationName, seed.datasetName, SLIP_ContinuationTab_Quad.IndexText(seed.index), radiusValue));
                return;
            end

            [gaitsMatch, seed1Gait, seed2Gait] = SeedGaitsMatch_Quadruped_v2( ...
                obj.SecondSeed.X1, obj.SecondSeed.X2);
            if ~gaitsMatch
                mismatchMessage = sprintf(['The continuation seed pair does not have matching identifiable gaits.\n' ...
                    'Seed 1: %s\nSeed 2: %s'], ...
                    seed1Gait.text, seed2Gait.text);
                uialert(obj.Figure, mismatchMessage, operationName);
                obj.Host.SetStatus(sprintf('%s blocked by seed gait mismatch.\n%s', operationName, mismatchMessage));
                return;
            end

            idxValue = obj.SecondSeed.index;
            if isempty(idxValue)
                idxValue = NaN;
            end
            seedPair = struct('datasetName', obj.SecondSeed.datasetName, ...
                'indices', [idxValue, NaN], ...
                'X1', obj.SecondSeed.X1(:), ...
                'X2', obj.SecondSeed.X2(:), ...
                'Para', obj.SecondSeed.Para(:), ...
                'results', seed.results);
        end

        function togglePause(obj, controlOwner)
            if nargin < 2
                controlOwner = '1D';
            end
            if ~obj.Session.Busy || obj.Session.StopRequested || ...
                    ~strcmp(obj.Session.BusyOwner, controlOwner)
                return;
            end

            [pauseButton, ~, operationName] = obj.controlHandles(controlOwner);
            obj.Session.PauseRequested = ~obj.Session.PauseRequested;
            if obj.Session.PauseRequested
                pauseButton.Text = 'Resume';
                obj.Host.SetStatus(sprintf('%s paused. Press Resume to continue or Stop to end the operation.', operationName));
            else
                pauseButton.Text = 'Pause';
                obj.Host.SetStatus(sprintf('%s resuming.', operationName));
            end
        end

        function requestStop(obj, controlOwner)
            if nargin < 2
                controlOwner = '1D';
            end
            if ~obj.Session.Busy || ~strcmp(obj.Session.BusyOwner, controlOwner)
                return;
            end

            [pauseButton, activeStopButton, operationName] = obj.controlHandles(controlOwner);
            obj.Session.StopRequested = true;
            obj.Session.PauseRequested = false;
            if isgraphics(pauseButton)
                pauseButton.Text = 'Pause';
                pauseButton.Enable = 'off';
            end
            if isgraphics(activeStopButton)
                activeStopButton.Enable = 'off';
            end
            obj.Host.SetStatus(sprintf('%s stop requested. Finishing the active solver callback safely.', operationName));
        end

        function [pauseButton, activeStopButton, operationName] = controlHandles(obj, controlOwner)
            switch controlOwner
                case 'Para'
                    pauseButton = obj.UI.PausePara;
                    activeStopButton = obj.UI.StopPara;
                    operationName = 'Parameter Varying';
                case '2D'
                    pauseButton = obj.UI.Pause2D;
                    activeStopButton = obj.UI.Stop2D;
                    operationName = '2D Scan';
                otherwise
                    pauseButton = obj.UI.Pause1D;
                    activeStopButton = obj.UI.Stop1D;
                    operationName = '1D Continuation';
            end
        end

        function control = pollControl(obj)
            if ~isgraphics(obj.Figure)
                control = struct('pauseRequested', false, 'stopRequested', true);
                return;
            end
            control = struct( ...
                'pauseRequested', obj.Session.PauseRequested, ...
                'stopRequested', obj.Session.StopRequested);
        end

        function solverOptions = controlledOptions(obj, baseOptions)
            existingOutputFcn = optimget(baseOptions, 'OutputFcn', []);
            solverOptions = optimset(baseOptions, 'OutputFcn', ...
                @(X, optimValues, solverState) obj.controlledOutput( ...
                existingOutputFcn, X, optimValues, solverState));
        end

        function stop = controlledOutput(obj, existingOutputFcn, X, optimValues, solverState)
            stop = SLIP_ContinuationTab_Quad.RunOutputFcn(existingOutputFcn, X, optimValues, solverState);
            if ~stop
                stop = obj.waitForControl();
            end
        end

        function stopRequested = waitForControl(obj)
            stopRequested = false;
            while true
                drawnow;
                control = obj.pollControl();
                if control.stopRequested
                    stopRequested = true;
                    return;
                end
                if ~control.pauseRequested
                    return;
                end
                pause(0.05);
            end
        end

        function throwIfStopped(obj, operationName)
            if obj.waitForControl()
                error('SLIP_Quadruped_GUI:OperationStopped', ...
                    '%s stopped by the user.', operationName);
            end
        end

        function stop = parameterStopCheck(obj)
            % StopFcn of the parameter-varying seed functions: throws when stopped
            obj.throwIfStopped('Parameter Varying');
            stop = false;
        end

        function handleStatus(obj, state, branchTitle)
            updateStatusDisplay = true;
            if isfield(state, 'phase')
                switch state.phase
                    case 'start'
                        obj.clearPredictor();
                        if isfield(state, 'results') && ~isempty(state.results)
                            obj.previewBranch(state.results, [branchTitle ' | seed pair']);
                        end
                    case {'corrector-start', 'backtrack'}
                        obj.previewPredictor(state, branchTitle);
                        updateStatusDisplay = false;
                end
            end
            if updateStatusDisplay
                statusText = SLIP_ContinuationMonitor_Quad.StatusText(state, branchTitle);
                if strcmp(branchTitle, '2D Scan')
                    obj.scanParameterFromState(state);
                    statusText = obj.scanStatusText(statusText);
                end
                obj.Host.SetStatus(statusText);
            end
        end

        function handleFinish(obj, state, branchTitle)
            if isfield(state, 'results') && ~isempty(state.results)
                obj.previewBranch(state.results, [branchTitle ' | finished'], ...
                    obj.Preview.PredictedSolution);
            end
            statusText = SLIP_ContinuationMonitor_Quad.StatusText(state, branchTitle);
            if strcmp(branchTitle, '2D Scan')
                obj.scanParameterFromState(state);
                statusText = obj.scanStatusText(statusText);
            end
            obj.Host.SetStatus(statusText);
        end

        function previewBranch(obj, varargin)
            % (branchResults, titleText, extraSolution)
            obj.Preview.showBranch(varargin{:});
        end

        function previewPredictor(obj, state, branchTitle)
            predictedSolution = SLIP_ContinuationMonitor_Quad.Field(state, 'predictedSolution', []);
            branchResults = SLIP_ContinuationMonitor_Quad.Field(state, 'results', []);
            if ~isnumeric(predictedSolution) || numel(predictedSolution) < 5 || isempty(branchResults)
                return;
            end
            obj.Preview.showPredicted(branchResults, predictedSolution, ...
                [SLIP_ContinuationMonitor_Quad.PreviewTitle(state, branchTitle) ' | predicted']);
        end

        function clearPredictor(obj)
            obj.Preview.clearPredictor();
        end

        function showSaved(obj, resultFile, parentName)
            % plot a saved branch from its result subfolder (_Continuation)
            [folder, stem, extension] = fileparts(resultFile);
            try
                obj.Host.ShowSavedBranches({[stem extension]}, parentName, folder);
            catch ME
                obj.Host.SetStatus(['Saved, but not plotted: ' ME.message]);
            end
        end

        function [resultFile, temporaryFile, fileName] = outputFiles1D(obj)
            resultFile = '';
            temporaryFile = '';
            fileName = '';
            rawName = strtrim(char(string(obj.UI.File1D.Value)));
            folder = ResultFolder(obj.Session.DataFolder, 'Continuation');
            if isempty(rawName)
                % named after the branch once it is found (run1D)
                resultFile = SLIP_ContinuationTab_Quad.AutomaticName;
                temporaryFile = fullfile(folder, 'solution_temp.mat');
                return;
            end
            [baseName, message] = SLIP_ContinuationTab_Quad.TypedBaseName(rawName, 'Continuation1D_Solution');
            if isempty(baseName)
                uialert(obj.Figure, message, '1D Continuation File');
                return;
            end
            fileName = [baseName '.mat'];
            obj.UI.File1D.Value = baseName;
            resultFile = fullfile(folder, fileName);
            temporaryFile = fullfile(folder, 'solution_temp.mat');

            if isfile(resultFile)
                choice = uiconfirm(obj.Figure, sprintf('Overwrite the existing file "%s"?', fileName), ...
                    '1D Continuation File', ...
                    'Options', {'Overwrite', 'Cancel'}, ...
                    'DefaultOption', 'Cancel', ...
                    'CancelOption', 'Cancel');
                if ~strcmp(choice, 'Overwrite')
                    resultFile = '';
                    temporaryFile = '';
                    fileName = '';
                end
            end
        end

        function [resultFile, temporaryFile, fileName] = outputFilesPara(obj)
            resultFile = '';
            temporaryFile = '';
            fileName = '';
            rawName = strtrim(char(string(obj.UI.FilePara.Value)));
            [baseName, message] = SLIP_ContinuationTab_Quad.TypedBaseName(rawName, 'ParameterVarying');
            if isempty(baseName)
                uialert(obj.Figure, message, 'Parameter Varying File');
                return;
            end
            fileName = [baseName '.mat'];
            obj.UI.FilePara.Value = baseName;
            folder = ResultFolder(obj.Session.DataFolder, 'Continuation');
            resultFile = fullfile(folder, fileName);
            temporaryFile = fullfile(folder, 'solution_temp.mat');

            if isfile(resultFile)
                choice = uiconfirm(obj.Figure, sprintf('Overwrite the existing file "%s"?', fileName), ...
                    'Parameter Varying File', ...
                    'Options', {'Overwrite', 'Cancel'}, ...
                    'DefaultOption', 'Cancel', ...
                    'CancelOption', 'Cancel');
                if ~strcmp(choice, 'Overwrite')
                    resultFile = '';
                    temporaryFile = '';
                    fileName = '';
                end
            end
        end

        function run1D(obj)
            if obj.Session.Busy
                return;
            end

            seedPair = obj.resolveSeedPair();
            if isempty(seedPair)
                return;
            end

            [resultFile, temporaryFile, ~] = obj.outputFiles1D();
            if isempty(resultFile)
                return;
            end

            obj.setBusy(true, '1D');
            try
                radiusValue = obj.radius();
                continuationSolverOptions = optimset(obj.SolverOptions, 'Display', 'off');
                continuationOptions = obj.options('1D Continuation', temporaryFile);
                [branchResults, flags, continuationInfo] = NumericalContinuation1D_Quadruped_v2( ...
                    seedPair.X1, seedPair.X2, seedPair.Para, radiusValue, ...
                    continuationSolverOptions, continuationOptions);
                if strcmp(resultFile, SLIP_ContinuationTab_Quad.AutomaticName)
                    folder = fileparts(temporaryFile);
                    resultFile = fullfile(folder, BranchFileName(branchResults, '', folder));
                end
                SLIP_ContinuationTab_Quad.SaveResult(resultFile, branchResults, flags, continuationInfo, ...
                    seedPair, radiusValue, continuationSolverOptions);
                obj.showSaved(resultFile, seedPair.datasetName);
                obj.Host.SetStatus(sprintf([ ...
                    '1D Continuation finished and saved\nFile: %s\nPoints found: %d\n' ...
                    'Termination: %s | %s\nSection: %s\nTemporary file removed: %s\nLog: %s'], ...
                    resultFile, size(branchResults, 2), char(flags(1)), char(flags(2)), ...
                    SLIP_ContinuationTab_Quad.SectionSummary(continuationInfo), ...
                    SLIP_GUIStyle_Quad.YesNo(~isfile(temporaryFile)), continuationInfo.log_file));
            catch ME
                uialert(obj.Figure, ME.message, 'Continuation Error');
                obj.Host.SetStatus(['1D continuation failed: ' ME.message]);
            end
            obj.setBusy(false);
        end

        function runPara(obj)
            if obj.Session.Busy
                return;
            end

            seedPair = obj.resolveSeedPair('Parameter Varying');
            if isempty(seedPair)
                return;
            end

            paramIdx = obj.Host.ParameterIndex(obj.UI.ParameterDropdown.Value);
            if isempty(paramIdx)
                uialert(obj.Figure, 'Select a valid parameter to vary.', 'Parameter Varying');
                return;
            end

            [resultFile, temporaryFile, ~] = obj.outputFilesPara();
            if isempty(resultFile)
                return;
            end

            obj.setBusy(true, 'Para');
            try
                targetValue = obj.UI.TargetInput.Value;
                initialValue = seedPair.Para(paramIdx);
                parameterKey = obj.Host.ParameterKey(obj.UI.ParameterDropdown.Value);
                parameterSolverOptions = optimset(obj.SolverOptions, ...
                    'Display', 'off', ...
                    'TolFun', 1e-9, ...
                    'TolX', 1e-12);
                controlledSolverOptions = obj.controlledOptions(parameterSolverOptions);
                obj.clearPredictor();
                obj.Host.SetStatus(sprintf([ ...
                    'Parameter Varying started.\nDataset: %s\nParameter: %s\n' ...
                    'Initial value: %.6g\nTarget value: %.6g'], ...
                    seedPair.datasetName, parameterKey, initialValue, targetValue));

                seedPairCallbacks = struct('Label', seedPair.datasetName, ...
                    'StopFcn', @() obj.parameterStopCheck(), ...
                    'PreviewFcn', @(branchResults, titleText) obj.previewBranch(branchResults, titleText), ...
                    'StatusFcn', @(message) obj.Host.SetStatus(message));
                [X1, X2, ParaOut] = ParameterInterimSearch_Quadruped_v2(seedPair.X1, seedPair.X2, ...
                    seedPair.Para, paramIdx, targetValue, controlledSolverOptions, seedPairCallbacks);
                radiusValue = obj.radius();
                finalPairSolverOptions = optimset(parameterSolverOptions, 'TolFun', 1e-12, 'TolX', 1e-12);
                controlledFinalPairOptions = obj.controlledOptions(finalPairSolverOptions);
                [X1, X2, finalSeedInfo] = ReconditionSeedPair_Quadruped_v2( ...
                    X1, X2, ParaOut, radiusValue, controlledFinalPairOptions, seedPairCallbacks);
                obj.throwIfStopped('Parameter Varying');

                variedSeedPair = seedPair;
                variedSeedPair.X1 = X1(:);
                variedSeedPair.X2 = X2(:);
                variedSeedPair.Para = ParaOut(:);
                continuationOptions = obj.options('Parameter Varying', temporaryFile);
                [branchResults, flags, continuationInfo] = NumericalContinuation1D_Quadruped_v2( ...
                    X1, X2, ParaOut, radiusValue, parameterSolverOptions, continuationOptions);
                continuationInfo.parameter_varying = struct( ...
                    'source_dataset', seedPair.datasetName, ...
                    'parameter_key', parameterKey, ...
                    'parameter_index', paramIdx, ...
                    'initial_value', initialValue, ...
                    'target_value', targetValue, ...
                    'final_seed_state_distance', finalSeedInfo.distance, ...
                    'final_seed_distance_error', finalSeedInfo.distanceError, ...
                    'final_seed_residuals', [finalSeedInfo.seed1ResidualNorm, finalSeedInfo.periodicResidualNorm], ...
                    'final_seed_gait', finalSeedInfo.seed1GaitAbbr);
                SLIP_ContinuationTab_Quad.SaveResult(resultFile, branchResults, flags, continuationInfo, ...
                    variedSeedPair, radiusValue, parameterSolverOptions);
                obj.showSaved(resultFile, seedPair.datasetName);
                obj.updateParameterLabels();
                obj.Host.SetStatus(sprintf([ ...
                    'Parameter Varying finished and saved\nFile: %s\nDataset: %s\n' ...
                    '%s: %.6g -> %.6g\nPoints found: %d\nTermination: %s | %s\n' ...
                    'Temporary file removed: %s\nLog: %s'], ...
                    resultFile, seedPair.datasetName, parameterKey, initialValue, ParaOut(paramIdx), ...
                    size(branchResults, 2), char(flags(1)), char(flags(2)), ...
                    SLIP_GUIStyle_Quad.YesNo(~isfile(temporaryFile)), continuationInfo.log_file));
            catch ME
                if strcmp(ME.identifier, 'SLIP_Quadruped_GUI:OperationStopped')
                    obj.Host.SetStatus('Parameter Varying stopped before continuation completed. No result file was saved.');
                else
                    uialert(obj.Figure, ME.message, 'Parameter Varying Error');
                    obj.Host.SetStatus(['Parameter Varying failed: ' ME.message]);
                end
            end
            obj.setBusy(false);
        end

        function run2D(obj)
            if obj.Session.Busy
                return;
            end

            seedPair = obj.resolveSeedPair('2D Scan');
            if isempty(seedPair)
                return;
            end

            paramIdx = obj.Host.ParameterIndex(obj.UI.ScanParameterDropdown.Value);
            if isempty(paramIdx)
                uialert(obj.Figure, 'Select a valid parameter to scan.', '2D Scan');
                return;
            end

            scanValues = SLIP_ContinuationTab_Quad.ParseScanValues(obj.UI.ScanValuesInput.Value);
            if isempty(scanValues) || any(~isfinite(scanValues)) || any(scanValues <= 0)
                uialert(obj.Figure, 'Enter one or more finite positive parameter values for the scan.', '2D Scan');
                return;
            end

            sourceFolder = obj.Session.DataFolder;
            parameterKey = obj.Host.ParameterKey(obj.UI.ScanParameterDropdown.Value);
            obj.ScanParameterName = parameterKey;
            obj.ScanParameterIndex = paramIdx;
            obj.ScanParameterValue = seedPair.Para(paramIdx);
            radiusValue = obj.radius();
            source = SLIP_ContinuationTab_Quad.ScanSource(seedPair, sourceFolder);
            scanSolverOptions = obj.controlledOptions(optimset( ...
                obj.SolverOptions, 'Display', 'off', 'TolFun', 1e-12, 'TolX', 1e-12));
            scansFolder = ResultFolder(sourceFolder, 'Scans');
            continuationOptions = obj.options( ...
                '2D Scan', fullfile(scansFolder, 'solution_tempo.mat'));
            continuationOptions.MaxIterationsPerDirection = 5000;
            continuationOptions.MinimumTimingBoundaryMargin = max(1e-6, ...
                1e-5 * max([abs(seedPair.X1(22)), abs(seedPair.X2(22)), 1]));
            scanOptions = struct( ...
                'OutputRoot', scansFolder, ...
                'RunName', '', ...
                'ResumeExisting', true, ...
                'CopySourceBranch', true, ...
                'ChangeToOutputFolder', true, ...
                'ContinueOnFailure', true, ...
                'StatusFcn', @(message) obj.scanStatus(message), ...
                'ControlFcn', @() obj.pollControl(), ...
                'ContinuationRunOptions', continuationOptions);

            obj.setBusy(true, '2D');
            try
                obj.clearPredictor();
                obj.previewBranch( ...
                    [[seedPair.X1; seedPair.Para], [seedPair.X2; seedPair.Para]], ...
                    sprintf('2D Scan | initial seed pair | radius %.6g', radiusValue));
                obj.Host.SetStatus(obj.scanStatusText(sprintf([ ...
                    '2D Scan started\nDataset: %s\nParameter: %s\n' ...
                    'Targets: %s\nState radius: %.6g'], ...
                    seedPair.datasetName, parameterKey, mat2str(scanValues), radiusValue)));

                scanReport = NumericalContinuation2D_Quadruped_v2( ...
                    source, scanValues, parameterKey, radiusValue, [], ...
                    scanSolverOptions, scanOptions);
                failureSummary = SLIP_ContinuationTab_Quad.ScanFailures(scanReport.failures);
                obj.Host.SetStatus(obj.scanStatusText(sprintf([ ...
                    '2D Scan finished\nParameter: %s\nCompleted: %d\n' ...
                    'Resumed/skipped: %d\nFailed: %d\nBlocked: %d\n' ...
                    'Failure detail: %s\nOutput: %s'], ...
                    parameterKey, numel(scanReport.completed_targets), ...
                    numel(scanReport.skipped_targets), numel(scanReport.failures), ...
                    numel(scanReport.blocked_targets), failureSummary, ...
                    scanReport.output_folder)));
            catch ME
                if obj.Session.StopRequested || ...
                        strcmp(ME.identifier, 'NumericalContinuation2D:OperationStopped')
                    obj.Host.SetStatus(obj.scanStatusText( ...
                        '2D Scan stopped. The active temporary 1D solution file was removed.'));
                else
                    uialert(obj.Figure, ME.message, '2D Scan Error');
                    obj.Host.SetStatus(obj.scanStatusText(['2D scan failed: ' ME.message]));
                end
            end
            obj.setBusy(false);
        end

        function scanStatus(obj, message)
            obj.scanParameterFromMessage(message);
            obj.Host.SetStatus(obj.scanStatusText(message));
        end

        function scanParameterFromState(obj, state)
            if isempty(obj.ScanParameterIndex)
                return;
            end

            para = SLIP_ContinuationMonitor_Quad.Field(state, 'Para', []);
            if isnumeric(para) && numel(para) >= obj.ScanParameterIndex
                candidateValue = para(obj.ScanParameterIndex);
                if isfinite(candidateValue)
                    obj.ScanParameterValue = candidateValue;
                end
            end
        end

        function scanParameterFromMessage(obj, message)
            if isempty(obj.ScanParameterName)
                return;
            end

            messageText = char(string(message));
            numberPattern = '[-+]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][-+]?\d+)?';
            keyPattern = regexptranslate('escape', obj.ScanParameterName);
            patterns = { ...
                ['(?m)^\s*Current target:\s*' keyPattern '\s*=\s*(' numberPattern ')'], ...
                ['(?m)^\s*' keyPattern '\s*:\s*' numberPattern '\s*->\s*(' numberPattern ')'], ...
                ['(?m)^\s*' keyPattern '\s*=\s*(' numberPattern ')'], ...
                ['(?m)^\s*Failed\s+' keyPattern '\s*=\s*(' numberPattern ')']};

            for patternIdx = 1:numel(patterns)
                token = regexp(messageText, patterns{patternIdx}, 'tokens', 'once');
                if isempty(token)
                    continue;
                end
                candidateValue = str2double(token{1});
                if isfinite(candidateValue)
                    obj.ScanParameterValue = candidateValue;
                    return;
                end
            end
        end

        function statusText = scanStatusText(obj, message)
            messageText = char(string(message));
            messageText = regexprep(messageText, '^2D Scan(?:\r\n|\n|\r)?', '', 'once');
            if isfinite(obj.ScanParameterValue)
                parameterText = sprintf('Scanning Parameter: %s = %.12g', ...
                    obj.ScanParameterName, obj.ScanParameterValue);
            else
                parameterText = sprintf('Scanning Parameter: %s', ...
                    SLIP_ContinuationMonitor_Quad.TextOrDefault(obj.ScanParameterName, '<pending>'));
            end

            if isempty(strtrim(messageText))
                statusText = sprintf('2D Scan\n%s', parameterText);
            else
                statusText = sprintf('2D Scan\n%s\n%s', parameterText, messageText);
            end
        end

        function layout1D(obj)
            if ~(isgraphics(obj.UI.Action1D) && isgraphics(obj.UI.ActionContent1D))
                return;
            end

            if isprop(obj.UI.Action1D, 'InnerPosition')
                panelPosition = obj.UI.Action1D.InnerPosition;
            else
                panelPosition = obj.UI.Action1D.Position;
            end
            if panelPosition(3) <= 1 || panelPosition(4) <= 1
                return;
            end

            contentWidth = max(1, panelPosition(3) - 4);
            contentHeight = max(obj.MinHeight.Action1D, panelPosition(4) + 1);
            obj.UI.ActionContent1D.Position = [1, 1, contentWidth, contentHeight];
        end

        function layoutPara(obj)
            if ~(isgraphics(obj.UI.ActionPara) && isgraphics(obj.UI.ActionContentPara))
                return;
            end

            if isprop(obj.UI.ActionPara, 'InnerPosition')
                panelPosition = obj.UI.ActionPara.InnerPosition;
            else
                panelPosition = obj.UI.ActionPara.Position;
            end
            if panelPosition(3) <= 1 || panelPosition(4) <= 1
                return;
            end

            contentWidth = max(1, panelPosition(3) - 4);
            contentHeight = max(obj.MinHeight.ActionPara, panelPosition(4) + 1);
            obj.UI.ActionContentPara.Position = [1, 1, contentWidth, contentHeight];
        end

        function layout2D(obj)
            if ~(isgraphics(obj.UI.Action2D) && isgraphics(obj.UI.ActionContent2D))
                return;
            end

            if isprop(obj.UI.Action2D, 'InnerPosition')
                panelPosition = obj.UI.Action2D.InnerPosition;
            else
                panelPosition = obj.UI.Action2D.Position;
            end
            if panelPosition(3) <= 1 || panelPosition(4) <= 1
                return;
            end

            contentWidth = max(1, panelPosition(3) - 4);
            contentHeight = max(obj.MinHeight.Action2D, panelPosition(4) + 1);
            obj.UI.ActionContent2D.Position = [1, 1, contentWidth, contentHeight];
        end
    end

    methods (Static)
        function secondSeed = EmptySecondSeed()
            secondSeed = struct('datasetName', '', ...
                'sourceMode', '', ...
                'index', [], ...
                'percent', [], ...
                'X1', [], ...
                'X2', [], ...
                'Para', [], ...
                'radius', [], ...
                'residualNorm', [], ...
                'distance', [], ...
                'distanceError', [], ...
                'seed1GaitType', '', ...
                'seed1GaitAbbr', '', ...
                'gaitType', '', ...
                'gaitAbbr', '', ...
                'exitflag', [], ...
                'solverOutput', struct(), ...
                'solverAttempt', '', ...
                'seed1Handle', gobjects(0), ...
                'seed2Handle', gobjects(0), ...
                'seed1TextHandle', gobjects(0), ...
                'seed2TextHandle', gobjects(0));
        end

        function SaveResult(resultFile, branchResults, flags, continuationInfo, seedPair, radiusValue, numericalOptions)
            seedInformation = seedPair;
            if isfield(seedInformation, 'results')
                seedInformation = rmfield(seedInformation, 'results');
            end
            savedSolution = struct();
            savedSolution.results = branchResults;
            savedSolution.flags = flags;
            savedSolution.info = continuationInfo;
            savedSolution.seed_information = seedInformation;
            savedSolution.radius = radiusValue;
            savedSolution.numerical_options = numericalOptions;
            savedSolution.saved_at = datetime('now');
            save(resultFile, '-struct', 'savedSolution');
        end
    end

    methods (Static, Access = private)
        function [baseName, message] = TypedBaseName(rawName, fallbackName)
            % a typed file name: no folder, '.mat' optional; a value typed
            % with a decimal point is written as in BranchFileName (2.5 -> 2p5)
            baseName = '';
            message = '';
            rawName = strtrim(char(string(rawName)));
            if any(rawName == '/' | rawName == '\')
                message = 'Enter a filename only. The selected Data Info folder is used automatically.';
                return;
            end
            rawName = regexprep(rawName, '\.mat$', '', 'ignorecase');
            if isempty(rawName)
                message = 'Enter a name for the solution file.';
                return;
            end
            baseName = SLIP_GUIStyle_Quad.SafeFilename(rawName, fallbackName);
        end

        function name = AutomaticName()
            % marker for "name the result after the branch found"
            name = '<automatic>';
        end

        function idx = PercentageToIndex(percentValue, pointCount)
            if pointCount < 1
                idx = [];
                return;
            end
            idx = round(pointCount * max(0, min(100, percentValue)) / 100);
            idx = max(1, min(pointCount, idx));
        end

        function textOut = IndexText(indexValue)
            if isempty(indexValue) || ~isfinite(indexValue)
                textOut = 'n/a';
            else
                textOut = sprintf('%d', round(indexValue));
            end
        end

        function gaitText = GaitText(seedStruct)
            if ~isempty(seedStruct.gaitAbbr) && ~strcmpi(seedStruct.gaitAbbr, 'n/a')
                gaitText = char(string(seedStruct.gaitAbbr));
            elseif ~isempty(seedStruct.gaitType)
                gaitText = char(string(seedStruct.gaitType));
            else
                gaitText = 'n/a';
            end
        end

        function stop = RunOutputFcn(outputFcn, X, optimValues, solverState)
            stop = false;
            if isempty(outputFcn)
                return;
            end
            try
                if isa(outputFcn, 'function_handle')
                    callbackStop = outputFcn(X, optimValues, solverState);
                    if ~isempty(callbackStop)
                        stop = any(logical(callbackStop(:)));
                    end
                elseif iscell(outputFcn)
                    for callbackIdx = 1:numel(outputFcn)
                        if isa(outputFcn{callbackIdx}, 'function_handle')
                            callbackStop = outputFcn{callbackIdx}(X, optimValues, solverState);
                            if ~isempty(callbackStop)
                                stop = stop || any(logical(callbackStop(:)));
                            end
                        end
                    end
                end
            catch ME
                warning('SLIP_Quadruped_GUI:OutputCallbackError', ...
                    'Existing fsolve output callback failed: %s', ME.message);
            end
        end

        function textValue = SectionSummary(continuationInfo)
            textValue = 'not tracked';
            if ~isstruct(continuationInfo) || ~isfield(continuationInfo, 'section_chart_changes')
                return;
            end
            textValue = sprintf('%d chart change(s)', numel(continuationInfo.section_chart_changes));
            if isfield(continuationInfo, 'canonicalized') && continuationInfo.canonicalized
                textValue = [textValue ', saved at canonical apex'];
            end
        end

        function values = ParseScanValues(rawText)
            if iscell(rawText)
                rawText = strjoin(rawText, ' ');
            end
            cleaned = regexprep(rawText, '[\[\],;]', ' ');
            values = sscanf(cleaned, '%f').';
        end

        function source = ScanSource(seedPair, sourceFolder)
            source = struct( ...
                'Name', seedPair.datasetName, ...
                'X1', seedPair.X1(:), ...
                'X2', seedPair.X2(:), ...
                'Para', seedPair.Para(:), ...
                'SeedIndices', seedPair.indices);
            if isfield(seedPair, 'results') && ~isempty(seedPair.results)
                source.Results = seedPair.results;
            end

            sourceFile = fullfile(sourceFolder, seedPair.datasetName);
            if isfile(sourceFile)
                source.BranchFile = sourceFile;
            end
        end

        function summary = ScanFailures(failures)
            if isempty(failures)
                summary = 'none';
                return;
            end

            parts = cell(1, numel(failures));
            for failureIdx = 1:numel(failures)
                parts{failureIdx} = sprintf('%.12g: %s', ...
                    failures(failureIdx).target, failures(failureIdx).message);
            end
            summary = strjoin(parts, ' | ');
        end
    end
end
