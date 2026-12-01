function varargout = FloquetPlot(source, varargin)
%FLOQUETPLOT Stored Floquet spectrum of a branch, in a window of its own.
%   FloquetPlot(FILE) opens the branch file FILE (RESULTS, 29xN) with its
%   Floquet analysis, stored by the GUI's Floquet tab or by
%   FloquetAnalysis_Quadruped_v2 in <data folder>/_Floquet
%   (BranchFloquetFiles): the multipliers of the current column on the unit
%   circle and, along the branch, their distance to +1 and to the circle
%   with the detected crossings (SLIP_Floquet_Quad). The Play and Control
%   panel steps through the columns; clicking the trace jumps to a column.
%   FloquetPlot(RESULTS, FLOQUET_RESULTS) shows an analysis held in memory.
%   FloquetPlot(..., 'Index', K) starts at column K (default 1).
%
%   APP = FloquetPlot(...) returns a struct with Figure, View() (the
%   current SLIP_Floquet_Quad), Player (SLIP_BranchPlayer_Quad), Panel
%   (SLIP_PlayerPanel_Quad), Status ('complete', 'partial', 'none', ...)
%   and Show(K).
%
%   Example:
%       FloquetPlot('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1/C1_BE2_10_20_2.mat');

    index = 1;
    floquetResults = [];
    if ~isempty(varargin) && ~(ischar(varargin{1}) || isstring(varargin{1}))
        floquetResults = varargin{1};
        varargin(1) = [];
    end
    for k = 1:2:numel(varargin)
        if strcmpi(varargin{k}, 'Index'), index = varargin{k + 1}; end
    end
    [results, name, F, status] = LoadSpectrum(source, floquetResults);
    count = size(results, 2);

    fig = uifigure('Name', ['Floquet Plot - ' name], 'Position', [120 100 520 760]);
    grid = uigridlayout(fig, [4, 1]);
    grid.RowHeight = {'fit', 180, '1x', '0.7x'};
    grid.ColumnWidth = {'1x'};
    grid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
    grid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;

    header = uigridlayout(grid, [1, 2]);
    header.ColumnWidth = {'1x', 'fit'};
    header.Padding = SLIP_GUIStyle_Quad.Padding.None;
    statusLabel = uilabel(header, 'Text', sprintf('%s: %s', name, status), 'WordWrap', 'on');
    uidropdown(header, 'Items', {'Unit circle', 'Fit all'}, 'Value', 'Unit circle', ...
        'Tooltip', 'Axis range of the multiplier plot', ...
        'ValueChangedFcn', @(s, ~) SetAxisMode(s.Value));

    player = SLIP_BranchPlayer_Quad(struct( ...
        'CountFcn', @() count, ...
        'StartFcn', @() Started(), ...
        'StepFcn', @(k) Show(k), ...
        'StopFcn', @(~, ~) Refresh(), ...
        'ErrorFcn', @(message) uialert(fig, message, 'Floquet Playback Error')), ...
        struct('Name', 'Floquet playback'));
    panel = SLIP_PlayerPanel_Quad(grid, struct( ...
        'IndexFcn', @(value) Show(value), ...
        'SpeedFcn', @(value) player.setSpeed(value), ...
        'PlayFcn', @() player.play(), ...
        'PauseFcn', @() player.stop(false), ...
        'ResetFcn', @() Reset()), struct('Speed', player.Speed));
    panel.Panel.Layout.Row = 2;

    unitPanel = uipanel(grid, 'Title', 'Floquet Multipliers');
    unitPanel.Layout.Row = 3;
    g = uigridlayout(unitPanel, [1, 1]); g.Padding = SLIP_GUIStyle_Quad.Padding.Axes;
    unitAxes = uiaxes(g);
    tracePanel = uipanel(grid, 'Title', 'Along the Branch');
    tracePanel.Layout.Row = 4;
    g = uigridlayout(tracePanel, [1, 1]); g.Padding = SLIP_GUIStyle_Quad.Padding.Axes;
    traceAxes = uiaxes(g);
    for ax = [unitAxes, traceAxes]
        try, axtoolbar(ax, {}); catch, end %#ok<NOCOMMA>
        try, disableDefaultInteractivity(ax); catch, end %#ok<NOCOMMA>
    end

    floquetView = SLIP_Floquet_Quad(unitAxes, traceAxes, struct('SelectFcn', @(k) Show(k)));
    floquetView = floquetView.setData(F, count);
    fig.CloseRequestFcn = @(~, ~) Close();
    Show(index);

    if nargout > 0
        varargout{1} = struct('Figure', fig, 'View', @() CurrentView(), 'Player', player, ...
            'Panel', panel, 'Status', status, 'Show', @(k) Show(k));
    end

    function Show(k)
        k = min(max(round(k), 1), count);
        player.setIndex(k);
        panel.show(k, count);
        floquetView = floquetView.update(k);
        statusLabel.Text = sprintf('%s: %s, column %d of %d', name, status, k, count);
        Refresh();
    end

    function Refresh()
        if ~isgraphics(fig), return; end
        playing = player.Playing;
        hasSpectrum = ~isempty(F);
        panel.setEnable(SLIP_GUIStyle_Quad.OnOff(~playing), SLIP_GUIStyle_Quad.OnOff(~playing && hasSpectrum), SLIP_GUIStyle_Quad.OnOff(playing), 'on');
    end

    function Started()
        Refresh();
        Show(player.Index);
    end

    function Reset()
        player.stop(false);
        Show(1);
    end

    function SetAxisMode(value)
        if strcmp(value, 'Fit all')
            floquetView = floquetView.setAxisMode('fit');
        else
            floquetView = floquetView.setAxisMode('unit-circle');
        end
    end

    function v = CurrentView()
        v = floquetView;
    end

    function Close()
        player.stop(false);
        delete(player);
        delete(fig);
    end
end

function [results, name, F, status] = LoadSpectrum(source, floquetResults)
    if isnumeric(source)
        results = source;
        name = 'branch';
        F = floquetResults;
        status = 'in memory';
        if isempty(F), status = 'none'; end
        return;
    end
    file = char(string(source));
    S = load(file, 'results');
    if ~isfield(S, 'results')
        error('FloquetPlot:File', '%s holds no variable "results".', file);
    end
    results = S.results;
    [folder, stem, extension] = fileparts(file);
    if isempty(folder), folder = pwd; end
    name = [stem extension];
    files = BranchFloquetFiles(folder, name);
    [F, ~, status] = SLIP_FloquetTab_Quad.ReadAnalysis(files.analysis, results);
    if ~isempty(floquetResults)
        F = floquetResults;
        status = 'in memory';
    end
end

