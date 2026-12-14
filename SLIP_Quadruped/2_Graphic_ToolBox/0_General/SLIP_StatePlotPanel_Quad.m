classdef SLIP_StatePlotPanel_Quad < handle
%SLIP_STATEPLOTPANEL_QUAD Axis, limit, ratio and view controls of a state plot.
%   P = SLIP_StatePlotPanel_Quad(VIEW, CALLBACKS) binds controls to the
%   SLIP_StatePlot_Quad VIEW. Build each group where it belongs:
%       P.buildAxisSelection(GRID)  '$x$-, $y$-, $z$-Axis' labels (row 2)
%                                   and state dropdowns (row 3), columns 1-3
%       P.buildLimits(PANEL)        tabs 'Limit' (X/Y/Z min and max, Roadmap
%                                   limits and top view) and 'Ratio'
%                                   (Auto / Manual aspect ratio, Apply)
%       P.buildView(PANEL)          view angles and Top / Side / Custom
%   CALLBACKS (optional function handles):
%       AxisChangedFcn()    after a state dropdown changed VIEW.AxisIndex
%                           (default: VIEW.refresh())
%       StatusFcn(MESSAGE)  status of the ratio controls
%   P.refreshLimits(), P.refreshView(), P.refreshAspect() show the current
%   state of the axes (call them after the axes changed).

    properties
        View
        Callbacks = struct()
        ManualRatio = [4/3, 1, 1]
        RatioDraftDirty = false
        UI = struct()
    end

    properties (Constant)
        RoadmapLimits = struct('X', [0 10], 'Y', [-0.05 0.15], 'Z', [0.6 1.2])
    end

    methods
        function obj = SLIP_StatePlotPanel_Quad(view, callbacks)
            obj.View = view;
            if nargin >= 2 && ~isempty(callbacks), obj.Callbacks = callbacks; end
        end

        %% Axis selection
        function buildAxisSelection(obj, grid)
            names = obj.View.AxisNames;
            k = obj.View.AxisIndex;
            labels = {'$x$-Axis', '$y$-Axis', '$z$-Axis'};
            fields = {'XDropdown', 'YDropdown', 'ZDropdown'};
            for i = 1:3
                l = uilabel(grid, 'Text', labels{i}, 'Interpreter', 'latex');
                l.Layout.Row = 2;
                l.Layout.Column = i;
            end
            for i = 1:3
                d = uidropdown(grid, ...
                    'Items', names, ...
                    'Value', names{k(i)}, ...
                    'ValueChangedFcn', @(~, ~) obj.axisChanged());
                d.Layout.Row = 3;
                d.Layout.Column = i;
                obj.UI.(fields{i}) = d;
            end
        end

        %% Limit and Ratio
        function buildLimits(obj, panel)
            ax = obj.View.Axes;
            settingsGrid = uigridlayout(panel, [1, 1]);
            settingsGrid.RowHeight = {'1x'};
            settingsGrid.ColumnWidth = {'1x'};
            settingsGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            tabs = uitabgroup(settingsGrid);
            tabs.Layout.Row = 1;
            tabs.Layout.Column = 1;
            limitTab = uitab(tabs, 'Title', 'Limit');
            ratioTab = uitab(tabs, 'Title', 'Ratio');

            g = uigridlayout(limitTab, [4, 4]);
            g.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            g.ColumnWidth = {'fit', '1x', '1x', 'fit'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            g.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.M;
            headers = {'', 'Min', 'Max', ''};
            for i = 1:4
                if any(i == [2 3])
                    h = uilabel(g, 'Text', headers{i}, 'HorizontalAlignment', 'center');
                else
                    h = uilabel(g, 'Text', headers{i});
                end
                h.Layout.Row = 1;
                h.Layout.Column = i;
            end
            axisNames = {'X', 'Y', 'Z'};
            limits = {ax.XLim, ax.YLim, ax.ZLim};
            for i = 1:3
                l = uilabel(g, 'Text', axisNames{i});
                l.Layout.Row = i + 1;
                l.Layout.Column = 1;
                minInput = uieditfield(g, 'numeric', 'Value', limits{i}(1), ...
                    'ValueChangedFcn', @(~, ~) obj.limitsChanged());
                minInput.Layout.Row = i + 1;
                minInput.Layout.Column = 2;
                maxInput = uieditfield(g, 'numeric', 'Value', limits{i}(2), ...
                    'ValueChangedFcn', @(~, ~) obj.limitsChanged());
                maxInput.Layout.Row = i + 1;
                maxInput.Layout.Column = 3;
                obj.UI.([axisNames{i} 'Min']) = minInput;
                obj.UI.([axisNames{i} 'Max']) = maxInput;
                if i == 1
                    roadmapButton = uibutton(g, 'Text', 'Roadmap', ...
                        'ButtonPushedFcn', @(~, ~) obj.setRoadmapLimits());
                    roadmapButton.Layout.Row = 2;
                    roadmapButton.Layout.Column = 4;
                    obj.UI.RoadmapButton = roadmapButton;
                end
            end

            g = uigridlayout(ratioTab, [4, 5]);
            g.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            g.ColumnWidth = {'fit', '1x', '1x', '1x', 'fit'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            g.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;
            l = uilabel(g, 'Text', 'Control how wide, tall, and deep the State Plot appears.', ...
                'WordWrap', 'on');
            l.Layout.Row = 1;
            l.Layout.Column = [1 5];
            l = uilabel(g, 'Text', 'Mode');
            l.Layout.Row = 2;
            l.Layout.Column = 1;
            obj.UI.RatioMode = uidropdown(g, ...
                'Items', {'Auto', 'Manual'}, ...
                'Value', 'Auto', ...
                'ValueChangedFcn', @(~, ~) obj.ratioModeChanged());
            obj.UI.RatioMode.Layout.Row = 2;
            obj.UI.RatioMode.Layout.Column = [2 5];
            obj.UI.RatioLabel = uilabel(g, 'Text', 'Manual ratio');
            obj.UI.RatioLabel.Layout.Row = 4;
            obj.UI.RatioLabel.Layout.Column = 1;
            fields = {'RatioX', 'RatioY', 'RatioZ'};
            for i = 1:3
                f = uieditfield(g, 'numeric', ...
                    'Value', obj.ManualRatio(i), ...
                    'ValueChangedFcn', @(~, ~) obj.ratioEdited());
                f.Layout.Row = 4;
                f.Layout.Column = i + 1;
                obj.UI.(fields{i}) = f;
            end
            obj.UI.RatioApply = uibutton(g, 'Text', 'Apply', ...
                'ButtonPushedFcn', @(~, ~) obj.applyManualRatio());
            obj.UI.RatioApply.Layout.Row = 4;
            obj.UI.RatioApply.Layout.Column = 5;
            for i = 1:3
                l = uilabel(g, 'Text', axisNames{i}, 'HorizontalAlignment', 'center');
                l.Layout.Row = 3;
                l.Layout.Column = i + 1;
            end
        end

        %% View
        function buildView(obj, panel)
            g = uigridlayout(panel, [1, 4]);
            g.RowHeight = {'fit'};
            g.ColumnWidth = {'fit', '1x', '1x', 'fit'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.M;
            l = uilabel(g, 'Text', 'Angles');
            l.Layout.Row = 1;
            l.Layout.Column = 1;
            obj.UI.ViewAzimuth = uieditfield(g, 'numeric', 'Value', 0, ...
                'ValueChangedFcn', @(~, ~) obj.viewAnglesEdited());
            obj.UI.ViewAzimuth.Layout.Row = 1;
            obj.UI.ViewAzimuth.Layout.Column = 2;
            obj.UI.ViewElevation = uieditfield(g, 'numeric', 'Value', 90, ...
                'ValueChangedFcn', @(~, ~) obj.viewAnglesEdited());
            obj.UI.ViewElevation.Layout.Row = 1;
            obj.UI.ViewElevation.Layout.Column = 3;
            obj.UI.ViewMode = uidropdown(g, ...
                'Items', {'Top', 'Side', 'Custom'}, ...
                'Value', 'Top', ...
                'ValueChangedFcn', @(~, ~) obj.viewModeChanged());
            obj.UI.ViewMode.Layout.Row = 1;
            obj.UI.ViewMode.Layout.Column = 4;
        end

        %% Show the state of the axes
        function refreshLimits(obj)
            ax = obj.View.Axes;
            names = {'X', 'Y', 'Z'};
            limits = {ax.XLim, ax.YLim, ax.ZLim};
            for i = 1:3
                if obj.has([names{i} 'Min'])
                    obj.UI.([names{i} 'Min']).Value = limits{i}(1);
                end
                if obj.has([names{i} 'Max'])
                    obj.UI.([names{i} 'Max']).Value = limits{i}(2);
                end
            end
        end

        function refreshView(obj)
            if ~obj.has('ViewMode'), return; end
            angles = obj.View.Axes.View;
            obj.UI.ViewAzimuth.Value = angles(1);
            obj.UI.ViewElevation.Value = angles(2);
            if isequal(angles, [0, 90])
                obj.UI.ViewMode.Value = 'Top';
            elseif isequal(angles, [0, 0])
                obj.UI.ViewMode.Value = 'Side';
            else
                obj.UI.ViewMode.Value = 'Custom';
            end
        end

        function refreshAspect(obj)
            if ~(obj.has('RatioMode') && obj.has('RatioX') && obj.has('RatioY') && obj.has('RatioZ'))
                return;
            end
            ax = obj.View.Axes;
            currentRatio = pbaspect(ax);
            if strcmpi(ax.PlotBoxAspectRatioMode, 'manual')
                obj.UI.RatioMode.Value = 'Manual';
                if ~obj.RatioDraftDirty
                    obj.ManualRatio = currentRatio;
                end
            else
                obj.UI.RatioMode.Value = 'Auto';
                obj.RatioDraftDirty = false;
            end
            if ~obj.RatioDraftDirty
                obj.setRatioInputs(currentRatio);
            end
            obj.refreshRatioControls();
        end

        function setRoadmapLimits(obj)
            ax = obj.View.Axes;
            ax.XLim = obj.RoadmapLimits.X;
            ax.YLim = obj.RoadmapLimits.Y;
            ax.ZLim = obj.RoadmapLimits.Z;
            ax.View = [0, 90];
            obj.refreshLimits();
            obj.refreshView();
        end
    end

    methods (Access = private)
        function axisChanged(obj)
            names = obj.View.AxisNames;
            fields = {'XDropdown', 'YDropdown', 'ZDropdown'};
            defaults = [1 5 2];
            index = defaults;
            for i = 1:3
                k = find(strcmp(names, obj.UI.(fields{i}).Value), 1);
                if ~isempty(k), index(i) = k; end
            end
            obj.View.setAxisIndex(index);
            if isfield(obj.Callbacks, 'AxisChangedFcn') && ~isempty(obj.Callbacks.AxisChangedFcn)
                obj.Callbacks.AxisChangedFcn();
            else
                obj.View.refresh();
            end
        end

        function limitsChanged(obj)
            ax = obj.View.Axes;
            ax.XLim = [obj.UI.XMin.Value, obj.UI.XMax.Value];
            ax.YLim = [obj.UI.YMin.Value, obj.UI.YMax.Value];
            ax.ZLim = [obj.UI.ZMin.Value, obj.UI.ZMax.Value];
        end

        function viewModeChanged(obj)
            ax = obj.View.Axes;
            switch obj.UI.ViewMode.Value
                case 'Top'
                    ax.View = [0, 90];
                case 'Side'
                    ax.View = [0, 0];
                case 'Custom'
                    ax.View = [obj.UI.ViewAzimuth.Value, obj.UI.ViewElevation.Value];
            end
        end

        function viewAnglesEdited(obj)
            obj.View.Axes.View = [obj.UI.ViewAzimuth.Value, obj.UI.ViewElevation.Value];
            obj.UI.ViewMode.Value = 'Custom';
        end

        function ratioModeChanged(obj)
            ax = obj.View.Axes;
            if strcmp(obj.UI.RatioMode.Value, 'Auto')
                obj.saveRatioDraft();
                ax.PlotBoxAspectRatioMode = 'auto';
                obj.RatioDraftDirty = false;
                obj.refreshAspect();
                obj.status('State Plot aspect ratio is now automatic.');
                return;
            end
            pbaspect(ax, obj.ManualRatio);
            obj.setRatioInputs(obj.ManualRatio);
            obj.RatioDraftDirty = false;
            obj.refreshRatioControls();
            obj.status(sprintf('Manual aspect ratio applied: [%.4g %.4g %.4g].', obj.ManualRatio));
        end

        function ratioEdited(obj)
            obj.RatioDraftDirty = true;
            obj.saveRatioDraft();
        end

        function applyManualRatio(obj)
            ratioValues = obj.ratioInputs();
            if any(~isfinite(ratioValues)) || any(ratioValues <= 0)
                obj.status('Aspect ratio values must be finite positive numbers.');
                return;
            end
            pbaspect(obj.View.Axes, ratioValues);
            obj.ManualRatio = ratioValues;
            obj.UI.RatioMode.Value = 'Manual';
            obj.RatioDraftDirty = false;
            obj.refreshAspect();
            obj.status(sprintf('Updated State Plot aspect ratio to [%.4g %.4g %.4g].', ratioValues));
        end

        function values = ratioInputs(obj)
            values = [obj.UI.RatioX.Value, obj.UI.RatioY.Value, obj.UI.RatioZ.Value];
        end

        function saveRatioDraft(obj)
            values = obj.ratioInputs();
            if all(isfinite(values)) && all(values > 0)
                obj.ManualRatio = values;
            end
        end

        function setRatioInputs(obj, values)
            obj.UI.RatioX.Value = values(1);
            obj.UI.RatioY.Value = values(2);
            obj.UI.RatioZ.Value = values(3);
        end

        function refreshRatioControls(obj)
            if ~(obj.has('RatioMode') && obj.has('RatioApply'))
                return;
            end
            if strcmp(obj.UI.RatioMode.Value, 'Manual')
                state = 'on';
                obj.UI.RatioLabel.Text = 'Manual ratio';
            else
                state = 'off';
                obj.UI.RatioLabel.Text = 'Current ratio';
            end
            obj.UI.RatioX.Enable = state;
            obj.UI.RatioY.Enable = state;
            obj.UI.RatioZ.Enable = state;
            obj.UI.RatioApply.Enable = state;
        end

        function tf = has(obj, name)
            tf = isfield(obj.UI, name) && isgraphics(obj.UI.(name));
        end

        function status(obj, message)
            if isfield(obj.Callbacks, 'StatusFcn') && ~isempty(obj.Callbacks.StatusFcn)
                obj.Callbacks.StatusFcn(message);
            end
        end
    end
end
