classdef SLIP_FloquetMonitor_Quad < handle
%SLIP_FLOQUETMONITOR_QUAD Live view of a Floquet analysis: multipliers, trace, status, Pause / Stop.
%   M = SLIP_FloquetMonitor_Quad(PARENT, ROW, OPTIONS) builds the panel
%   'Floquet Analysis' in row ROW of the grid layout PARENT: the
%   multipliers of the last analysed column (SLIP_UnitCircle_Quad), their
%   distance to +1 and to the unit circle over the analysed points
%   (SLIP_MultiplierTrace_Quad), a status line and Pause / Stop.
%   OPTIONS field Title ('Floquet analysis').
%
%   RUN = M.runOptions() gives the Callbacks and ControlCallback of
%   FloquetAnalysis_Quadruped_v2 (add other run options to RUN). When the
%   run finishes, the panel shows the result with crossings
%   (SLIP_Floquet_Quad); clicking the trace shows that column.
%   M.Result is the floquet_results of the finished run ([] before).
%   See FloquetMonitor for a monitor in a window of its own.

    properties
        Panel
        UnitAxes
        TraceAxes
        StatusLabel
        PauseButton
        StopButton
        Title = 'Floquet analysis'
        PauseRequested = false
        StopRequested = false
        Result = []
    end

    properties (Access = private)
        UnitCircle
        Trace
        View = []
        DPlus = []
        DUnit = []
    end

    methods
        function obj = SLIP_FloquetMonitor_Quad(parent, row, options)
            if nargin < 3 || isempty(options), options = struct(); end
            if isfield(options, 'Title'), obj.Title = options.Title; end
            obj.Panel = uipanel(parent, 'Title', 'Floquet Analysis');
            obj.Panel.Layout.Row = row;
            obj.Panel.Layout.Column = 1;
            g = uigridlayout(obj.Panel, [4, 1]);
            g.RowHeight = {'1x', '0.7x', 60, 'fit'};
            g.ColumnWidth = {'1x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            obj.UnitAxes = uiaxes(g);
            obj.UnitAxes.Layout.Row = 1;
            obj.TraceAxes = uiaxes(g);
            obj.TraceAxes.Layout.Row = 2;
            for ax = [obj.UnitAxes, obj.TraceAxes]
                try, axtoolbar(ax, {}); catch, end %#ok<NOCOMMA>
                try, disableDefaultInteractivity(ax); catch, end %#ok<NOCOMMA>
            end
            obj.UnitCircle = SLIP_UnitCircle_Quad(obj.UnitAxes);
            obj.Trace = SLIP_MultiplierTrace_Quad(obj.TraceAxes);
            obj.StatusLabel = uilabel(g, 'Text', 'Ready.', 'WordWrap', 'on', 'VerticalAlignment', 'top');
            obj.StatusLabel.Layout.Row = 3;
            buttons = uigridlayout(g, [1, 2]);
            buttons.Layout.Row = 4;
            buttons.ColumnWidth = {'1x', '1x'};
            buttons.Padding = SLIP_GUIStyle_Quad.Padding.None;
            obj.PauseButton = uibutton(buttons, 'Text', 'Pause', 'ButtonPushedFcn', @(~, ~) obj.togglePause());
            obj.StopButton = uibutton(buttons, 'Text', 'Stop', 'ButtonPushedFcn', @(~, ~) obj.requestStop());
        end

        function run = runOptions(obj)
            run = struct('Callbacks', struct('onPoint', @(state) obj.onPoint(state), ...
                'onFinish', @(state) obj.onFinish(state)), ...
                'ControlCallback', @() obj.control());
        end

        function onPoint(obj, state)
            if ~isgraphics(obj.Panel), return; end
            k = state.index;
            n = state.count;
            point = state.payload;
            if numel(obj.DPlus) ~= n
                obj.DPlus = NaN(1, n);
                obj.DUnit = NaN(1, n);
            end
            lambda = point.lambda;
            if point.accepted && all(isfinite(lambda))
                [~, t] = min(abs(lambda - 1));
                others = lambda;
                others(t) = [];
                obj.DPlus(k) = min(abs(others - 1));
                obj.DUnit(k) = min(abs(abs(others) - 1));
                obj.UnitCircle = obj.UnitCircle.update(lambda, ...
                    sprintf('Column %d   max|\\lambda| = %.4g', state.column, max(abs(lambda))));
            else
                obj.UnitCircle = obj.UnitCircle.showNote(sprintf('Column %d', state.column), ...
                    sprintf('rejected (%s)', point.reason));
            end
            obj.Trace = obj.Trace.update(obj.DPlus, obj.DUnit, []);
            obj.Trace = obj.Trace.setCursor(k);
            obj.StatusLabel.Text = sprintf('%s: point %d of %d (column %d)\n%s', ...
                obj.Title, k, n, state.column, strtrim(state.message));
            drawnow limitrate;
        end

        function onFinish(obj, state)
            obj.Result = state.payload;
            if ~isgraphics(obj.Panel), return; end
            F = state.payload;
            count = 0;
            if isfield(F, 'indices') && ~isempty(F.indices), count = max(F.indices); end
            obj.View = SLIP_Floquet_Quad(obj.UnitAxes, obj.TraceAxes, ...
                struct('SelectFcn', @(k) obj.showColumn(k)));
            obj.View = obj.View.setData(F, count);
            if count > 0
                obj.View = obj.View.update(min(F.indices(end), count));
            end
            nCross = 0;
            if isfield(F, 'bifurcations'), nCross = numel(F.bifurcations); end
            obj.StatusLabel.Text = sprintf('%s finished: %s\nAccepted %d of %d columns, %d crossing(s).', ...
                obj.Title, state.message, nnz(F.accepted), numel(F.accepted), nCross);
            obj.PauseButton.Enable = 'off';
            obj.StopButton.Enable = 'off';
            drawnow limitrate;
        end

        function showColumn(obj, k)
            if ~isempty(obj.View)
                obj.View = obj.View.update(k);
            end
        end

        function c = control(obj)
            if ~isgraphics(obj.Panel) || obj.StopRequested
                c = 'stop';
            elseif obj.PauseRequested
                c = 'pause';
            else
                c = 'run';
            end
            drawnow limitrate;
        end

        function togglePause(obj)
            obj.PauseRequested = ~obj.PauseRequested;
            if obj.PauseRequested
                obj.PauseButton.Text = 'Resume';
            else
                obj.PauseButton.Text = 'Pause';
            end
        end

        function requestStop(obj)
            obj.StopRequested = true;
            obj.PauseRequested = false;
            obj.PauseButton.Text = 'Pause';
            obj.PauseButton.Enable = 'off';
            obj.StopButton.Enable = 'off';
        end
    end
end
