function varargout = StatePlot(source, files)
%STATEPLOT Branches of periodic solutions in state space, in a window of its own.
%   StatePlot(FOLDER, FILES) plots the branch files FILES (a name or a cell
%   array of names of .mat files holding RESULTS, 29xN) of FOLDER. Each
%   branch is coloured by gait and solid by default. Select x/y/z states
%   below the axes. The right column contains the branch list, axis limits
%   (with Roadmap), aspect ratio and view angles (SLIP_StatePlotPanel_Quad).
%   StatePlot(FOLDER) plots every branch file of FOLDER.
%   StatePlot(FILE) plots one branch file; StatePlot(RESULTS) or
%   StatePlot(RESULTS, NAME) plots a branch matrix.
%   Clicking a line selects the branch and marks the nearest solution;
%   its index and coordinates are shown below the controls.
%   Right-click a name in the branch list to edit or reset its line properties.
%
%   APP = StatePlot(...) returns a struct with
%       Figure, View (SLIP_StatePlot_Quad), Controls (SLIP_StatePlotPanel_Quad)
%       Add(RESULTS, NAME)   plot one more branch
%       Select(NAME, INDEX)  select a branch (and mark column INDEX)
%       Selection()          struct with name, index, X (22x1) of the marked solution
%
%   Example:
%       StatePlot('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1', ...
%           {'C1_BE2_10_20_2.mat', 'C1_FE1_10_20_2.mat'});

    if nargin < 2, files = []; end
    branches = LoadBranches(source, files);

    fig = uifigure('Name', 'State Plot', 'Position', [80 80 1180 720]);
    root = uigridlayout(fig, [1, 2]);
    root.ColumnWidth = {'3x', '1.3x'};
    root.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
    root.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XL;

    plotGrid = uigridlayout(root, [3, 3]);
    plotGrid.RowHeight = {'1x', 'fit', 'fit'};
    plotGrid.ColumnWidth = {'1x', '1x', '1x'};
    plotGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    plotGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
    plotGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;
    ax = uiaxes(plotGrid);
    ax.Layout.Row = 1;
    ax.Layout.Column = [1 3];
    plotView = SLIP_StatePlot_Quad(ax, struct('LineClickFcn', @(src, event) LineClicked(src, event)));
    controls = SLIP_StatePlotPanel_Quad(plotView, struct( ...
        'AxisChangedFcn', @() AxisChanged(), ...
        'StatusFcn', @(message) SetStatus(message)));
    controls.buildAxisSelection(plotGrid);

    sideGrid = uigridlayout(root, [4, 1]);
    sideGrid.RowHeight = {'1x', 176, 'fit', 'fit'};
    sideGrid.ColumnWidth = {'1x'};
    sideGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
    sideGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;
    listPanel = uipanel(sideGrid, 'Title', 'Branches');
    listGrid = uigridlayout(listPanel, [1, 1]);
    listGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    branchList = uilistbox(listGrid, 'Items', {'<None>'}, 'Value', '<None>', ...
        'ValueChangedFcn', @(src, ~) Select(src.Value));
    SLIP_LineStyleDialog_Quad.attachMenu(fig, branchList, ...
        @OpenLineProperties, @(name) plotView.resetStyle(name));
    axisPanel = uipanel(sideGrid, 'Title', 'Axis');
    controls.buildLimits(axisPanel);
    viewPanel = uipanel(sideGrid, 'Title', 'View');
    controls.buildView(viewPanel);
    statusLabel = uilabel(sideGrid, 'Text', 'Click a branch point.', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');

    marker = gobjects(0);
    selection = struct('name', '', 'index', [], 'X', []);
    addlistener(ax, 'MarkedClean', @(~, ~) SyncControls());

    for i = 1:numel(branches)
        Add(branches(i).results, branches(i).name);
    end
    if ~isempty(branches)
        axis(ax, 'tight');
    end
    SyncControls();

    if nargout > 0
        varargout{1} = struct('Figure', fig, 'View', plotView, 'Controls', controls, ...
            'Add', @(results, name) Add(results, name), ...
            'Select', @(name, index) Select(name, index), ...
            'Selection', @() CurrentSelection());
    end

    function Add(results, name)
        if nargin < 2 || isempty(name)
            name = sprintf('branch %d', numel(plotView.Branches) + 1);
        end
        if ~isempty(plotView.find(name))
            name = sprintf('%s (%d)', name, numel(plotView.Branches) + 1);
        end
        h = plotView.plotBranch(results);
        plotView.addBranch(struct('filename', name, 'results', results, 'handle', h));
        branchList.Items = [{'<None>'}, cellfun(@(b) b.filename, plotView.Branches, 'UniformOutput', false)];
        plotView.refresh();
    end

    function Select(name, index)
        if nargin < 2, index = []; end
        if isempty(name) || strcmp(name, '<None>')
            plotView.select([]);
            branchList.Value = '<None>';
            ShowSolution('', []);
            return;
        end
        plotView.select(name);
        if any(strcmp(branchList.Items, name))
            branchList.Value = name;
        end
        ShowSolution(name, index);
    end

    function LineClicked(src, event)
        k = plotView.findHandle(src);
        if isempty(k), return; end
        point = event.IntersectionPoint;
        [best, index] = plotView.nearest(point, src);
        if isempty(best), return; end
        Select(plotView.Branches{best}.filename, index);
    end

    function ShowSolution(name, index)
        k = plotView.find(name);
        if isempty(k) || isempty(index)
            selection = struct('name', name, 'index', [], 'X', []);
            if isgraphics(marker), delete(marker); end
            marker = gobjects(0);
            if isempty(name)
                statusLabel.Text = 'Click a branch point.';
            else
                statusLabel.Text = sprintf('Branch: %s', name);
            end
            return;
        end
        results = plotView.Branches{k}.results;
        index = min(max(round(index), 1), size(results, 2));
        selection = struct('name', name, 'index', index, 'X', results(1:22, index));
        p = plotView.coordinates(results(:, index));
        if isgraphics(marker)
            set(marker, 'XData', p(1), 'YData', p(2), 'ZData', p(3));
        else
            marker = plot3(ax, p(1), p(2), p(3), 'o', 'MarkerSize', 9, ...
                'MarkerEdgeColor', [0 0 0], 'MarkerFaceColor', [1 1 1], ...
                'LineWidth', 1.5, 'HitTest', 'off', 'PickableParts', 'none');
        end
        statusLabel.Text = sprintf('Branch: %s\nIndex: %d of %d\nX: %.4f\nY: %.4f\nZ: %.4f', ...
            name, index, size(results, 2), p(1), p(2), p(3));
    end

    function s = CurrentSelection()
        s = selection;
    end

    function AxisChanged()
        plotView.refresh();
        ShowSolution(selection.name, selection.index);
    end

    function SyncControls()
        controls.refreshView();
        controls.refreshLimits();
        controls.refreshAspect();
    end

    function SetStatus(message)
        statusLabel.Text = message;
    end

    function OpenLineProperties(name)
        SLIP_LineStyleDialog_Quad(fig, name, plotView.getStyle(name), ...
            @(style) ApplyLineStyle(name, style));
    end

    function ApplyLineStyle(name, style)
        if ischar(style) && strcmp(style, 'reset')
            plotView.resetStyle(name);
        else
            plotView.setStyle(name, style);
        end
    end
end

function branches = LoadBranches(source, files)
    branches = struct('name', {}, 'results', {});
    if isnumeric(source)
        name = 'branch';
        if ~isempty(files), name = char(string(files)); end
        branches(1) = struct('name', name, 'results', source);
        return;
    end
    source = char(string(source));
    if isfile(source)
        [~, stem, extension] = fileparts(source);
        S = load(source, 'results');
        if ~isfield(S, 'results')
            error('StatePlot:File', '%s holds no variable "results".', source);
        end
        branches(1) = struct('name', [stem extension], 'results', S.results);
        return;
    end
    if ~isfolder(source)
        error('StatePlot:Source', '%s is neither a folder nor a branch file.', source);
    end
    if isempty(files)
        listing = dir(fullfile(source, '*.mat'));
        files = {listing.name};
    elseif ischar(files) || isstring(files)
        files = cellstr(files);
    end
    for i = 1:numel(files)
        S = load(fullfile(source, files{i}), 'results');
        if isfield(S, 'results') && isnumeric(S.results) && size(S.results, 1) >= 22
            branches(end + 1) = struct('name', files{i}, 'results', S.results); %#ok<AGROW>
        end
    end
end
