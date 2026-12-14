function varargout = SLIP_Quadruped_GUI(varargin)
%SLIP_QUADRUPED_GUI Branch explorer for the quadruped SLIP model.
%   SLIP_Quadruped_GUI opens the GUI.
%   [FIG, API] = SLIP_Quadruped_GUI('Visible', 'off') also returns the
%   figure and a struct of function handles that drive it without clicks
%   (for scripted checks): LoadDataset(folder, name),
%   SelectDataset(name), SelectIndex(k), ClearCurrentSolution(),
%   DeleteSelectedDataset(), Play(), Pause(), Reset(), GetState(),
%   AnalyzeBranch(), StopFloquet(), RefineRows(rows), SelectCritical(k),
%   FindRays(radius), ContinueRays(rows, steps, radius, baseName),
%   SetBranchStyle(name, style), GetBranchStyle(name).
    guiVisible = 'on';
    for iArgument = 1:2:numel(varargin)
        switch lower(char(string(varargin{iArgument})))
            case 'visible'
                guiVisible = char(string(varargin{iArgument + 1}));
            otherwise
                error('SLIP_Quadruped_GUI:UnknownOption', 'Unknown option ''%s''.', ...
                    char(string(varargin{iArgument})));
        end
    end
    if strcmp(guiVisible, 'on')
        clc
    end

    rootFolder = fileparts(mfilename('fullpath'));
    if ~isempty(rootFolder) && isfolder(rootFolder)
        addpath(genpath(rootFolder));
        % scratch folders (test inputs, job queue) stay off the path
        pathEntries = strsplit(path, pathsep);
        offPath = startsWith(pathEntries, rootFolder) & contains(pathEntries, [filesep '_scratch']);
        if any(offPath)
            rmpath(pathEntries{offPath});
        end
    end

    screenSize = get(groot, 'ScreenSize');
    screenWidth = screenSize(3);
    screenHeight = screenSize(4);

    figWidth = min(max(1120, 0.78 * screenWidth), 0.95 * screenWidth);
    figHeight = min(max(740, 0.82 * screenHeight), 0.92 * screenHeight);
    figPosX = max(1, screenWidth * 0.5 - figWidth * 0.5);
    figPosY = max(1, screenHeight * 0.5 - figHeight * 0.5);

    parameteroptions = {'$k_{leg}$', '$k_{swing}$', '$J_{pitch}$', '$l_{leg}$', '$\varphi_{neutral}$', '$l_{b}$', '$k_{r,leg}$'};
    parameterkeys = {'kl', 'ks', 'j', 'll', 'osa', 'lb', 'krl'};
    axisOptions = {'$\dot{q}_x$', '$q_y$', '$\dot{q}_y$', '$q_{pitch}$', ...
        '$\dot{q}_{pitch}$', '$q_{BL}$', '$\dot{q}_{BL}$', ...
        '$q_{FL}$', '$\dot{q}_{FL}$', '$q_{BR}$', '$\dot{q}_{BR}$', ...
        '$q_{FR}$', '$\dot{q}_{FR}$'};

    % shared state of the tabs (no globals: each GUI has its own)
    session = SLIP_Session_Quad(pwd, MakeEmptyCursorSelection());
    varyingParameterSortedValues = [];
    activeDataTip = gobjects(0);
    activeDataTipText = gobjects(0);
    continuationPreview = SLIP_ContinuationPreview_Quad();   % the Solve and Continuation previews (one picture)
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', ...
        'ScaleProblem', 'jacobian', ...
        'Display', 'iter', ...
        'MaxFunEvals', 50000, ...
        'MaxIter', 3000, ...
        'UseParallel', false, ...
        'TolFun', 1e-12, ...
        'TolX', 1e-12);
    % the Continuation, Solve and Info tabs: their state now, their widgets below
    continuationPanel = SLIP_ContinuationTab_Quad(ContinuationHost());
    solvePanel = SLIP_SolveTab_Quad(SolveHost());
    infoPanel = SLIP_InfoTab_Quad(InfoHost());
    statusLabelHandles = gobjects(0);
    statusScrollPanel = gobjects(0);
    statusContentPanel = gobjects(0);
    statusContentMinHeight = 120;
    sharedStatusLabel = gobjects(0);

    visualizationPanel = [];         % Visualization tab (SLIP_VisualizationTab_Quad)

    % one player along the selected branch drives the Oscillator Plot and Floquet tabs
    branchPlayer = SLIP_BranchPlayer_Quad(struct( ...
        'CountFcn', @() PlayerBranchCount(), ...
        'StartFcn', @() PlayerStarted(), ...
        'StepFcn', @(index) PlayerStep(index), ...
        'FrameFcn', @() PlayerFrame(), ...
        'StopFcn', @(completed, wasPlaying) PlayerStopped(completed, wasPlaying), ...
        'ErrorFcn', @(message) PlayerError(message)), struct('Name', 'Oscillator playback'));
    oscillatorPanel = [];            % Oscillator Plot tab (SLIP_OscillatorTab_Quad)

    floquetPanel = [];               % Floquet tab (SLIP_FloquetTab_Quad)

    fig = uifigure('Name', 'SLIP Quadruped GUI', ...
        'Visible', guiVisible, ...
        'Position', [figPosX, figPosY, figWidth, figHeight], ...
        'Scrollable', 'on', ...
        'AutoResizeChildren', 'off');
    fig.CloseRequestFcn = @(src, event) CloseMainGUI();

    mainContainer = uipanel(fig, ...
        'BorderType', 'none', ...
        'Position', GetFigureClientPosition());

    mainGrid = uigridlayout(mainContainer, [3, 2]);
    mainGrid.RowHeight = {'fit', '1x', 93};
    mainGrid.ColumnWidth = {'3.35x', '1.85x'};
    mainGrid.Padding = SLIP_GUIStyle_Quad.Padding.Window;
    mainGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;
    mainGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XXL;
    fig.SizeChangedFcn = @(src, event) FigureResized();
    if isprop(fig, 'WindowButtonDownFcn')
        fig.WindowButtonDownFcn = @(src, event) infoPanel.windowClicked();
    end
    if isprop(fig, 'WindowButtonMotionFcn')
        fig.WindowButtonMotionFcn = @(src, event) FigureWindowMoved();
    end

    dataInfoPanel = uipanel(mainGrid, 'Title', 'Data Info');
    dataInfoPanel.Layout.Row = 1;
    dataInfoPanel.Layout.Column = 1;
    dataInfoGrid = uigridlayout(dataInfoPanel, [2, 1]);
    dataInfoGrid.RowHeight = {'fit', 'fit'};
    dataInfoGrid.ColumnWidth = {'1x'};
    dataInfoGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    dataInfoGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;

    controlGrid = uigridlayout(dataInfoGrid, [1, 5]);
    controlGrid.Layout.Row = 1;
    controlGrid.Layout.Column = 1;
    controlGrid.RowHeight = {'fit'};
    controlGrid.ColumnWidth = {'1.45x', 'fit', 82, 82, 82};
    controlGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
    controlGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XL;

    parameterGrid = uigridlayout(dataInfoGrid, [1, 2]);
    parameterGrid.Layout.Row = 2;
    parameterGrid.Layout.Column = 1;
    parameterGrid.RowHeight = {'fit'};
    parameterGrid.ColumnWidth = {'1x', '1x'};
    parameterGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
    parameterGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XXL;

    datasetDropdown = uidropdown(controlGrid, 'Items', GetMatFiles());
    datasetDropdown.Layout.Row = 1;
    datasetDropdown.Layout.Column = 1;

    folderButton = uibutton(controlGrid, 'Text', 'Select Folder', ...
        'ButtonPushedFcn', @(src, event) SelectFolder());
    folderButton.Layout.Row = 1;
    folderButton.Layout.Column = 2;

    plotButton = uibutton(controlGrid, 'Text', 'Plot', ...
        'ButtonPushedFcn', @(src, event) PlotSelectedDataset());
    plotButton.Layout.Row = 1;
    plotButton.Layout.Column = 3;

    plotAllButton = uibutton(controlGrid, 'Text', 'Plot All', ...
        'ButtonPushedFcn', @(src, event) PlotAllDatasets());
    plotAllButton.Layout.Row = 1;
    plotAllButton.Layout.Column = 4;

    deleteAllButton = uibutton(controlGrid, 'Text', 'Delete All', ...
        'ButtonPushedFcn', @(src, event) DeleteAllDatasets());
    deleteAllButton.Layout.Row = 1;
    deleteAllButton.Layout.Column = 5;

    fixedParameterGrid = uigridlayout(parameterGrid, [1, 3]);
    fixedParameterGrid.Layout.Row = 1;
    fixedParameterGrid.Layout.Column = 1;
    fixedParameterGrid.RowHeight = {'fit'};
    fixedParameterGrid.ColumnWidth = {'fit', '1x', '1x'};
    fixedParameterGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
    fixedParameterGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

    fixedparameterLabel = uilabel(fixedParameterGrid, 'Text', 'Fixed Parameter:', 'Interpreter', 'latex');
    fixedparameterLabel.Layout.Row = 1;
    fixedparameterLabel.Layout.Column = 1;

    fixedparameterDropdown = uidropdown(fixedParameterGrid, ...
        'Items', {'<none>'}, ...
        'ValueChangedFcn', @(src, event) UpdateFixedParameterValues());
    fixedparameterDropdown.Layout.Row = 1;
    fixedparameterDropdown.Layout.Column = 2;

    fixedparametervalueDropdown = uidropdown(fixedParameterGrid, 'Items', {'<none>'});
    fixedparametervalueDropdown.Layout.Row = 1;
    fixedparametervalueDropdown.Layout.Column = 3;

    varyingParameterGrid = uigridlayout(parameterGrid, [1, 3]);
    varyingParameterGrid.Layout.Row = 1;
    varyingParameterGrid.Layout.Column = 2;
    varyingParameterGrid.RowHeight = {'fit'};
    varyingParameterGrid.ColumnWidth = {'fit', '1x', '1x'};
    varyingParameterGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
    varyingParameterGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

    varyingParameterLabel = uilabel(varyingParameterGrid, 'Text', 'Varying Parameter:', 'Interpreter', 'latex');
    varyingParameterLabel.Layout.Row = 1;
    varyingParameterLabel.Layout.Column = 1;

    varyingparameterDropdown = uidropdown(varyingParameterGrid, ...
        'Items', {'<none>'}, ...
        'ValueChangedFcn', @(src, event) UpdateParameterValues());
    varyingparameterDropdown.Layout.Row = 1;
    varyingparameterDropdown.Layout.Column = 2;

    varyingparameterValuesDropdown = uidropdown(varyingParameterGrid, ...
        'Items', {'<none>'}, ...
        'ValueChangedFcn', @(src, event) SelectDatasetFromParameter());
    varyingparameterValuesDropdown.Layout.Row = 1;
    varyingparameterValuesDropdown.Layout.Column = 3;

    plottingPanel = uipanel(mainGrid, 'Title', 'Plotting');
    plottingPanel.Layout.Row = 2;
    plottingPanel.Layout.Column = 1;
    plottingGrid = uigridlayout(plottingPanel, [1, 1]);
    plottingGrid.RowHeight = {'1x'};
    plottingGrid.ColumnWidth = {'1x'};
    plottingGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;

    plotTabs = uitabgroup(plottingGrid);
    plotTabs.Layout.Row = 1;
    plotTabs.Layout.Column = 1;
    statePlotTab = uitab(plotTabs, 'Title', 'State Plot');
    hildebrandPlotTab = uitab(plotTabs, 'Title', 'Hildebrand Plot'); %#ok<NASGU>

    statePlotGrid = uigridlayout(statePlotTab, [3, 3]);
    statePlotGrid.RowHeight = {'1x', 'fit', 'fit'};
    statePlotGrid.ColumnWidth = {'1x', '1x', '1x'};
    statePlotGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    statePlotGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
    statePlotGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

    ax = uiaxes(statePlotGrid);
    ax.Layout.Row = 1;
    ax.Layout.Column = [1 3];
    statePlot = SLIP_StatePlot_Quad(ax, struct( ...
        'LineClickFcn', @(src, event) BranchLineClicked(src, event)));
    statePlotControls = SLIP_StatePlotPanel_Quad(statePlot, struct( ...
        'AxisChangedFcn', @() UpdateAxisData(), ...
        'StatusFcn', @(message) SetStatus(message)));
    statePlotControls.buildAxisSelection(statePlotGrid);

    statusPanel = uipanel(mainGrid, 'Title', 'Status');
    statusPanel.Layout.Row = 3;
    statusPanel.Layout.Column = 1;
    statusGrid = uigridlayout(statusPanel, [1, 1]);
    statusGrid.RowHeight = {'1x'};
    statusGrid.ColumnWidth = {'1x'};
    statusGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;

    statusScrollPanel = uipanel(statusGrid, ...
        'BorderType', 'none', ...
        'Scrollable', 'on');
    statusScrollPanel.Layout.Row = 1;
    statusScrollPanel.Layout.Column = 1;
    statusContentPanel = uipanel(statusScrollPanel, ...
        'BorderType', 'none', ...
        'Position', [1, 1, 200, statusContentMinHeight]);
    statusContentGrid = uigridlayout(statusContentPanel, [1, 1]);
    statusContentGrid.RowHeight = {'1x'};
    statusContentGrid.ColumnWidth = {'1x'};
    statusContentGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;

    sharedStatusLabel = uilabel(statusContentGrid, 'Text', 'Ready.', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');
    sharedStatusLabel.Layout.Row = 1;
    sharedStatusLabel.Layout.Column = 1;
    statusLabelHandles(end + 1) = sharedStatusLabel;

    sidebarTabs = uitabgroup(mainGrid);
    sidebarTabs.Layout.Row = [1 3];
    sidebarTabs.Layout.Column = 2;

    infoTab = uitab(sidebarTabs, 'Title', 'Info');
    visualizationTab = uitab(sidebarTabs, 'Title', 'Visualization');
    seedTab = uitab(sidebarTabs, 'Title', 'Solve');
    continuationRootTab = uitab(sidebarTabs, 'Title', 'Continuation');
    floquetTab = uitab(sidebarTabs, 'Title', 'Floquet');
    oscillatorTab = uitab(sidebarTabs, 'Title', 'Oscillator Plot');

    oscillatorPanel = SLIP_OscillatorTab_Quad(oscillatorTab, struct( ...
        'IndexFcn', @(value) OscillatorIndexChanged(value), ...
        'SpeedFcn', @(value) SetPlayerSpeed(value), ...
        'PlayFcn', @() StartOscillatorPlayback(), ...
        'PauseFcn', @() StopOscillatorPlayback(false), ...
        'ResetFcn', @() ResetPlayer()), struct('Speed', branchPlayer.Speed));
    ClearOscillatorState();

    % Floquet tab: Spectrum | Bifurcations | Branch Switching (SLIP_FloquetTab_Quad)
    floquetPanel = SLIP_FloquetTab_Quad(floquetTab, FloquetHost(), branchPlayer.Speed);

    visualizationPanel = SLIP_VisualizationTab_Quad(visualizationTab, struct( ...
        'Figure', fig, 'DataFolder', @() CurrentDataFolder()));

    sidebarTabs.SelectionChangedFcn = @(src, event) RefreshContinuationActionLayout();

    infoPanel.build(infoTab, fig, ax, statePlot, statePlotControls);

    solvePanel.build(seedTab, fig, ax);

    continuationPanel.build(continuationRootTab, fig, ax);

    addlistener(ax, 'MarkedClean', @(src, event) SyncInfoPanelFromAxes());

    ApplyLatexDropdownStyle(fixedparameterDropdown);
    ApplyLatexDropdownStyle(fixedparametervalueDropdown);
    ApplyLatexDropdownStyle(varyingparameterDropdown);
    ApplyLatexDropdownStyle(varyingparameterValuesDropdown);
    ApplyLatexDropdownStyle(statePlotControls.UI.XDropdown);
    ApplyLatexDropdownStyle(statePlotControls.UI.YDropdown);
    ApplyLatexDropdownStyle(statePlotControls.UI.ZDropdown);
    ApplyLatexDropdownStyle(continuationPanel.UI.ParameterDropdown);
    ApplyLatexDropdownStyle(continuationPanel.UI.ScanParameterDropdown);

    drawnow;
    UpdateStatusSectionLayout();
    solvePanel.layout();
    infoPanel.layout();
    continuationPanel.layout();
    UpdateSolutionVisualizationLayout();

    session.ParameterValues = GetParameterValues();
    SetDefaultVaryingParameter();
    solvePanel.updateSolverOptions();
    solvePanel.updateSourceControls();
    continuationPanel.updateSeedSourceControls();
    solvePanel.refresh();
    continuationPanel.updateParameterLabels();
    UpdateAxisData();
    UpdateAxisLimits();
    UpdateAspectRatioInputs();

    if nargout > 0
        varargout{1} = fig;
    end
    if nargout > 1
        varargout{2} = struct( ...
            'LoadDataset', @(folder, name) ApiLoadDataset(folder, name), ...
            'SetBranchStyle', @(name, style) infoPanel.applyLineStyle(name, style), ...
            'GetBranchStyle', @(name) statePlot.getStyle(name), ...
            'SelectDataset', @(name) ActivateDatasetSelection(name), ...
            'SelectIndex', @(index) SelectOscillatorSolution(index), ...
            'ClearCurrentSolution', @() ClearCurrentSolutionInfo(), ...
            'DeleteSelectedDataset', @() DeleteSelectedDataset(), ...
            'Play', @() StartOscillatorPlayback(), ...
            'Pause', @() StopOscillatorPlayback(false), ...
            'Reset', @() ResetPlayer(), ...
            'GetState', @() ApiState(), ...
            'AnalyzeBranch', @() floquetPanel.analyze(), ...
            'StopFloquet', @() floquetPanel.requestStop(), ...
            'RefineRows', @(rows) floquetPanel.refine(rows), ...
            'SelectCritical', @(k) floquetPanel.selectCritical(k), ...
            'FindRays', @(radius) floquetPanel.findRays(radius), ...
            'ContinueRays', @(rows, steps, radius, baseName) ...
                floquetPanel.continueRays(rows, steps, radius, baseName), ...
            'SetContactPreset', @(preset) continuationPanel.contactPresetChanged(preset), ...
            'SetContactRule', @(field, value) continuationPanel.contactRuleChanged(field, value), ...
            'ContinuationOptions', @(titleText) continuationPanel.options(titleText, ''));
    end

    function ApplyLatexDropdownStyle(dropdownHandle)
        try
            addStyle(dropdownHandle, uistyle('Interpreter', 'latex'));
        catch
            try
                addStyle(dropdownHandle, uistyle('Interpreter', 'tex'));
            catch
            end
        end
    end

    function BuildPreviewSection(parentGrid, rowIndex)
        % a Continuation Preview panel; all previews show one picture and
        % all status lines one status (SetStatus)
        previewMonitor = SLIP_ContinuationMonitor_Quad(parentGrid, rowIndex, struct( ...
            'StatusHeight', SLIP_GUIStyle_Quad.Size.StatusRow, 'Preview', continuationPreview));
        statusLabelHandles(end + 1) = previewMonitor.StatusLabel;
    end

    function ResetAllPreviewAxes(titleText)
        if nargin < 1
            titleText = 'Orbit Preview';
        end
        continuationPreview.reset(titleText);
    end

    function cursor = MakeEmptyCursorSelection()
        cursor = struct('datasetName', '', 'results', [], 'index', [], ...
            'position', [], 'handle', [], 'X', [], 'Para', []);
    end

    function idx = ParameterDisplayToIndex(displayValue)
        idx = find(strcmp(parameteroptions, displayValue), 1);
        if isempty(idx)
            idx = [];
        end
    end

    function key = ParameterDisplayToKey(displayValue)
        idx = ParameterDisplayToIndex(displayValue);
        if isempty(idx)
            key = 'param';
        else
            key = parameterkeys{idx};
        end
    end

    function [xIndex, yIndex, zIndex] = GetAxisIndices()
        index = statePlot.AxisIndex;
        xIndex = index(1);
        yIndex = index(2);
        zIndex = index(3);
    end

    function files = GetMatFiles()
        matFiles = dir(fullfile(session.DataFolder, '*.mat'));
        validFiles = {};
        for i = 1:numel(matFiles)
            try
                data = load(fullfile(session.DataFolder, matFiles(i).name), 'results');
                if isfield(data, 'results')
                    validFiles{end + 1} = matFiles(i).name; %#ok<AGROW>
                end
            catch
            end
        end
        if isempty(validFiles)
            files = {'<none>'};
        else
            files = validFiles;
        end
    end

    function SelectFolder()
        folder = uigetdir(session.DataFolder);
        BringGUIToFront();
        if isequal(folder, 0)
            return;
        end
        SetDataFolder(folder);
    end

    function SetDataFolder(folder)
        session.DataFolder = char(string(folder));
        datasetDropdown.Items = GetMatFiles();
        if isempty(datasetDropdown.Items)
            datasetDropdown.Items = {'<none>'};
        end
        if ~any(strcmp(datasetDropdown.Items, datasetDropdown.Value))
            datasetDropdown.Value = datasetDropdown.Items{1};
        end
        session.ParameterValues = GetParameterValues();
        SetDefaultVaryingParameter();
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SetStatus(['Current folder: ' session.DataFolder]);
    end

    function BringGUIToFront()
        if ~isgraphics(fig)
            return;
        end

        try
            if isprop(fig, 'WindowState') && strcmpi(fig.WindowState, 'minimized')
                fig.WindowState = 'normal';
            end
        catch
        end

        % Toggling visibility restores focus for uifigure after native file dialogs.
        try
            fig.Visible = 'off';
            drawnow;
            fig.Visible = 'on';
            drawnow;
            return;
        catch
        end

        try
            figure(fig);
        catch
        end
    end

    function PlotSelectedDataset()
        PlotDatasetByName(datasetDropdown.Value);
    end

    function PlotAllDatasets()
        items = datasetDropdown.Items;
        if isempty(items) || any(strcmp(items, '<none>'))
            return;
        end
        for i = 1:numel(items)
            PlotDatasetByName(items{i});
        end
    end

    function plotted = PlotDatasetByName(filename, folder)
        % FOLDER: where the file is (default the Data Info folder; results
        % saved in its _Continuation, _Rays, ... subfolders pass theirs)
        if nargin < 2 || isempty(folder)
            folder = session.DataFolder;
        end
        plotted = false;
        if ~isgraphics(fig) || ~isgraphics(ax)
            return;
        end
        if isempty(filename) || strcmp(filename, '<none>')
            return;
        end

        existingIdx = FindPlottedDatasetByName(filename);
        if ~isempty(existingIdx)
            ActivateDatasetSelection(filename);
            plotted = true;
            return;
        end

        dataPath = fullfile(folder, filename);
        if ~isfile(dataPath)
            uialert(fig, ['Cannot find file: ' filename], 'Missing File');
            return;
        end

        data = load(dataPath, 'results');
        if ~isfield(data, 'results')
            uialert(fig, 'Selected file does not contain "results".', 'Error');
            return;
        end

        branchResults = data.results;
        plotHandle = PlotBranchInGUI(branchResults, false);
        statePlot.Branches{end + 1} = struct('filename', filename, 'results', branchResults, ...
            'handle', plotHandle, 'origin', 'file', 'folder', folder); %#ok<AGROW>
        statePlot.restoreStyle(filename);

        infoPanel.refreshList();
        ActivateDatasetSelection(filename);
        UpdateAxisData();
        UpdateAxisLimits();
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SetStatus(['Plotted dataset: ' filename]);
        plotted = true;
    end

    function idx = FindPlottedDatasetByName(name)
        idx = statePlot.find(name);
    end

    function idx = FindPlottedDatasetByHandle(handle)
        idx = statePlot.findHandle(handle);
    end

    function ApplyDatasetSelection(datasetName)
        if isempty(datasetName) || strcmp(datasetName, '<None>')
            statePlot.select([]);
            infoPanel.UI.DatasetList.Value = '<None>';
            SyncVaryingValueDropdown([]);
            SyncOscillatorFromMainSelection();
            return;
        end

        statePlot.select(datasetName);
        if any(strcmp(infoPanel.UI.DatasetList.Items, datasetName))
            infoPanel.UI.DatasetList.Value = datasetName;
        end
        datasetIdx = statePlot.find(datasetName);
        if ~isempty(datasetIdx) && isgraphics(statePlot.Branches{datasetIdx}.handle)
            SyncVaryingValueDropdown(statePlot.Branches{datasetIdx}.results);
        end
        SyncOscillatorFromMainSelection();
    end

    function RefreshCursorInfoDisplay()
        infoPanel.refreshSolutionInfo();
        solvePanel.refreshSummary();
    end

    function SetSelectedSolutionStatus()
        if isempty(session.CurrentSolution.results)
            SetStatus('Selected solution: <none>');
            return;
        end
        SetStatus(sprintf('Selected solution:\nDataset: %s\nIndex: %d', ...
            session.CurrentSolution.datasetName, session.CurrentSolution.index));
    end

    function selection = BuildCursorSelection(datasetName, datasetResults, index, pos, srcHandle)
        selection = struct('datasetName', datasetName, ...
            'results', datasetResults, ...
            'index', index, ...
            'position', pos, ...
            'handle', srcHandle, ...
            'X', datasetResults(1:22, index), ...
            'Para', DatasetParameterAtIndex(datasetResults, index));
    end

    function [selection, found] = ResolveNearestCursorSelection(point, preferredHandle)
        if nargin < 2
            preferredHandle = [];
        end

        selection = MakeEmptyCursorSelection();
        found = false;
        [best, nearestIndex, position] = statePlot.nearest(point, preferredHandle);
        if ~isempty(best)
            branch = statePlot.Branches{best};
            selection = BuildCursorSelection(branch.filename, branch.results, nearestIndex, ...
                position, branch.handle);
            found = true;
        end
    end

    function tf = IsAxesRelatedObject(graphicsObj)
        tf = false;
        if isempty(graphicsObj) || ~isgraphics(graphicsObj)
            return;
        end

        if isequal(graphicsObj, ax)
            tf = true;
            return;
        end

        try
            parentAxes = ancestor(graphicsObj, 'axes');
            tf = isequal(parentAxes, ax);
        catch
            tf = false;
        end
    end

    function [pointerPoint, ok] = GetPointerLocationInFigure()
        ok = false;
        pointerPoint = [NaN, NaN];
        if ~isgraphics(fig)
            return;
        end

        if isprop(fig, 'CurrentPoint')
            try
                figPoint = fig.CurrentPoint;
                pointerPoint = figPoint(1, 1:2);
                ok = all(isfinite(pointerPoint));
            catch
                ok = false;
            end
        end

        if ok
            return;
        end

        try
            pointerLocation = get(groot, 'PointerLocation');
            pointerPoint = pointerLocation(1, 1:2) - fig.Position(1, 1:2);
            ok = all(isfinite(pointerPoint));
        catch
            ok = false;
        end
    end

    function tf = IsPointerInsideAxes()
        if ~isgraphics(fig) || ~isgraphics(ax)
            tf = false;
            return;
        end

        [pointerPoint, ok] = GetPointerLocationInFigure();
        if ~ok
            tf = false;
            return;
        end

        try
            axPosition = getpixelposition(ax, true);
        catch
            tf = false;
            return;
        end
        tf = pointerPoint(1) >= axPosition(1) && pointerPoint(1) <= axPosition(1) + axPosition(3) && ...
            pointerPoint(2) >= axPosition(2) && pointerPoint(2) <= axPosition(2) + axPosition(4);
    end

    function ClearCursorSelection()
        if branchPlayer.Playing
            StopOscillatorPlayback(false);   % the player follows the current solution
        end
        ClearActiveDataTip();
        session.CurrentSolution = MakeEmptyCursorSelection();
        ClearSolutionVisualization();
        RefreshCursorInfoDisplay();
        SetSelectedSolutionStatus();
        SyncOscillatorFromMainSelection();
    end

    function ClearHoverSelection()
        session.HoverSolution = MakeEmptyCursorSelection();
        RefreshCursorInfoDisplay();
    end

    function ClearCurrentSolutionInfo()
        hadCurrentSolution = ~isempty(session.CurrentSolution.results) || ...
            SLIP_GUIStyle_Quad.HasGraphics(activeDataTip) || SLIP_GUIStyle_Quad.HasGraphics(activeDataTipText);
        ClearCursorSelection();
        if strcmp(continuationPanel.SeedSourceMode, 'Cursor')
            continuationPanel.clearSecondSeed(false);
        end
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SyncOscillatorFromMainSelection();
        if hadCurrentSolution
            SetStatus('Cleared current solution info and marker.');
        else
            SetStatus('No current solution to clear.');
        end
    end

    function ClearDatasetSelection()
        ApplyDatasetSelection('<None>');
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SyncOscillatorFromMainSelection();
    end

    function ActivateDatasetSelection(datasetName)
        ApplyDatasetSelection(datasetName);
        if strcmp(solvePanel.SourceMode, 'Index input')
            solvePanel.applyManualIndex(false, false);
            SyncOscillatorFromMainSelection();    % the player follows the new current solution
        end
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
    end

    function ClearActiveDataTip()
        if ~isempty(activeDataTip) && isvalid(activeDataTip)
            delete(activeDataTip);
        end
        if SLIP_GUIStyle_Quad.HasGraphics(activeDataTipText)
            delete(activeDataTipText);
        end
        if isgraphics(fig)
            figureDataTips = findall(fig, 'Type', 'datatip');
            if ~isempty(figureDataTips)
                delete(figureDataTips);
            end
        end
        activeDataTip = gobjects(0);
        activeDataTipText = gobjects(0);
    end

    function ShowBranchDataTip(srcHandle, dataIndex)
        ClearActiveDataTip();
        if nargin < 2 || isempty(dataIndex) || isempty(session.CurrentSolution.results)
            return;
        end

        RefreshSelectedSolutionVisualization();
    end

    function RefreshSelectedSolutionVisualization()
        if ~isgraphics(ax)
            return;
        end
        if isempty(session.CurrentSolution.results)
            ClearActiveDataTip();
            ClearSolutionVisualization();
            return;
        end

        InitializeSolutionVisualization();

        [xCoord, yCoord, zCoord] = GetSolutionCoordinates(session.CurrentSolution.X);
        xOffset = 0.02 * max(diff(ax.XLim), eps);
        yOffset = 0.02 * max(diff(ax.YLim), eps);
        zOffset = 0.02 * max(diff(ax.ZLim), eps);

        if SLIP_GUIStyle_Quad.HasGraphics(activeDataTip)
            activeDataTip.XData = xCoord;
            activeDataTip.YData = yCoord;
            activeDataTip.ZData = zCoord;
        else
            activeDataTip = plot3(ax, xCoord, yCoord, zCoord, 'o', ...
                'LineStyle', 'none', 'MarkerSize', 10, ...
                'MarkerFaceColor', SLIP_GUIStyle_Quad.Color.Marker, 'MarkerEdgeColor', SLIP_GUIStyle_Quad.Color.Marker, ...
                'LineWidth', 1.2, 'HitTest', 'off');
        end

        if SLIP_GUIStyle_Quad.HasGraphics(activeDataTipText)
            activeDataTipText.Position = [xCoord + xOffset, yCoord + yOffset, zCoord + zOffset];
            activeDataTipText.String = ' Current Solution';
        else
            activeDataTipText = text(ax, xCoord + xOffset, yCoord + yOffset, zCoord + zOffset, ' Current Solution', ...
                'Interpreter', 'none', 'Color', SLIP_GUIStyle_Quad.Color.Marker, ...
                'BackgroundColor', SLIP_GUIStyle_Quad.Color.LabelBackground, 'Margin', 1, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
                'HitTest', 'off');
        end
    end

    function FigureWindowMoved()
        if ~isgraphics(fig) || ~isgraphics(ax)
            return;
        end
        currentObject = [];
        if isprop(fig, 'CurrentObject')
            currentObject = fig.CurrentObject;
        end

        hoverAxes = IsPointerInsideAxes() || IsAxesRelatedObject(currentObject);
        if ~hoverAxes || isempty(statePlot.Branches)
            if ~isempty(session.HoverSolution.results)
                ClearHoverSelection();
            end
            return;
        end

        preferredHandle = [];
        hoveredDatasetIdx = FindPlottedDatasetByHandle(currentObject);
        if ~isempty(hoveredDatasetIdx)
            preferredHandle = currentObject;
        end

        point = ax.CurrentPoint;
        [nearestSelection, found] = ResolveNearestCursorSelection(point(1, 1:3), preferredHandle);
        if ~found
            if ~isempty(session.HoverSolution.results)
                ClearHoverSelection();
            end
            return;
        end

        sameHover = ~isempty(session.HoverSolution.results) && strcmp(session.HoverSolution.datasetName, nearestSelection.datasetName) && ...
            session.HoverSolution.index == nearestSelection.index;
        session.HoverSolution = nearestSelection;
        if ~sameHover
            RefreshCursorInfoDisplay();
        end
    end

    function BranchLineClicked(src, event)
        if isprop(event, 'IntersectionPoint')
            point = event.IntersectionPoint;
        else
            currentPoint = ax.CurrentPoint;
            point = currentPoint(1, 1:3);
        end

        [nearestSelection, found] = ResolveNearestCursorSelection(point, src);
        if ~found
            return;
        end

        ActivateDatasetSelection(nearestSelection.datasetName);
        session.CurrentSolution = nearestSelection;
        solvePanel.ManualIndex = nearestSelection.index;
        ShowBranchDataTip(nearestSelection.handle, nearestSelection.index);
        session.HoverSolution = MakeEmptyCursorSelection();
        RefreshCursorInfoDisplay();
        SetSelectedSolutionStatus();
        solvePanel.refresh();
        if strcmp(continuationPanel.SeedSourceMode, 'Cursor')
            continuationPanel.clearSecondSeed(false);
        end
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SyncOscillatorFromMainSelection();
    end

    function DeleteAllDatasets()
        statePlot.clearBranches();
        session.CurrentSolution = MakeEmptyCursorSelection();
        session.HoverSolution = MakeEmptyCursorSelection();
        ClearActiveDataTip();
        ClearSolutionVisualization();
        RefreshCursorInfoDisplay();

        continuationPanel.clearSecondSeed(false);
        solvePanel.NoiseState = SLIP_SolveTab_Quad.EmptyNoiseState();
        solvePanel.removePredicted();
        solvePanel.clearSolved();

        ResetAllPreviewAxes('Orbit Preview');
        infoPanel.refreshList();
        SyncOscillatorFromMainSelection();
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SetStatus('Cleared all plotted branches and temporary continuation content.');
    end

    function DeleteSelectedDataset()
        selectedDataset = statePlot.Selected;
        if strcmp(selectedDataset, '<None>') || isempty(selectedDataset)
            return;
        end

        datasetIdx = FindPlottedDatasetByName(selectedDataset);
        if isempty(datasetIdx)
            return;
        end

        statePlot.removeBranch(datasetIdx);
        statePlot.Selected = [];

        if strcmp(session.CurrentSolution.datasetName, selectedDataset)
            ClearCursorSelection();
        end
        if strcmp(session.HoverSolution.datasetName, selectedDataset)
            session.HoverSolution = MakeEmptyCursorSelection();
        end
        if strcmp(solvePanel.Predicted.datasetName, selectedDataset)
            solvePanel.removePredicted();
        end
        if strcmp(solvePanel.Solved.datasetName, selectedDataset)
            solvePanel.clearSolved();
        end
        if strcmp(solvePanel.NoiseState.datasetName, selectedDataset)
            solvePanel.NoiseState = SLIP_SolveTab_Quad.EmptyNoiseState();
        end
        if strcmp(continuationPanel.SecondSeed.datasetName, selectedDataset)
            continuationPanel.clearSecondSeed(false);
        end
        RefreshCursorInfoDisplay();

        infoPanel.refreshList();
        SyncOscillatorFromMainSelection();
        SyncVaryingValueDropdown([]);
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
        SetStatus(['Deleted dataset: ' selectedDataset]);
    end

    function plotHandle = PlotBranchInGUI(branchResults, baselineFlag)
        [~, ~, color_plot] = Gait_Identification(branchResults);
        if baselineFlag
            color_plot = [0.5, 0.5, 0.5];
        end

        brightness = 1;
        selectedParamIndex = ParameterDisplayToIndex(varyingparameterDropdown.Value);
        if ~isempty(selectedParamIndex) && ~isempty(varyingParameterSortedValues)
            paramValue = branchResults(22 + selectedParamIndex, 1);
            [minDiff, brightnessIdx] = min(abs(varyingParameterSortedValues - paramValue));
            if ~isempty(brightnessIdx) && minDiff <= max(1e-8, 1e-6 * max(1, abs(paramValue))) ...
                    && numel(session.Brightness) >= brightnessIdx
                brightness = session.Brightness(brightnessIdx);
            end
        end

        adjustedColor = min(1, max(0, color_plot * brightness));
        plotHandle = statePlot.plotBranch(branchResults, adjustedColor, '-');
    end

    function [xCoord, yCoord, zCoord] = GetSolutionCoordinates(solutionVector)
        [xIndex, yIndex, zIndex] = GetAxisIndices();
        xCoord = solutionVector(xIndex);
        yCoord = solutionVector(yIndex);
        zCoord = solutionVector(zIndex);
    end

    function UpdateAxisData()
        statePlot.refresh();                   % branch lines and axis labels

        solvePanel.refreshSelectionMarker();
        solvePanel.refreshMarkers();
        continuationPanel.refreshSeedPair();
        RefreshSelectedSolutionVisualization();
        solvePanel.updatePredictionDistance();
        if ~isempty(floquetPanel)
            floquetPanel.refreshMarkers();      % critical orbits of the Floquet tab
        end
    end

    function SetDefaultVaryingParameter()
        if isempty(session.ParameterValues)
            varyingparameterDropdown.Items = {'<none>'};
            varyingparameterDropdown.Value = '<none>';
            varyingparameterValuesDropdown.Items = {'<none>'};
            varyingparameterValuesDropdown.Value = '<none>';
            PopulateNonVaryingDropdowns();
            continuationPanel.updateParameterLabels();
            return;
        end

        isVarying = false(1, size(session.ParameterValues, 1));
        for i = 1:size(session.ParameterValues, 1)
            isVarying(i) = any(abs(session.ParameterValues(i, :) - session.ParameterValues(i, 1)) > 1e-12);
        end

        varyingItems = parameteroptions(isVarying);
        if isempty(varyingItems)
            varyingparameterDropdown.Items = {'<none>'};
            varyingparameterDropdown.Value = '<none>';
            varyingparameterValuesDropdown.Items = {'<none>'};
            varyingparameterValuesDropdown.Value = '<none>';
            if isgraphics(session.Colorbar)
                delete(session.Colorbar);
            end
            session.Colorbar = [];
            varyingParameterSortedValues = [];
            session.Brightness = [];
        else
            previousValue = varyingparameterDropdown.Value;
            varyingparameterDropdown.Items = varyingItems;
            if any(strcmp(varyingItems, previousValue))
                varyingparameterDropdown.Value = previousValue;
            else
                varyingparameterDropdown.Value = varyingItems{1};
            end
            UpdateParameterValues();
        end

        PopulateNonVaryingDropdowns();
        continuationPanel.updateParameterLabels();
    end

    function localParameterValues = GetParameterValues()
        matFiles = dir(fullfile(session.DataFolder, '*.mat'));
        validParameterValues = [];
        for i = 1:numel(matFiles)
            try
                data = load(fullfile(session.DataFolder, matFiles(i).name), 'results');
                if isfield(data, 'results') && size(data.results, 1) >= 29
                    validParameterValues = [validParameterValues, data.results(23:29, 1)]; %#ok<AGROW>
                end
            catch
            end
        end
        if isempty(validParameterValues)
            localParameterValues = [];
        else
            localParameterValues = validParameterValues;
        end
    end

    function UpdateParameterValues()
        session.ParameterValues = GetParameterValues();
        selectedParamIndex = ParameterDisplayToIndex(varyingparameterDropdown.Value);
        if isempty(selectedParamIndex) || isempty(session.ParameterValues)
            varyingparameterValuesDropdown.Items = {'<none>'};
            varyingparameterValuesDropdown.Value = '<none>';
            varyingParameterSortedValues = [];
            session.Brightness = [];
            if isgraphics(session.Colorbar)
                delete(session.Colorbar);
            end
            session.Colorbar = [];
            PopulateNonVaryingDropdowns();
            continuationPanel.updateParameterLabels();
            return;
        end

        parameterRowValues = session.ParameterValues(selectedParamIndex, :);
        varyingParameterSortedValues = unique(sort(parameterRowValues));

        medianIdx = max(1, ceil(numel(varyingParameterSortedValues) / 2));
        medianValue = varyingParameterSortedValues(medianIdx);
        medianColor = [0 0.4470 0.7410];
        matFiles = dir(fullfile(session.DataFolder, '*.mat'));
        for i = 1:numel(matFiles)
            try
                data = load(fullfile(session.DataFolder, matFiles(i).name), 'results');
                if isfield(data, 'results') && abs(data.results(22 + selectedParamIndex, 1) - medianValue) <= max(1e-8, 1e-6 * max(1, abs(medianValue)))
                    [~, ~, medianColor, ~] = Gait_Identification(data.results);
                    break;
                end
            catch
            end
        end

        maxColor = max(medianColor);
        if maxColor <= 0
            maxColor = 1;
        end
        maxBrightness = 1 / maxColor;
        minBrightness = min(1, 1 / maxBrightness);
        if numel(varyingParameterSortedValues) == 1
            session.Brightness = 1;
        else
            session.Brightness = flip(linspace(minBrightness, maxBrightness, numel(varyingParameterSortedValues)));
        end

        varyingparameterValuesDropdown.Items = arrayfun(@(x) num2str(x), varyingParameterSortedValues, 'UniformOutput', false);
        varyingparameterValuesDropdown.Value = varyingparameterValuesDropdown.Items{1};

        customColormap = min(1, session.Brightness(:) * medianColor);
        if isempty(session.Colorbar) || ~isgraphics(session.Colorbar)
            session.Colorbar = colorbar(ax);
        end
        colormap(ax, customColormap);
        if numel(varyingParameterSortedValues) == 1
            caxis(ax, [varyingParameterSortedValues(1) - 0.5, varyingParameterSortedValues(1) + 0.5]);
        else
            caxis(ax, [min(varyingParameterSortedValues), max(varyingParameterSortedValues)]);
        end
        session.Colorbar.Label.String = varyingparameterDropdown.Value;
        session.Colorbar.Label.Interpreter = 'latex';
        session.Colorbar.Label.FontSize = 15;
        PositionColorbar();

        PopulateNonVaryingDropdowns();
        UpdateAxisData();
        continuationPanel.updateParameterLabels();
    end

    function PopulateNonVaryingDropdowns()
        if isempty(session.ParameterValues)
            nonVaryingParams = {};
        else
            isVarying = false(1, size(session.ParameterValues, 1));
            for i = 1:size(session.ParameterValues, 1)
                isVarying(i) = any(abs(session.ParameterValues(i, :) - session.ParameterValues(i, 1)) > 1e-12);
            end
            nonVaryingParams = parameteroptions(~isVarying);
        end
        if isempty(nonVaryingParams)
            fixedparameterDropdown.Items = {'<none>'};
            fixedparameterDropdown.Value = '<none>';
            fixedparametervalueDropdown.Items = {'<none>'};
            fixedparametervalueDropdown.Value = '<none>';
            return;
        end
        fixedparameterDropdown.Items = nonVaryingParams;
        if ~any(strcmp(nonVaryingParams, fixedparameterDropdown.Value))
            fixedparameterDropdown.Value = nonVaryingParams{1};
        end
        UpdateFixedParameterValues();
    end

    function UpdateFixedParameterValues()
        selectedParam = fixedparameterDropdown.Value;
        paramIdx = ParameterDisplayToIndex(selectedParam);
        if isempty(paramIdx) || isempty(session.ParameterValues)
            fixedparametervalueDropdown.Items = {'<none>'};
            fixedparametervalueDropdown.Value = '<none>';
            return;
        end
        fixedParamValues = unique(session.ParameterValues(paramIdx, :));
        fixedparametervalueDropdown.Items = arrayfun(@(x) num2str(x), fixedParamValues, 'UniformOutput', false);
        fixedparametervalueDropdown.Value = fixedparametervalueDropdown.Items{1};
    end

    function SyncVaryingValueDropdown(selectedResults)
        selectedParam = varyingparameterDropdown.Value;
        if isempty(selectedResults) || isempty(selectedParam) || strcmp(selectedParam, '<none>')
            return;
        end

        paramIdx = ParameterDisplayToIndex(selectedParam);
        if isempty(paramIdx)
            return;
        end

        selectedValue = num2str(selectedResults(paramIdx + 22, 1));
        if any(strcmp(varyingparameterValuesDropdown.Items, selectedValue))
            varyingparameterValuesDropdown.Value = selectedValue;
        end
    end

    function SelectDatasetFromParameter()
        selectedValue = varyingparameterValuesDropdown.Value;
        paramIdx = ParameterDisplayToIndex(varyingparameterDropdown.Value);
        if isempty(paramIdx) || strcmp(selectedValue, '<none>')
            return;
        end

        targetValue = str2double(selectedValue);
        tolerance = max(1e-8, 1e-6 * max(1, abs(targetValue)));

        for i = 1:numel(statePlot.Branches)
            if abs(statePlot.Branches{i}.results(22 + paramIdx, 1) - targetValue) <= tolerance
                ActivateDatasetSelection(statePlot.Branches{i}.filename);
                SetStatus(['Selected plotted branch for ' ParameterDisplayToKey(varyingparameterDropdown.Value) ' = ' num2str(targetValue)]);
                return;
            end
        end

        matFiles = dir(fullfile(session.DataFolder, '*.mat'));
        for i = 1:numel(matFiles)
            try
                data = load(fullfile(session.DataFolder, matFiles(i).name), 'results');
                if isfield(data, 'results') && abs(data.results(22 + paramIdx, 1) - targetValue) <= tolerance
                    datasetDropdown.Value = matFiles(i).name;
                    PlotDatasetByName(matFiles(i).name);
                    SetStatus(['Loaded branch for ' ParameterDisplayToKey(varyingparameterDropdown.Value) ' = ' num2str(targetValue)]);
                    return;
                end
            catch
            end
        end

        SetStatus('No branch in the current folder matches the selected parameter value.');
    end
    function dataset = GetActiveOperationDataset()
        dataset = [];
        selectedName = infoPanel.UI.DatasetList.Value;
        if ~isempty(selectedName) && ~strcmp(selectedName, '<None>')
            idx = FindPlottedDatasetByName(selectedName);
            if ~isempty(idx)
                dataset = statePlot.Branches{idx};
                return;
            end
        end

        if ~isempty(statePlot.Selected)
            idx = FindPlottedDatasetByName(statePlot.Selected);
            if ~isempty(idx)
                dataset = statePlot.Branches{idx};
                return;
            end
        end

        if ~isempty(session.CurrentSolution.datasetName)
            idx = FindPlottedDatasetByName(session.CurrentSolution.datasetName);
            if ~isempty(idx)
                dataset = statePlot.Branches{idx};
                return;
            end
        end

    end

    function Para = DatasetParameterAtIndex(datasetResults, idx)
        if size(datasetResults, 1) <= 22
            Para = [];
            return;
        end
        idx = max(1, min(size(datasetResults, 2), round(idx)));
        Para = datasetResults(23:end, idx);
        if isempty(Para)
            Para = datasetResults(23:end, 1);
        end
    end

    function SetStatus(message)
        statusText = char(string(message));
        statusLineCount = max(1, numel(strsplit(statusText, sprintf('\n'))));
        statusContentMinHeight = max(120, 24 * statusLineCount + 24);
        for i = 1:numel(statusLabelHandles)
            if isgraphics(statusLabelHandles(i))
                statusLabelHandles(i).Text = statusText;
                if isprop(statusLabelHandles(i), 'Tooltip')
                    statusLabelHandles(i).Tooltip = statusText;
                end
            end
        end
        UpdateStatusSectionLayout();
        drawnow limitrate;
    end

    function UpdateContinuationPreviewOrbit(varargin)
        % (X, Para, titleText, gaitColor, animatePreview)
        continuationPreview.showOrbit(varargin{:});
    end

    function SyncInfoPanelFromAxes()
        statePlotControls.refreshView();
        statePlotControls.refreshLimits();
        statePlotControls.refreshAspect();
        solvePanel.refreshSelectionMarker();
    end

    function UpdateAxisLimits()
        statePlotControls.refreshLimits();
    end

    function UpdateAspectRatioInputs()
        statePlotControls.refreshAspect();
    end

    function PositionColorbar()
        if isempty(session.Colorbar) || ~isgraphics(session.Colorbar)
            return;
        end

        drawnow limitrate;
        cbWidth = max(14, 0.012 * fig.Position(3));
        cbGap = max(10, 0.008 * fig.Position(3));
        cbLeft = min(fig.Position(3) - cbWidth - 10, ax.Position(1) + ax.Position(3) + cbGap);
        cbBottom = ax.Position(2) + 0.08 * ax.Position(4);
        cbHeight = 0.84 * ax.Position(4);

        session.Colorbar.Location = 'manual';
        session.Colorbar.Position = [cbLeft, cbBottom, cbWidth, cbHeight];
    end

    function position = GetFigureClientPosition()
        if isprop(fig, 'InnerPosition')
            innerPos = fig.InnerPosition;
            position = [1, 1, innerPos(3), innerPos(4)];
        else
            position = [1, 1, fig.Position(3), fig.Position(4)];
        end
    end

    function UpdateStatusSectionLayout()
        SLIP_GUIStyle_Quad.FitScrollContent(statusScrollPanel, statusContentPanel, statusContentMinHeight);
    end

    function RefreshContinuationActionLayout()
        % SelectionChanged fires before a newly selected tab has necessarily
        % completed its first layout pass.  Force that pass before measuring
        % the visualization tab's pixel extent.
        drawnow;
        continuationPanel.layout();
        UpdateSolutionVisualizationLayout();
    end

    function FigureResized()
        if ~exist('mainContainer', 'var') || ~isgraphics(mainContainer)
            return;
        end
        mainContainer.Position = GetFigureClientPosition();
        UpdateStatusSectionLayout();
        solvePanel.layout();
        infoPanel.layout();
        continuationPanel.layout();
        UpdateSolutionVisualizationLayout();
        PositionColorbar();
    end

    function InitializeSolutionVisualization()
        if isempty(session.CurrentSolution.results) || isempty(session.CurrentSolution.index)
            ClearSolutionVisualization();
            return;
        end
        visualizationPanel.show(session.CurrentSolution.datasetName, session.CurrentSolution.index, ...
            session.CurrentSolution.X, session.CurrentSolution.Para, session.CurrentSolution.results(:, session.CurrentSolution.index));
    end

    function ClearSolutionVisualization()
        if ~isempty(visualizationPanel)
            visualizationPanel.clear();
        end
    end

    function UpdateSolutionVisualizationLayout()
        if ~isempty(visualizationPanel)
            visualizationPanel.layout();
        end
    end

    function dataset = ResolveActiveOscillatorDataset()
        dataset = [];
        if isempty(statePlot.Selected)
            return;
        end
        datasetIndex = FindPlottedDatasetByName(statePlot.Selected);
        if isempty(datasetIndex)
            return;
        end
        candidate = statePlot.Branches{datasetIndex};
        if ~isfield(candidate, 'results') || ~isnumeric(candidate.results) || ...
                size(candidate.results, 1) < 22 || isempty(candidate.results)
            return;
        end
        dataset = candidate;
    end

    function SyncOscillatorFromMainSelection()
        % The branch player (Oscillator Plot and Floquet tabs) follows the
        % current solution: its index when it lies on the selected branch,
        % otherwise the first solution of the branch (no current solution,
        % or it was removed).
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset)
            ClearOscillatorState();
            ClearFloquetPanel();
            return;
        end
        if branchPlayer.Playing && ~strcmp(branchPlayer.BranchName, dataset.filename)
            StopOscillatorPlayback(false);
        end
        index = 1;
        if strcmp(session.CurrentSolution.datasetName, dataset.filename) && ...
                ~isempty(session.CurrentSolution.index)
            index = session.CurrentSolution.index;
        elseif branchPlayer.Playing
            StopOscillatorPlayback(false);
        end
        index = min(max(round(index), 1), size(dataset.results, 2));
        branchPlayer.BranchName = dataset.filename;
        ShowPlayerIndex(dataset, index);
    end

    function ShowPlayerIndex(dataset, index)
        UpdateOscillatorCycles(dataset.results, index);
        if ~isempty(floquetPanel)
            floquetPanel.showIndex(dataset, index);
        end
    end

    function ResetPlayer()
        StopOscillatorPlayback(false);
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset)
            ClearOscillatorState();
            ClearFloquetPanel();
            return;
        end
        SelectOscillatorSolution(1);
    end

    function SetPlayerSpeed(value)
        branchPlayer.setSpeed(value);
        oscillatorPanel.setSpeed(value);
        if ~isempty(floquetPanel)
            floquetPanel.setSpeed(value);
        end
    end

    function ClearOscillatorState()
        StopOscillatorPlayback(false);
        branchPlayer.BranchName = '';
        branchPlayer.setIndex(1);
        oscillatorPanel.clear();
        RefreshOscillatorControls(false);
    end

    function UpdateOscillatorCycles(branchResults, index)
        count = size(branchResults, 2);
        if count < 1 || index < 1 || index > count || ...
                any(~isfinite(branchResults(14:22, index))) || branchResults(22, index) <= 0
            ClearOscillatorState();
            return;
        end
        branchPlayer.setIndex(min(max(round(index), 1), count));
        oscillatorPanel.show(branchResults(:, branchPlayer.Index), branchPlayer.Index, count);
        RefreshOscillatorControls(true);
    end

    function OscillatorIndexChanged(value)
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset), ClearOscillatorState(); return; end
        SelectOscillatorSolution(min(max(round(value), 1), size(dataset.results, 2)));
    end

    function SelectOscillatorSolution(index)
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset), ClearOscillatorState(); return; end
        index = min(max(round(index), 1), size(dataset.results, 2));
        [xCoord, yCoord, zCoord] = GetSolutionCoordinates(dataset.results(1:22, index));
        position = [xCoord yCoord zCoord];
        session.CurrentSolution = BuildCursorSelection(dataset.filename, dataset.results, index, position, dataset.handle);
        solvePanel.ManualIndex = index;
        branchPlayer.BranchName = dataset.filename;
        ShowPlayerIndex(dataset, index);
        RefreshSelectedSolutionVisualization();
        session.HoverSolution = MakeEmptyCursorSelection();
        RefreshCursorInfoDisplay();
        solvePanel.refresh();
        continuationPanel.updateSeedSourceControls();
        continuationPanel.updateParameterLabels();
    end

    function StartOscillatorPlayback()
        if branchPlayer.Playing || FloquetBusy(), return; end
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset), ClearOscillatorState(); return; end
        oscillatorPanel.beginRecording(session.DataFolder);
        branchPlayer.play();
    end

    function StopOscillatorPlayback(completed)
        if nargin < 1, completed = false; end
        branchPlayer.stop(completed);
    end

    % SLIP_BranchPlayer_Quad callbacks
    function count = PlayerBranchCount()
        % columns of the branch being played; 0 stops the player
        count = 0;
        if ~isgraphics(fig), return; end
        dataset = ResolveActiveOscillatorDataset();
        if isempty(dataset) || ~strcmp(dataset.filename, branchPlayer.BranchName), return; end
        count = size(dataset.results, 2);
    end

    function PlayerStarted()
        RefreshOscillatorControls(true);
        SelectOscillatorSolution(branchPlayer.Index);
    end

    function PlayerStep(index)
        SelectOscillatorSolution(index);
        drawnow limitrate;
    end

    function PlayerFrame()
        oscillatorPanel.appendFrame(branchPlayer.period());
    end

    function PlayerStopped(completed, wasPlaying)
        RefreshOscillatorControls(~isempty(ResolveActiveOscillatorDataset()));
        gifPath = oscillatorPanel.endRecording(wasPlaying);
        if ~isempty(gifPath)
            if completed, SetStatus(['Oscillator GIF saved: ' gifPath]);
            else, SetStatus(['Partial oscillator GIF saved: ' gifPath]); end
        end
    end

    function PlayerError(message)
        if isgraphics(fig), uialert(fig, message, 'Oscillator Playback Error'); end
    end

    function RefreshOscillatorControls(hasData)
        % one player drives the Oscillator Plot and Floquet tabs
        playing = branchPlayer.Playing;
        state = SLIP_GUIStyle_Quad.OnOff(hasData && ~playing);
        playState = SLIP_GUIStyle_Quad.OnOff(hasData && ~playing && ~FloquetBusy());
        pauseState = SLIP_GUIStyle_Quad.OnOff(hasData && playing);
        oscillatorPanel.setControls(state, playState, pauseState, ...
            SLIP_GUIStyle_Quad.OnOff(hasData), SLIP_GUIStyle_Quad.OnOff(~playing));
        if ~isempty(floquetPanel)
            floquetPanel.setPlayerControls(state, playState, pauseState, SLIP_GUIStyle_Quad.OnOff(hasData));
        end
    end

    %% Floquet tab (SLIP_FloquetTab_Quad) glue and programmatic access
    function host = InfoHost()
        % GUI functions the Info tab calls. Values that change are read
        % through nested functions: an anonymous function would freeze them.
        host = struct('Session', session, ...
            'AxisOptions', {axisOptions}, 'ParameterOptions', {parameteroptions}, ...
            'ParameterIndex', @(displayValue) ParameterDisplayToIndex(displayValue), ...
            'ActivateDataset', @(name) ActivateDatasetSelection(name), ...
            'ClearDatasetSelection', @() ClearDatasetSelection(), ...
            'DeleteSelected', @() DeleteSelectedDataset(), ...
            'ClearCurrentSolution', @() ClearCurrentSolutionInfo(), ...
            'DataInfoValues', @() DataInfoValues(), ...
            'SetStatus', @(message) SetStatus(message));
    end

    function values = DataInfoValues()
        % what the Data Info panel shows (Save Plot writes it beside the plot)
        values = struct('FixedParameter', fixedparameterDropdown.Value, ...
            'FixedValue', fixedparametervalueDropdown.Value, ...
            'VaryingParameter', varyingparameterDropdown.Value, ...
            'VaryingValue', varyingparameterValuesDropdown.Value);
    end

    function host = ContinuationHost()
        % GUI functions the Continuation tab calls. Values that change are read
        % through nested functions: an anonymous function would freeze them.
        host = struct('Session', session, 'Preview', continuationPreview, ...
            'SolverOptions', numOPTS, 'ParameterOptions', {parameteroptions}, ...
            'ParameterIndex', @(displayValue) ParameterDisplayToIndex(displayValue), ...
            'ParameterKey', @(displayValue) ParameterDisplayToKey(displayValue), ...
            'ActiveDataset', @() GetActiveOperationDataset(), ...
            'ParameterAt', @(results, index) DatasetParameterAtIndex(results, index), ...
            'SolutionCoordinates', @(X) GetSolutionCoordinates(X), ...
            'SetStatus', @(message) SetStatus(message), ...
            'BuildPreview', @(parentGrid, rowIndex) BuildPreviewSection(parentGrid, rowIndex), ...
            'LayoutChanged', @() RefreshContinuationActionLayout(), ...
            'BusyChanged', @() RefreshFloquetControls(), ...
            'SolvedSeed', @() SolveTabSolvedSeed(), ...
            'SolveSourceChanged', @() SolveTabSourceChanged(), ...
            'ShowSavedBranches', @(names, parentName, folder) ShowSavedBranches(names, parentName, folder));
    end

    function RefreshFloquetControls()
        if ~isempty(floquetPanel)
            floquetPanel.refreshControls();
        end
    end

    function solved = SolveTabSolvedSeed()
        solved = solvePanel.Solved;
    end

    function SolveTabSourceChanged()
        solvePanel.updateSourceControls();
    end

    function host = SolveHost()
        % GUI functions the Solve tab calls. Values that change are read
        % through nested functions: an anonymous function would freeze them
        % (continuationPanel exists already: a handle, so its state is live).
        host = struct('Session', session, ...
            'ActiveDataset', @() GetActiveOperationDataset(), ...
            'ActivateDataset', @(name) ActivateDatasetSelection(name), ...
            'SelectDataset', @(name) ApplyDatasetSelection(name), ...
            'CursorSelection', @(name, results, index, position, handle) ...
                BuildCursorSelection(name, results, index, position, handle), ...
            'ParameterAt', @(results, index) DatasetParameterAtIndex(results, index), ...
            'SolutionCoordinates', @(X) GetSolutionCoordinates(X), ...
            'RefreshSelection', @() RefreshSelectedSolutionVisualization(), ...
            'RefreshCursorInfo', @() RefreshCursorInfoDisplay(), ...
            'SelectionStatus', @() SetSelectedSolutionStatus(), ...
            'SetStatus', @(message) SetStatus(message), ...
            'SetBusy', @(busy) continuationPanel.setBusy(busy), ...
            'ShowOrbit', @(varargin) UpdateContinuationPreviewOrbit(varargin{:}), ...
            'ResetPreview', @(titleText) ResetAllPreviewAxes(titleText), ...
            'ContinuationSeedChanged', @() continuationPanel.updateSeedSourceControls(), ...
            'ParameterLabelsChanged', @() continuationPanel.updateParameterLabels(), ...
            'SolvedSeedChanged', @() continuationPanel.solvedSeedChanged());
    end

    function host = FloquetHost()
        % GUI functions the Floquet tab calls. Values that change are read
        % through nested functions: an anonymous function would freeze them.
        host = struct('Figure', fig, 'StateAxes', ax, ...
            'GetDataset', @() ResolveActiveOscillatorDataset(), ...
            'IndexChanged', @(value) OscillatorIndexChanged(value), ...
            'PlayerIndex', @() CurrentPlayerIndex(), ...
            'SelectIndex', @(index) SelectOscillatorSolution(index), ...
            'Play', @() StartOscillatorPlayback(), ...
            'Pause', @() StopOscillatorPlayback(false), ...
            'Reset', @() ResetPlayer(), ...
            'SetSpeed', @(value) SetPlayerSpeed(value), ...
            'IsPlaying', @() IsOscillatorPlaying(), ...
            'SetStatus', @(message) SetStatus(message), ...
            'SetBusy', @(busy) SetFloquetBusy(busy), ...
            'IsComputing', @() IsContinuationBusy(), ...
            'Coordinates', @(solution) SolutionPoint3(solution), ...
            'DataFolder', @() CurrentDataFolder(), ...
            'ContinuationOptions', @(titleText, temporaryFile) ...
                continuationPanel.options(titleText, temporaryFile), ...
            'SolverOptions', @() optimset(numOPTS, 'Display', 'off'), ...
            'SaveContinuation', @(file, branchResults, flags, info, seedPair, radius, solver) ...
                SLIP_ContinuationTab_Quad.SaveResult(file, branchResults, flags, info, seedPair, radius, solver), ...
            'StopContinuation', @() FlagContinuationStop(), ...
            'ContinuationStopRequested', @() IsContinuationStopRequested(), ...
            'ShowSavedBranches', @(names, parentName, folder) ShowSavedBranches(names, parentName, folder), ...
            'SafeName', @(textIn, fallbackText) SLIP_GUIStyle_Quad.SafeFilename(textIn, fallbackText));
    end

    function tf = IsOscillatorPlaying()
        tf = branchPlayer.Playing;
    end

    function index = CurrentPlayerIndex()
        index = branchPlayer.Index;
    end

    function tf = IsContinuationBusy()
        tf = session.Busy;
    end

    function tf = IsContinuationStopRequested()
        tf = session.StopRequested;
    end

    function FlagContinuationStop()
        session.StopRequested = true;
    end

    function folder = CurrentDataFolder()
        folder = session.DataFolder;
    end

    function point = SolutionPoint3(solution)
        [xCoord, yCoord, zCoord] = GetSolutionCoordinates(solution);
        point = [xCoord yCoord zCoord];
    end

    function tf = FloquetBusy()
        tf = ~isempty(floquetPanel) && floquetPanel.Busy;
    end

    function ClearFloquetPanel()
        if ~isempty(floquetPanel)
            floquetPanel.clearBranch();
        end
    end

    function SetFloquetBusy(busy)
        if busy
            StopOscillatorPlayback(false);
            continuationPanel.setBusy(true, 'Floquet');
        else
            continuationPanel.setBusy(false);
        end
        RefreshOscillatorControls(~isempty(ResolveActiveOscillatorDataset()));
    end

    function ShowSavedBranches(names, parentName, folder)
        % plot branches saved by the Floquet or Continuation tab in FOLDER
        % (a result subfolder of the Data Info folder); the parent stays selected
        if isempty(names)
            return;
        end
        if nargin < 3 || isempty(folder)
            folder = session.DataFolder;
        end
        previous = datasetDropdown.Value;
        datasetDropdown.Items = GetMatFiles();
        if any(strcmp(datasetDropdown.Items, previous))
            datasetDropdown.Value = previous;
        end
        for iName = 1:numel(names)
            ReplotDatasetFile(names{iName}, folder);
        end
        if ~isempty(FindPlottedDatasetByName(parentName))
            ActivateDatasetSelection(parentName);
        end
    end

    function ReplotDatasetFile(name, folder)
        index = FindPlottedDatasetByName(name);
        if ~isempty(index)
            if isgraphics(statePlot.Branches{index}.handle)
                delete(statePlot.Branches{index}.handle);
            end
            statePlot.Branches(index) = [];
            if strcmp(session.CurrentSolution.datasetName, name)
                ClearCursorSelection();
            end
        end
        PlotDatasetByName(name, folder);
    end

    function ApiLoadDataset(folder, name)
        SetDataFolder(folder);
        PlotDatasetByName(name);
    end

    function state = ApiState()
        f = floquetPanel.snapshot();
        state = struct();
        state.selectedDataset = char(string(statePlot.Selected));
        state.plotted = cellfun(@(d) d.filename, statePlot.Branches, 'UniformOutput', false);
        state.cursorDataset = session.CurrentSolution.datasetName;
        state.cursorIndex = session.CurrentSolution.index;
        op = oscillatorPanel.Panel;
        state.playerIndex = branchPlayer.Index;
        state.playerDataset = branchPlayer.BranchName;
        state.playing = branchPlayer.Playing;
        state.oscillatorSlider = op.IndexSlider.Value;
        state.oscillatorInput = op.IndexInput.Value;
        state.oscillatorTotal = op.TotalLabel.Text;
        state.floquetSlider = f.slider;
        state.floquetInput = f.input;
        state.floquetTotal = f.total;
        state.speed = [op.SpeedSlider.Value f.speed];
        state.view = f.view;
        state.floquetStatus = f.status;
        state.floquetStatusText = f.statusText;
        state.floquetFiles = f.files;
        state.floquetBusy = f.busy;
        state.crossings = f.crossings;
        state.critical = f.critical;
        state.selectedCritical = f.selectedCritical;
        state.switching = f.switching;
        state.rays = f.rays;
        state.markerCount = f.markerCount;
        state.switchText = f.switchText;
        state.status = sharedStatusLabel.Text;
        state.enable = struct('play', {{char(op.PlayButton.Enable), f.enable.play}}, ...
            'pause', {{char(op.PauseButton.Enable), f.enable.pause}}, ...
            'floquetIndex', {{f.enable.index, f.enable.input}}, ...
            'analyze', f.enable.analyze, 'analyzeText', f.enable.analyzeText);
        state.handles = struct('oscillatorPlay', op.PlayButton, ...
            'oscillatorPause', op.PauseButton, 'oscillatorReset', op.ResetButton, ...
            'oscillatorSlider', op.IndexSlider, 'oscillatorInput', op.IndexInput, ...
            'oscillatorSpeed', op.SpeedSlider, 'floquetPlay', f.handles.play, ...
            'floquetPause', f.handles.pause, 'floquetReset', f.handles.reset, ...
            'floquetSlider', f.handles.slider, 'floquetInput', f.handles.input, ...
            'floquetSpeed', f.handles.speed, 'analyze', f.handles.analyze, ...
            'crossingTable', f.handles.crossingTable, 'rayTable', f.handles.rayTable, ...
            'unitAxes', f.handles.unitAxes, 'traceAxes', f.handles.traceAxes, ...
            'removeSelected', infoPanel.UI.RemoveSelectedButton, 'deleteDataset', infoPanel.UI.DeleteButton, ...
            'stateAxes', ax, 'figure', fig);
    end

    function CloseMainGUI()
        StopOscillatorPlayback(false);
        if ~isempty(floquetPanel)
            floquetPanel.requestStop();
        end
        session.StopRequested = true;
        if ~isempty(visualizationPanel)
            visualizationPanel.release();
        end
        if isgraphics(fig), delete(fig); end
    end
end
