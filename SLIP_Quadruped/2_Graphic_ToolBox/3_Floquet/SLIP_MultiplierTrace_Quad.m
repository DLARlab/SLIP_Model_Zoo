classdef SLIP_MultiplierTrace_Quad < OutputCLASS
%SLIP_MULTIPLIERTRACE_QUAD Floquet multipliers along a branch: distance to +1 and to the circle.
%   OBJ = SLIP_MultiplierTrace_Quad(AX, OPTIONS) draws on the axes AX, over
%   the column index of a branch (log scale), the distance of the
%   multipliers to +1 and to the unit circle, the detected crossings and a
%   cursor. OPTIONS field SelectFcn: called with a column index when the
%   axes are clicked.
%
%   obj = obj.update(DPLUS, DUNIT, BIFURCATIONS)  the two distances (1xN,
%           NaN where not analysed; SLIP_Floquet_Quad.Distances) and the
%           crossings (FloquetAnalysis_Quadruped_v2 bifurcations: type '+1'
%           filled down-triangle, '-1' up-triangle, complex diamond)
%   obj = obj.setCursor(INDEX)
%   obj = obj.clear(MESSAGE)
%   Used by SLIP_Floquet_Quad (with SLIP_UnitCircle_Quad).

    properties
        Axes
        SelectFcn = []
        Graphics = struct()
    end

    methods
        function obj = SLIP_MultiplierTrace_Quad(ax, options)
            obj.slowDown = 0;
            obj.rate = 0.05;
            if nargin < 2 || isempty(options), options = struct(); end
            if isfield(options, 'SelectFcn'), obj.SelectFcn = options.SelectFcn; end
            obj.Axes = ax;
            obj = obj.clear('');
        end

        function obj = clear(obj, message)
            if nargin < 2, message = ''; end
            ax = obj.Axes;
            colors = SLIP_Floquet_Quad.ModeColors;
            ink = SLIP_Floquet_Quad.Ink;
            cla(ax); hold(ax, 'on');
            ax.YScale = 'log';
            g.Plus = plot(ax, NaN, NaN, '-', 'Color', colors(1,:), 'LineWidth', 1.3, 'HitTest', 'off');
            g.Unit = plot(ax, NaN, NaN, '-', 'Color', colors(2,:), 'LineWidth', 1.1, 'HitTest', 'off');
            g.Crossings = gobjects(0);
            g.Cursor = plot(ax, [1 1], [1e-12 1], '--', 'Color', ink, 'LineWidth', 1, 'HitTest', 'off');
            g.TraceMessage = text(ax, 0.5, 0.5, '', 'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                'FontSize', 9, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
            ax.YLim = [1e-8 1]; ax.XLim = [1 2]; ax.Box = 'on';
            ax.YGrid = 'on'; ax.XGrid = 'off';
            ax.YMinorGrid = 'off';
            xlabel(ax, 'index'); ylabel(ax, 'distance');
            legend(ax, [g.Plus g.Unit], {'|\lambda - 1|', '||\lambda| - 1|'}, 'Location', 'southeast', ...
                'Box', 'off', 'FontSize', 8, 'AutoUpdate', 'off');
            ax.ButtonDownFcn = @(src, ~) SLIP_MultiplierTrace_Quad.Clicked(src, obj.SelectFcn);
            obj.Graphics = g;
            obj.Graphics.TraceMessage.String = message;
        end

        function obj = update(obj, dPlus, dUnit, bifurcations)
            if nargin < 4, bifurcations = []; end
            count = numel(dPlus);
            x = 1:count;
            set(obj.Graphics.Plus, 'XData', x, 'YData', dPlus);
            set(obj.Graphics.Unit, 'XData', x, 'YData', dUnit);
            obj.Axes.XLim = [1 max(2, count)];
            finite = [dPlus(isfinite(dPlus)) dUnit(isfinite(dUnit))];
            if ~isempty(finite)
                obj.Axes.YLim = [max(min(finite)/3, 1e-12) max(max(finite)*3, 1e-2)];
            end
            obj = obj.drawCrossings(dPlus, bifurcations);
        end

        function obj = setCursor(obj, index)
            set(obj.Graphics.Cursor, 'XData', [index index], 'YData', obj.Axes.YLim);
        end
    end

    methods (Access = private)
        function obj = drawCrossings(obj, dPlus, bifurcations)
            ax = obj.Axes;
            ink = SLIP_Floquet_Quad.Ink;
            delete(obj.Graphics.Crossings(isgraphics(obj.Graphics.Crossings)));
            obj.Graphics.Crossings = gobjects(0);
            if isempty(bifurcations)
                return;
            end
            markers = struct('plus', 'v', 'minus', '^', 'complex', 'd');
            for b = bifurcations(:).'
                c = b.columns(1);
                switch b.type
                    case '+1', m = markers.plus; face = ink;
                    case '-1', m = markers.minus; face = 'none';
                    otherwise, m = markers.complex; face = 'none';
                end
                y = dPlus(min(c, numel(dPlus)));
                if ~isfinite(y), y = ax.YLim(1)*2; end
                obj.Graphics.Crossings(end+1) = plot(ax, mean(b.columns), y, m, 'MarkerSize', 7, ...
                    'MarkerEdgeColor', ink, 'MarkerFaceColor', face, 'HitTest', 'off');
            end
        end
    end

    methods (Static)
        function Clicked(ax, selectFcn)
            if isempty(selectFcn), return; end
            point = ax.CurrentPoint;
            selectFcn(round(point(1,1)));
        end
    end
end
