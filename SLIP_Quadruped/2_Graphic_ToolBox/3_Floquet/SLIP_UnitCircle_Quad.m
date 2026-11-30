classdef SLIP_UnitCircle_Quad < OutputCLASS
%SLIP_UNITCIRCLE_QUAD Floquet multipliers of one periodic orbit on the unit circle.
%   OBJ = SLIP_UnitCircle_Quad(AX, OPTIONS) draws on the axes AX the complex
%   plane with the unit circle and +1 / -1 marked. OPTIONS field AxisMode:
%   'unit-circle' (default, |Re|, |Im| <= 1.3; multipliers outside are
%   counted in a note) or 'fit' (all multipliers in view).
%
%   obj = obj.update(LAMBDA, TITLE)  multipliers LAMBDA (8x1); the one
%           nearest +1 (the family tangent) is drawn hollow, the others in
%           the colours of SLIP_Floquet_Quad.ModeColors
%   obj = obj.showNote(TITLE, NOTE)  no multipliers; NOTE ('' keeps the message)
%   obj = obj.clear(MESSAGE)         guides only, with a message
%   obj = obj.setAxisMode(MODE)      takes effect at the next update
%   Used by SLIP_Floquet_Quad (with SLIP_MultiplierTrace_Quad).

    properties
        Axes
        AxisMode = 'unit-circle'
        Graphics = struct()
    end

    methods
        function obj = SLIP_UnitCircle_Quad(ax, options)
            obj.slowDown = 0;
            obj.rate = 0.05;
            if nargin < 2 || isempty(options), options = struct(); end
            if isfield(options, 'AxisMode'), obj.AxisMode = options.AxisMode; end
            obj.Axes = ax;
            obj = obj.clear('');
        end

        function obj = setAxisMode(obj, mode)
            obj.AxisMode = mode;
        end

        function obj = clear(obj, message)
            if nargin < 2, message = ''; end
            ax = obj.Axes;
            ink = SLIP_Floquet_Quad.Ink;
            cla(ax); hold(ax, 'on');
            theta = linspace(0, 2*pi, 361);
            plot(ax, cos(theta), sin(theta), '-', 'Color', SLIP_Floquet_Quad.Guide, 'LineWidth', 1, 'HitTest', 'off');
            plot(ax, [-10 10], [0 0], '-', 'Color', [0.85 0.85 0.85], 'LineWidth', 0.5, 'HitTest', 'off');
            plot(ax, [0 0], [-10 10], '-', 'Color', [0.85 0.85 0.85], 'LineWidth', 0.5, 'HitTest', 'off');
            plot(ax, [1 -1], [0 0], '+', 'Color', ink, 'MarkerSize', 9, 'LineWidth', 1, 'HitTest', 'off');
            text(ax, 1, -0.09, '+1', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
                'FontSize', 9, 'Color', ink, 'HitTest', 'off');
            text(ax, -1, -0.09, '-1', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
                'FontSize', 9, 'Color', ink, 'HitTest', 'off');
            g.Modes = scatter(ax, NaN, NaN, 46, [0 0 0], 'filled', 'MarkerEdgeColor', 'w', ...
                'LineWidth', 0.8, 'HitTest', 'off');
            g.Tangent = plot(ax, NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', ink, ...
                'MarkerFaceColor', 'none', 'LineWidth', 1.1, 'HitTest', 'off');
            g.Message = text(ax, 0, 0.45, '', 'HorizontalAlignment', 'center', 'FontSize', 9, ...
                'Color', [0.35 0.35 0.35], 'HitTest', 'off');
            g.Outside = text(ax, -1.25, -1.22, '', 'HorizontalAlignment', 'left', ...
                'VerticalAlignment', 'bottom', 'FontSize', 9, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
            ax.XLim = [-1.3 1.3]; ax.YLim = [-1.3 1.3];
            pbaspect(ax, [1 1 1]); ax.Box = 'on';
            ax.XGrid = 'off'; ax.YGrid = 'off';
            xlabel(ax, 'Re \lambda'); ylabel(ax, 'Im \lambda');
            title(ax, 'Floquet multipliers', 'FontWeight', 'normal');
            obj.Graphics = g;
            obj.Graphics.Message.String = message;
        end

        function obj = update(obj, lambda, titleText)
            obj.Graphics.Message.String = '';
            [~, t] = min(abs(lambda - 1));                  % family tangent
            others = setdiff(1:numel(lambda), t);
            set(obj.Graphics.Modes, 'XData', real(lambda(others)), 'YData', imag(lambda(others)), ...
                'CData', SLIP_Floquet_Quad.ModeColors(others, :));
            set(obj.Graphics.Tangent, 'XData', real(lambda(t)), 'YData', imag(lambda(t)));
            title(obj.Axes, titleText, 'FontWeight', 'normal');
            obj = obj.applyLimits(lambda);
        end

        function obj = showNote(obj, titleText, note)
            set(obj.Graphics.Modes, 'XData', NaN, 'YData', NaN);
            set(obj.Graphics.Tangent, 'XData', NaN, 'YData', NaN);
            obj.Graphics.Outside.String = '';
            if ~isempty(note)
                obj.Graphics.Message.String = note;
            end
            title(obj.Axes, titleText, 'FontWeight', 'normal');
            obj = obj.applyLimits([]);
        end
    end

    methods (Access = private)
        function obj = applyLimits(obj, lambda)
            ax = obj.Axes;
            lim = 1.3;
            outside = abs(lambda) > 1.25;
            if strcmp(obj.AxisMode, 'fit') && ~isempty(lambda)
                lim = max(1.3, 1.1*max(abs([real(lambda); imag(lambda)])));
                obj.Graphics.Outside.String = '';
            elseif any(outside)
                obj.Graphics.Outside.String = sprintf('%d outside, max |\\lambda| = %.3g', ...
                    nnz(outside), max(abs(lambda)));
            else
                obj.Graphics.Outside.String = '';
            end
            ax.XLim = [-lim lim]; ax.YLim = [-lim lim];
            obj.Graphics.Outside.Position = [-0.96*lim, -0.94*lim, 0];
        end
    end
end
