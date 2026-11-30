classdef SLIP_ContinuationMonitor_Quad < handle
%SLIP_CONTINUATIONMONITOR_QUAD Live view of a continuation run: preview, status, Pause / Stop.
%   M = SLIP_ContinuationMonitor_Quad(PARENT, ROW, OPTIONS) builds the panel
%   'Continuation Preview' in row ROW of the grid layout PARENT: the
%   preview axes (SLIP_ContinuationPreview_Quad) above a status line.
%   OPTIONS fields:
%       Title         'Continuation'   name of the run in the messages
%       StatusHeight  42               height of the status line (pixels)
%       Controls      false            add Pause and Stop buttons
%       StatusFcn     []               called with each status text instead
%                                      of writing the panel's status line
%       Preview       []               a SLIP_ContinuationPreview_Quad to draw
%                                      on (several monitors show one picture)
%
%   RUN.Callbacks = M.callbacks() gives the callbacks of
%   NumericalContinuation1D_Quadruped_v2 (onStatus, onFinish, onControl):
%   the preview follows the run (seed pair, predicted solution, accepted
%   points), the status line shows SLIP_ContinuationMonitor_Quad.StatusText,
%   and Pause / Stop are read by the algorithm between solver steps.
%   M.Preview, M.StatusLabel, M.Panel; M.PauseRequested, M.StopRequested.
%   See ContinuationMonitor for a monitor in a window of its own.

    properties
        Panel
        Preview          % SLIP_ContinuationPreview_Quad
        StatusLabel
        PauseButton = gobjects(0)
        StopButton = gobjects(0)
        Title = 'Continuation'
        StatusFcn = []
        PauseRequested = false
        StopRequested = false
    end

    methods
        function obj = SLIP_ContinuationMonitor_Quad(parent, row, options)
            if nargin < 3 || isempty(options), options = struct(); end
            if isfield(options, 'Title'), obj.Title = options.Title; end
            if isfield(options, 'StatusFcn'), obj.StatusFcn = options.StatusFcn; end
            statusHeight = 42;
            if isfield(options, 'StatusHeight'), statusHeight = options.StatusHeight; end
            withControls = isfield(options, 'Controls') && options.Controls;

            obj.Panel = uipanel(parent, 'Title', 'Continuation Preview');
            obj.Panel.Layout.Row = row;
            obj.Panel.Layout.Column = 1;
            if withControls
                g = uigridlayout(obj.Panel, [3, 1]);
                g.RowHeight = {'1x', statusHeight, 'fit'};
            else
                g = uigridlayout(obj.Panel, [2, 1]);
                g.RowHeight = {'1x', statusHeight};
            end
            g.ColumnWidth = {'1x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;

            ax = uiaxes(g);
            ax.Layout.Row = 1;
            ax.Layout.Column = 1;
            if isfield(options, 'Preview') && ~isempty(options.Preview)
                obj.Preview = options.Preview;      % shared with other monitors
                obj.Preview.addAxes(ax);
            else
                obj.Preview = SLIP_ContinuationPreview_Quad(ax);
            end

            obj.StatusLabel = uilabel(g, 'Text', 'Ready.', ...
                'WordWrap', 'on', 'VerticalAlignment', 'top');
            obj.StatusLabel.Layout.Row = 2;
            obj.StatusLabel.Layout.Column = 1;

            if withControls
                buttons = uigridlayout(g, [1, 2]);
                buttons.Layout.Row = 3;
                buttons.ColumnWidth = {'1x', '1x'};
                buttons.Padding = SLIP_GUIStyle_Quad.Padding.None;
                obj.PauseButton = uibutton(buttons, 'Text', 'Pause', ...
                    'ButtonPushedFcn', @(~, ~) obj.togglePause());
                obj.StopButton = uibutton(buttons, 'Text', 'Stop', ...
                    'ButtonPushedFcn', @(~, ~) obj.requestStop());
            end
        end

        function callbacks = callbacks(obj, titleText)
            if nargin >= 2 && ~isempty(titleText), obj.Title = titleText; end
            callbacks = struct();
            callbacks.onAcceptedPoint = [];
            callbacks.onStatus = @(state) obj.onStatus(state);
            callbacks.onFinish = @(state) obj.onFinish(state);
            callbacks.onControl = @() obj.control();
        end

        function onStatus(obj, state)
            updateStatus = true;
            if isfield(state, 'phase')
                switch state.phase
                    case 'start'
                        obj.Preview.clearPredictor();
                        if isfield(state, 'results') && ~isempty(state.results)
                            obj.Preview.showBranch(state.results, [obj.Title ' | seed pair']);
                        end
                    case {'corrector-start', 'backtrack'}
                        obj.showPredicted(state);
                        updateStatus = false;
                end
            end
            if updateStatus
                obj.setStatus(SLIP_ContinuationMonitor_Quad.StatusText(state, obj.Title));
            end
        end

        function onFinish(obj, state)
            if isfield(state, 'results') && ~isempty(state.results)
                obj.Preview.showBranch(state.results, [obj.Title ' | finished'], ...
                    obj.Preview.PredictedSolution);
            end
            obj.setStatus(SLIP_ContinuationMonitor_Quad.StatusText(state, obj.Title));
            obj.PauseRequested = false;
            obj.refreshButtons(false);
        end

        function showPredicted(obj, state)
            predicted = SLIP_ContinuationMonitor_Quad.Field(state, 'predictedSolution', []);
            branchResults = SLIP_ContinuationMonitor_Quad.Field(state, 'results', []);
            if ~isnumeric(predicted) || numel(predicted) < 5 || isempty(branchResults)
                return;
            end
            obj.Preview.showPredicted(branchResults, predicted, ...
                [SLIP_ContinuationMonitor_Quad.PreviewTitle(state, obj.Title) ' | predicted']);
        end

        function setStatus(obj, text)
            if ~isempty(obj.StatusFcn)
                obj.StatusFcn(text);
            elseif isgraphics(obj.StatusLabel)
                obj.StatusLabel.Text = text;
                drawnow limitrate;
            end
        end

        function control = control(obj)
            if ~isgraphics(obj.Panel)
                control = struct('pauseRequested', false, 'stopRequested', true);
                return;
            end
            control = struct('pauseRequested', obj.PauseRequested, ...
                'stopRequested', obj.StopRequested);
        end

        function togglePause(obj)
            obj.PauseRequested = ~obj.PauseRequested;
            obj.refreshButtons(true);
        end

        function requestStop(obj)
            obj.StopRequested = true;
            obj.PauseRequested = false;
            obj.refreshButtons(true);
        end

        function reset(obj)
            obj.PauseRequested = false;
            obj.StopRequested = false;
            obj.refreshButtons(true);
        end
    end

    methods (Access = private)
        function refreshButtons(obj, running)
            if isgraphics(obj.PauseButton)
                if obj.PauseRequested
                    obj.PauseButton.Text = 'Resume';
                else
                    obj.PauseButton.Text = 'Pause';
                end
                obj.PauseButton.Enable = SLIP_GUIStyle_Quad.OnOff(running && ~obj.StopRequested);
            end
            if isgraphics(obj.StopButton)
                obj.StopButton.Enable = SLIP_GUIStyle_Quad.OnOff(running && ~obj.StopRequested);
            end
        end
    end

    methods (Static)
        function statusText = StatusText(state, branchTitle)
            % one status message for a state of NumericalContinuation1D_Quadruped_v2
            F = @(name, default) SLIP_ContinuationMonitor_Quad.Field(state, name, default);
            T = @(value, default) SLIP_ContinuationMonitor_Quad.TextOrDefault(value, default);
            S = @(value, spec) SLIP_ContinuationMonitor_Quad.Scalar(value, spec);
            phase = char(string(F('phase', 'status')));
            direction = char(string(F('directionName', '')));
            message = char(string(F('message', '')));
            logFile = char(string(F('logFile', '')));

            switch phase
                case 'accepted-point'
                    statusText = sprintf([ ...
                        '%s\n' ...
                        'New solution solved: Yes\n' ...
                        'Direction: %s | Point: %s\n' ...
                        'Continuation iteration: %s | Solver iterations: %s\n' ...
                        'd_x: %s | Gait: %s\n' ...
                        'State distance: %s | Residual: %s\n' ...
                        'Predictor radius: %s | Numerical radius: %s'], ...
                        branchTitle, T(direction, '<none>'), ...
                        S(F('pointIndex', NaN), '%.0f'), ...
                        S(F('iteration', NaN), '%.0f'), ...
                        S(F('solverIterations', NaN), '%.0f'), ...
                        S(F('currentDx', NaN), '%.6g'), ...
                        T(F('gaitAbbr', ''), 'Unknown'), ...
                        S(F('distanceFromPreviousState', NaN), '%.6g'), ...
                        S(F('residualNorm', NaN), '%.3e'), ...
                        S(F('predictorRadius', NaN), '%.6g'), ...
                        S(F('numericalRadius', NaN), '%.6g'));

                case 'corrector-start'
                    statusText = sprintf([ ...
                        '%s\nNew solution solved: Pending\nStatus: Solving predicted solution\n' ...
                        'Direction: %s | Continuation iteration: %s\n' ...
                        'Current d_x: %s | Current gait: %s\nPredictor radius: %s'], ...
                        branchTitle, T(direction, '<none>'), ...
                        S(F('iteration', NaN), '%.0f'), ...
                        S(F('currentDx', NaN), '%.6g'), ...
                        T(F('gaitAbbr', ''), 'Unknown'), ...
                        S(F('predictorRadius', NaN), '%.6g'));

                case 'backtrack'
                    statusText = sprintf([ ...
                        '%s\nNew solution solved: Pending\nStatus: Corrector rollback in progress\n' ...
                        'Direction: %s | Continuation iteration: %s\n' ...
                        'Backtrack attempt: %s | Trial radius: %s'], ...
                        branchTitle, T(direction, '<none>'), ...
                        S(F('iteration', NaN), '%.0f'), ...
                        S(F('correctorAttempt', NaN), '%.0f'), ...
                        S(F('predictorRadius', NaN), '%.6g'));

                case 'retry'
                    statusText = sprintf([ ...
                        '%s\nNew solution solved: No\nStatus: Retrying with a smaller radius\n' ...
                        'Direction: %s | Continuation iteration: %s\nReason: %s\nNext numerical radius: %s'], ...
                        branchTitle, T(direction, '<none>'), ...
                        S(F('iteration', NaN), '%.0f'), ...
                        T(F('flag', ''), message), ...
                        S(F('numericalRadius', NaN), '%.6g'));

                case {'stop', 'direction-stop'}
                    statusText = sprintf([ ...
                        '%s\nContinuation direction terminated\nDirection: %s\n' ...
                        'Last iteration: %s | Last point: %s\nLast d_x: %s | Last gait: %s\nReason: %s'], ...
                        branchTitle, T(direction, '<none>'), ...
                        S(F('iteration', NaN), '%.0f'), ...
                        S(F('pointIndex', NaN), '%.0f'), ...
                        S(F('currentDx', NaN), '%.6g'), ...
                        T(F('gaitAbbr', ''), 'Unknown'), ...
                        T(F('terminationReason', ''), T(F('flag', ''), message)));

                case 'finish'
                    reasons = F('terminationReasons', {});
                    statusText = sprintf( ...
                        '%s finished\nPoints found: %s\nTermination: %s\nLog: %s', ...
                        branchTitle, ...
                        S(F('pointIndex', NaN), '%.0f'), ...
                        SLIP_ContinuationMonitor_Quad.Reasons(reasons), ...
                        T(logFile, '<not available>'));

                case 'start'
                    statusText = sprintf('%s started.\nLog: %s', branchTitle, ...
                        T(logFile, '<not available>'));

                otherwise
                    statusText = sprintf('%s | %s', branchTitle, T(message, phase));
            end
        end

        function titleText = PreviewTitle(state, branchTitle)
            directionIndex = SLIP_ContinuationMonitor_Quad.Field(state, 'directionIndex', NaN);
            pointIndex = SLIP_ContinuationMonitor_Quad.Field(state, 'pointIndex', NaN);
            if isnumeric(directionIndex) && isfinite(directionIndex) ...
                    && isnumeric(pointIndex) && isfinite(pointIndex)
                titleText = sprintf('%s | dir %d | point %d', branchTitle, directionIndex, pointIndex);
            elseif isnumeric(pointIndex) && isfinite(pointIndex)
                titleText = sprintf('%s | point %d', branchTitle, pointIndex);
            else
                titleText = branchTitle;
            end
        end

        function value = Field(state, fieldName, defaultValue)
            value = defaultValue;
            if isstruct(state) && isfield(state, fieldName) && ~isempty(state.(fieldName))
                value = state.(fieldName);
            end
        end

        function textValue = TextOrDefault(value, defaultText)
            textValue = char(string(value));
            if isempty(strtrim(textValue))
                textValue = char(string(defaultText));
            end
        end

        function textValue = Scalar(value, formatSpec)
            textValue = '<unknown>';
            if isnumeric(value) && ~isempty(value) && isfinite(value(1))
                textValue = sprintf(formatSpec, value(1));
            end
        end

        function textValue = Reasons(reasons)
            if isempty(reasons)
                textValue = '<not available>';
                return;
            end
            reasonStrings = string(reasons);
            textValue = strjoin(cellstr(reasonStrings(:).'), ' | ');
        end
    end
end
