classdef SLIP_StatePlot_Quad < handle
%SLIP_STATEPLOT_QUAD Branches of periodic solutions in state space.
%   VIEW = SLIP_StatePlot_Quad(AX, OPTIONS) draws on the axes AX (axes or
%   uiaxes) one line per branch (RESULTS, 29xN: one solution per column)
%   through three of the 13 states, AxisIndex (default [1 5 2]: dx, dphi,
%   y; names in AxisNames). Lines are coloured by gait and solid by
%   default. Lines break at isolated jumps, and the selected branch is
%   drawn thicker.
%   OPTIONS fields: Title ('Plottings of Periodic Solutions'),
%   LineClickFcn (@(line, event), called when a branch line is clicked).
%
%   Branches                      listed branches: cell of structs with at
%                                 least filename, results, handle
%   h = VIEW.plotBranch(RESULTS, COLOR, LINESTYLE)   draw a branch line
%   VIEW.addBranch(RECORD)        list a branch (RECORD.handle from plotBranch)
%   VIEW.removeBranch(K), VIEW.clearBranches()   delete lines and records
%   k = VIEW.find(NAME), k = VIEW.findHandle(LINE)
%   VIEW.select(NAME)             add 3 to NAME's base width; [] = none
%   STYLE = VIEW.getStyle(NAME)   current Color, LineStyle, and base LineWidth
%   VIEW.setStyle(NAME, STYLE)    change and remember any of these fields
%   VIEW.resetStyle(NAME)         restore the original style and clear the override
%   VIEW.restoreStyle(NAME)       reapply a remembered style after plotting
%   VIEW.setAxisIndex([X Y Z])    choose the states; VIEW.refresh() redraws
%   P = VIEW.coordinates(X)       [x y z] of a solution X
%   [K, INDEX, POSITION] = VIEW.nearest(POINT, LINE)   branch point nearest
%                                 to POINT, distances scaled by the axis
%                                 limits; LINE (optional) restricts the search.
%                                 INDEX is the corresponding RESULTS column.
%   [COLOR, LINESTYLE] = SLIP_StatePlot_Quad.BranchStyle(RESULTS)
%
%   SLIP_StatePlotPanel_Quad adds the axis, limit, ratio and view controls;
%   StatePlot opens both in a window of its own.

    properties
        Axes
        Branches = {}
        Selected = []
        AxisIndex = [1 5 2]
        LineClickFcn = []
        Styles
    end

    properties (Constant)
        AxisNames = {'$\dot{q}_x$', '$q_y$', '$\dot{q}_y$', '$q_{pitch}$', ...
            '$\dot{q}_{pitch}$', '$q_{BL}$', '$\dot{q}_{BL}$', ...
            '$q_{FL}$', '$\dot{q}_{FL}$', '$q_{BR}$', '$\dot{q}_{BR}$', ...
            '$q_{FR}$', '$\dot{q}_{FR}$'}
    end

    methods
        function obj = SLIP_StatePlot_Quad(ax, options)
            if nargin < 2 || isempty(options), options = struct(); end
            if ~isfield(options, 'Title'), options.Title = 'Plottings of Periodic Solutions'; end
            if isfield(options, 'LineClickFcn'), obj.LineClickFcn = options.LineClickFcn; end
            obj.Axes = ax;
            obj.Styles = containers.Map('KeyType', 'char', 'ValueType', 'any');
            ax.Title.String = options.Title;
            ax.XLabel.Interpreter = 'latex';
            ax.YLabel.Interpreter = 'latex';
            ax.ZLabel.Interpreter = 'latex';
            ax.View = [0, 90];
            hold(ax, 'on');
        end

        function h = plotBranch(obj, results, color, lineStyle)
            if nargin < 3 || isempty(color)
                color = SLIP_StatePlot_Quad.BranchStyle(results);
            end
            if nargin < 4 || isempty(lineStyle)
                lineStyle = '-';
            end
            breaks = BranchBreaks(results);
            [points, columns] = obj.plotCoordinates(results, breaks);
            h = plot3(obj.Axes, points(1, :), points(2, :), points(3, :), ...
                'LineWidth', 2, 'Color', color, 'LineStyle', lineStyle, ...
                'ButtonDownFcn', @(src, event) obj.lineClicked(src, event));
            defaultStyle = struct('Color', h.Color, 'LineStyle', h.LineStyle, 'LineWidth', h.LineWidth);
            h.UserData = struct('Columns', columns, 'Breaks', breaks, ...
                'BaseWidth', defaultStyle.LineWidth, 'DefaultStyle', defaultStyle);
            h.PickableParts = 'all';
            h.HitTest = 'on';
        end

        function addBranch(obj, record)
            obj.Branches{end + 1} = record;
        end

        function removeBranch(obj, k)
            if isgraphics(obj.Branches{k}.handle)
                delete(obj.Branches{k}.handle);
            end
            obj.Branches(k) = [];
        end

        function clearBranches(obj)
            for i = 1:numel(obj.Branches)
                if isgraphics(obj.Branches{i}.handle)
                    delete(obj.Branches{i}.handle);
                end
            end
            obj.Branches = {};
            obj.Selected = [];
        end

        function k = find(obj, name)
            k = [];
            for i = 1:numel(obj.Branches)
                if strcmp(obj.Branches{i}.filename, name)
                    k = i;
                    return;
                end
            end
        end

        function k = findHandle(obj, h)
            k = [];
            for i = 1:numel(obj.Branches)
                if isequal(obj.Branches{i}.handle, h)
                    k = i;
                    return;
                end
            end
        end

        function select(obj, name)
            if isempty(name)
                obj.Selected = [];
            else
                obj.Selected = name;
            end
            for i = 1:numel(obj.Branches)
                branch = obj.Branches{i};
                if ~isgraphics(branch.handle)
                    continue;
                end
                metadata = obj.lineMetadata(branch.handle);
                obj.updateLineWidth(branch, metadata.BaseWidth);
            end
        end

        function style = getStyle(obj, name)
            branch = obj.liveBranch(name);
            style = obj.readStyle(branch.handle);
        end

        function setStyle(obj, name, style)
            if ~isstruct(style) || ~isscalar(style)
                error('SLIP_StatePlot_Quad:Style', 'Style must be a scalar struct.');
            end
            branch = obj.liveBranch(name);
            fields = fieldnames(style);
            if isempty(fields)
                return;
            end
            updated = obj.readStyle(branch.handle);
            for i = 1:numel(fields)
                field = fields{i};
                value = style.(field);
                switch field
                    case 'Color'
                        if ~isnumeric(value) || ~isreal(value) || ~isequal(size(value), [1 3]) || ...
                                ~all(value >= 0 & value <= 1)
                            error('SLIP_StatePlot_Quad:Style', 'Color must be a 1x3 RGB vector in [0, 1].');
                        end
                        updated.Color = full(double(value));
                    case 'LineStyle'
                        isText = (ischar(value) && isrow(value)) || (isstring(value) && isscalar(value));
                        if ~isText || ~any(strcmp(value, {'-', '--', ':', '-.'}))
                            error('SLIP_StatePlot_Quad:Style', 'LineStyle must be ''-'', ''--'', '':'', or ''-.''.');
                        end
                        updated.LineStyle = char(value);
                    case 'LineWidth'
                        if ~isnumeric(value) || ~isreal(value) || ~isscalar(value) || ...
                                ~isfinite(value) || value < 0.5 || value > 10
                            error('SLIP_StatePlot_Quad:Style', 'LineWidth must be finite and in [0.5, 10].');
                        end
                        updated.LineWidth = full(double(value));
                    otherwise
                        error('SLIP_StatePlot_Quad:Style', 'Unknown style field ''%s''.', field);
                end
            end
            obj.applyStyle(branch, updated);
            obj.Styles(char(branch.filename)) = updated;
        end

        function resetStyle(obj, name)
            branch = obj.liveBranch(name);
            metadata = obj.lineMetadata(branch.handle);
            if isfield(metadata, 'DefaultStyle')
                style = metadata.DefaultStyle;
            else
                [color, lineStyle] = SLIP_StatePlot_Quad.BranchStyle(branch.results);
                style = struct('Color', color, 'LineStyle', lineStyle, 'LineWidth', 2);
            end
            obj.applyStyle(branch, style);
            key = char(branch.filename);
            if isKey(obj.Styles, key)
                remove(obj.Styles, key);
            end
        end

        function restoreStyle(obj, name)
            key = char(name);
            if isKey(obj.Styles, key)
                branch = obj.liveBranch(name);
                obj.applyStyle(branch, obj.Styles(key));
            end
        end

        function setAxisIndex(obj, index)
            obj.AxisIndex = index(:).';
        end

        function refresh(obj)
            k = obj.AxisIndex;
            for i = 1:numel(obj.Branches)
                branch = obj.Branches{i};
                h = branch.handle;
                if ~isgraphics(h)
                    continue;
                end
                metadata = obj.lineMetadata(h);
                if ~isfield(metadata, 'Breaks') || ...
                        numel(metadata.Breaks) ~= max(0, size(branch.results, 2) - 1)
                    metadata.Breaks = BranchBreaks(branch.results);
                end
                [points, metadata.Columns] = obj.plotCoordinates(branch.results, metadata.Breaks);
                set(h, 'XData', points(1, :), 'YData', points(2, :), 'ZData', points(3, :), ...
                    'UserData', metadata);
            end
            ax = obj.Axes;
            ax.XLabel.String = obj.AxisNames{k(1)};
            ax.YLabel.String = obj.AxisNames{k(2)};
            ax.ZLabel.String = obj.AxisNames{k(3)};
            ax.XLabel.Interpreter = 'latex';
            ax.YLabel.Interpreter = 'latex';
            ax.ZLabel.Interpreter = 'latex';
            ax.XLabel.FontSize = 15;
            ax.YLabel.FontSize = 15;
            ax.ZLabel.FontSize = 15;
        end

        function p = coordinates(obj, X)
            k = obj.AxisIndex;
            p = [X(k(1)), X(k(2)), X(k(3))];
        end

        function [best, nearestIndex, position] = nearest(obj, point, preferredHandle)
            best = []; nearestIndex = []; position = [];
            if isempty(obj.Branches)
                return;
            end
            ax = obj.Axes;
            xScale = max(diff(ax.XLim), eps);
            yScale = max(diff(ax.YLim), eps);
            zScale = max(diff(ax.ZLim), eps);
            bestDistance = inf;
            candidates = 1:numel(obj.Branches);
            if nargin >= 3 && ~isempty(preferredHandle)
                preferred = obj.findHandle(preferredHandle);
                if ~isempty(preferred)
                    candidates = preferred;
                end
            end
            for i = candidates
                h = obj.Branches{i}.handle;
                if ~isgraphics(h)
                    continue;
                end
                xData = h.XData(:);
                yData = h.YData(:);
                zData = h.ZData(:);
                if isempty(xData)
                    continue;
                end
                metadata = h.UserData;
                columns = 1:numel(xData);
                if isstruct(metadata) && isscalar(metadata) && isfield(metadata, 'Columns') && ...
                        numel(metadata.Columns) == numel(xData)
                    columns = metadata.Columns;
                end
                distances = ((xData - point(1)) ./ xScale).^2 + ...
                    ((yData - point(2)) ./ yScale).^2 + ...
                    ((zData - point(3)) ./ zScale).^2;
                distances(~isfinite(distances) | isnan(columns(:))) = inf;
                [minDistance, k] = min(distances);
                if minDistance < bestDistance
                    bestDistance = minDistance;
                    best = i;
                    nearestIndex = columns(k);
                    position = [xData(k), yData(k), zData(k)];
                end
            end
        end
    end

    methods (Static)
        function [color, lineStyle] = BranchStyle(results)
            [~, ~, color] = Gait_Identification(results);
            lineStyle = '-';
        end
    end

    methods (Access = private)
        function [points, columns] = plotCoordinates(obj, results, breaks)
            n = size(results, 2);
            offsets = [0, cumsum(breaks)];
            columns = nan(1, n + nnz(breaks));
            columns((1:n) + offsets(1:n)) = 1:n;
            valid = ~isnan(columns);
            points = nan(3, numel(columns));
            points(:, valid) = results(obj.AxisIndex, columns(valid));
        end

        function metadata = lineMetadata(~, h)
            metadata = h.UserData;
            if ~isstruct(metadata) || ~isscalar(metadata)
                metadata = struct();
            end
            if ~isfield(metadata, 'BaseWidth')
                metadata.BaseWidth = 2;
            end
        end

        function branch = liveBranch(obj, name)
            i = obj.find(name);
            if isempty(i) || ~isgraphics(obj.Branches{i}.handle)
                error('SLIP_StatePlot_Quad:UnknownBranch', 'No plotted branch named ''%s''.', name);
            end
            branch = obj.Branches{i};
        end

        function style = readStyle(obj, h)
            metadata = obj.lineMetadata(h);
            style = struct('Color', h.Color, 'LineStyle', h.LineStyle, 'LineWidth', metadata.BaseWidth);
        end

        function applyStyle(obj, branch, style)
            h = branch.handle;
            metadata = obj.lineMetadata(h);
            metadata.BaseWidth = style.LineWidth;
            set(h, 'Color', style.Color, 'LineStyle', style.LineStyle, 'UserData', metadata);
            obj.updateLineWidth(branch, style.LineWidth);
        end

        function updateLineWidth(obj, branch, baseWidth)
            selected = ~isempty(obj.Selected) && strcmp(obj.Selected, branch.filename);
            branch.handle.LineWidth = baseWidth + 3 * selected;
        end

        function lineClicked(obj, src, event)
            if ~isempty(obj.LineClickFcn)
                obj.LineClickFcn(src, event);
            end
        end
    end
end
