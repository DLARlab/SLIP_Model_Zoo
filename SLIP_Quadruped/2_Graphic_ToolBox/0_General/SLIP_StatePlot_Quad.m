classdef SLIP_StatePlot_Quad < handle
%SLIP_STATEPLOT_QUAD Branches of periodic solutions in state space.
%   VIEW = SLIP_StatePlot_Quad(AX, OPTIONS) draws on the axes AX (axes or
%   uiaxes) one line per branch (RESULTS, 29xN: one solution per column)
%   through three of the 13 states, AxisIndex (default [1 5 2]: dx, dphi,
%   y; names in AxisNames). Lines are coloured and dashed by gait
%   (Gait_Identification); the selected branch is drawn thicker.
%   OPTIONS fields: Title ('Plottings of Periodic Solutions'),
%   LineClickFcn (@(line, event), called when a branch line is clicked).
%
%   Branches                      listed branches: cell of structs with at
%                                 least filename, results, handle
%   h = VIEW.plotBranch(RESULTS, COLOR, LINESTYLE)   draw a branch line
%   VIEW.addBranch(RECORD)        list a branch (RECORD.handle from plotBranch)
%   VIEW.removeBranch(K), VIEW.clearBranches()   delete lines and records
%   k = VIEW.find(NAME), k = VIEW.findHandle(LINE)
%   VIEW.select(NAME)             NAME thick (5), the others 2; [] = none
%   VIEW.setAxisIndex([X Y Z])    choose the states; VIEW.refresh() redraws
%   P = VIEW.coordinates(X)       [x y z] of a solution X
%   [K, INDEX, POSITION] = VIEW.nearest(POINT, LINE)   branch point nearest
%                                 to POINT, distances scaled by the axis
%                                 limits; LINE (optional) restricts the search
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
            ax.Title.String = options.Title;
            ax.XLabel.Interpreter = 'latex';
            ax.YLabel.Interpreter = 'latex';
            ax.ZLabel.Interpreter = 'latex';
            ax.View = [0, 90];
            hold(ax, 'on');
        end

        function h = plotBranch(obj, results, color, lineStyle)
            if nargin < 3 || isempty(color)
                [color, lineStyle] = SLIP_StatePlot_Quad.BranchStyle(results);
            end
            k = obj.AxisIndex;
            h = plot3(obj.Axes, results(k(1), :), results(k(2), :), results(k(3), :), ...
                'LineWidth', 2, 'Color', color, 'LineStyle', lineStyle, ...
                'ButtonDownFcn', @(src, event) obj.lineClicked(src, event));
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
                if ~isgraphics(obj.Branches{i}.handle)
                    continue;
                end
                if ~isempty(name) && strcmp(obj.Branches{i}.filename, name)
                    obj.Branches{i}.handle.LineWidth = 5;
                else
                    obj.Branches{i}.handle.LineWidth = 2;
                end
            end
        end

        function setAxisIndex(obj, index)
            obj.AxisIndex = index(:).';
        end

        function refresh(obj)
            k = obj.AxisIndex;
            for i = 1:numel(obj.Branches)
                data = obj.Branches{i}.results;
                if ~isgraphics(obj.Branches{i}.handle)
                    continue;
                end
                obj.Branches{i}.handle.XData = data(k(1), :);
                obj.Branches{i}.handle.YData = data(k(2), :);
                obj.Branches{i}.handle.ZData = data(k(3), :);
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
                distances = ((xData - point(1)) ./ xScale).^2 + ...
                    ((yData - point(2)) ./ yScale).^2 + ...
                    ((zData - point(3)) ./ zScale).^2;
                [minDistance, k] = min(distances);
                if minDistance < bestDistance
                    bestDistance = minDistance;
                    best = i;
                    nearestIndex = k;
                    position = [xData(k), yData(k), zData(k)];
                end
            end
        end
    end

    methods (Access = private)
        function lineClicked(obj, src, event)
            if ~isempty(obj.LineClickFcn)
                obj.LineClickFcn(src, event);
            end
        end
    end

    methods (Static)
        function [color, lineStyle] = BranchStyle(results)
            [~, ~, color, lineStyle] = Gait_Identification(results);
        end
    end
end
