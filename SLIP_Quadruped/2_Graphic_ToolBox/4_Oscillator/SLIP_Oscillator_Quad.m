classdef SLIP_Oscillator_Quad < OutputCLASS
%SLIP_OSCILLATOR_QUAD Footfall phases of one solution as four leg cycles.
%   OBJ = SLIP_Oscillator_Quad(AX, OPTIONS) draws on the axes AX (axes or
%   uiaxes) one circle per leg (FL, FR top; BL, BR bottom). For a solution
%   X (22x1 or longer; event timings X(14:21), period X(22)) each circle
%   shows the touchdown (red) and liftoff (blue) phase of its leg, relative
%   to the FR touchdown at the top, the stance phase shaded, and the phases
%   as text. Legs that move in step (timings within 0.02) are coloured:
%   front pair, back pair, or yellow for a front/back pair.
%   OPTIONS fields: Position (10, centre offset of a circle), Radius (4),
%   LineWidth (1.5).
%
%   obj = obj.update(X)   show the solution X
%   obj = obj.clear()     empty axes (title only)
%
%   See OscillatorPlot for a stand-alone window along a branch.

    properties
        Axes
        Position = 10
        Radius = 4
        LineWidth = 1.5
        Handles = struct()
    end

    methods
        function obj = SLIP_Oscillator_Quad(ax, options)
            obj.slowDown = 0;
            obj.rate = 0.05;
            if nargin < 2 || isempty(options), options = struct(); end
            if isfield(options, 'Position'), obj.Position = options.Position; end
            if isfield(options, 'Radius'), obj.Radius = options.Radius; end
            if isfield(options, 'LineWidth'), obj.LineWidth = options.LineWidth; end
            obj.Axes = ax;
            p = obj.Position;
            title(ax, 'Oscillator Cycles');
            axis(ax, [-2*p 2*p -2*p 2*p]);
            pbaspect(ax, [1 1 1]);
            ax.XTick = [];
            ax.YTick = [];
            ax.Box = 'on';
            hold(ax, 'on');
        end

        function obj = clear(obj)
            obj.Handles = struct();
            ax = obj.Axes;
            if ~isgraphics(ax)
                return;
            end
            p = obj.Position;
            cla(ax);
            title(ax, 'Oscillator Cycles');
            xlim(ax, [-2*p 2*p]);
            ylim(ax, [-2*p 2*p]);
            pbaspect(ax, [1 1 1]);
            ax.XTick = [];
            ax.YTick = [];
            ax.Box = 'on';
            hold(ax, 'on');
        end

        function obj = update(obj, solution)
            if ~isfield(obj.Handles, 'FR') || ~isgraphics(obj.Handles.FR.Cycle)
                obj = obj.initialize();
            end
            [cFR, cFL, cBL, cBR] = SLIP_Oscillator_Quad.Colors(solution);
            obj.setLeg(obj.Handles.FR, 'FR', solution, cFR);
            obj.setLeg(obj.Handles.FL, 'FL', solution, cFL);
            obj.setLeg(obj.Handles.BL, 'BL', solution, cBL);
            obj.setLeg(obj.Handles.BR, 'BR', solution, cBR);
        end
    end

    methods (Access = private)
        function obj = initialize(obj)
            ax = obj.Axes;
            p = obj.Position;
            cla(ax);
            title(ax, 'Oscillator Cycles');
            xlim(ax, [-2*p 2*p]);
            ylim(ax, [-2*p 2*p]);
            pbaspect(ax, [1 1 1]);
            ax.XTick = [];
            ax.YTick = [];
            ax.Box = 'on';
            hold(ax, 'on');
            plot(ax, [0 0], [-2*p 2*p], ...
                '-', 'LineWidth', 0.5*obj.LineWidth, 'Color', [0 0 0], 'HitTest', 'off');
            plot(ax, [-2*p 2*p], [0 0], ...
                '-', 'LineWidth', 0.5*obj.LineWidth, 'Color', [0 0 0], 'HitTest', 'off');
            obj.Handles = struct();
            obj.Handles.FR = obj.createLeg('FR');
            obj.Handles.FL = obj.createLeg('FL');
            obj.Handles.BL = obj.createLeg('BL');
            obj.Handles.BR = obj.createLeg('BR');
            legNames = {'FL', 'FR', 'BL', 'BR'};
            for k = 1:numel(legNames)
                legCenter = obj.center(legNames{k});
                text(ax, legCenter(1), legCenter(2)+1.35*obj.Radius, ...
                    legNames{k}, 'HorizontalAlignment', 'center', ...
                    'FontSize', ax.Title.FontSize, 'FontWeight', 'bold', ...
                    'HitTest', 'off');
            end
        end

        function leg = createLeg(obj, name)
            ax = obj.Axes;
            r = obj.Radius;
            w = obj.LineWidth;
            c = obj.center(name);
            theta = linspace(0, 2*pi, 500);
            leg.Cycle = plot(ax, r*cos(theta)+c(1), r*sin(theta)+c(2), ...
                'Color', [0 0 0], 'LineWidth', w, 'HitTest', 'off');
            leg.Base = plot(ax, [c(1) c(1)], [c(2) c(2)+r], '--', 'Color', [0.8 0.8 0.8], ...
                'LineWidth', w, 'HitTest', 'off');
            leg.Stance = patch(ax, NaN, NaN, [0.8 0.8 0.8], ...
                'EdgeColor', 'none', 'HitTest', 'off');
            leg.TD = plot(ax, c(1), c(2), 'r-', 'LineWidth', w, 'HitTest', 'off');
            leg.LO = plot(ax, c(1), c(2), 'b-', 'LineWidth', w, 'HitTest', 'off');
            leg.TextTD = text(ax, c(1)-0.8*r, c(2)-1.5*r, '', 'FontSize', 10, 'HitTest', 'off');
            leg.TextLO = text(ax, c(1)-0.8*r, c(2)-2.2*r, '', 'FontSize', 10, 'HitTest', 'off');
        end

        function c = center(obj, name)
            p = obj.Position;
            switch name
                case 'FR', c = [p p];
                case 'FL', c = [-p p];
                case 'BL', c = [-p -p];
                otherwise, c = [p -p];
            end
        end

        function setLeg(obj, leg, name, solution, color)
            switch name
                case 'FR', timingIndices = [20 21];
                case 'FL', timingIndices = [16 17];
                case 'BL', timingIndices = [14 15];
                otherwise, timingIndices = [18 19];
            end
            r = obj.Radius;
            c = obj.center(name);
            phaseOffset = 2*pi*solution(20)/solution(22);
            alphaTD = 2*pi*solution(timingIndices(1))/solution(22) + phaseOffset;
            alphaLO = 2*pi*solution(timingIndices(2))/solution(22) + phaseOffset;
            leg.Cycle.Color = color;
            leg.TD.XData = [c(1), c(1)+r*cos(alphaTD)];
            leg.TD.YData = [c(2), c(2)+r*sin(alphaTD)];
            leg.LO.XData = [c(1), c(1)+r*cos(alphaLO)];
            leg.LO.YData = [c(2), c(2)+r*sin(alphaLO)];
            arcStart = mod(alphaTD, 2*pi);
            arcEnd = mod(alphaLO, 2*pi);
            if arcEnd < arcStart, arcEnd = arcEnd + 2*pi; end
            arc = linspace(arcStart, arcEnd, 100);
            leg.Stance.XData = [c(1), c(1)+r*cos(arc), c(1)];
            leg.Stance.YData = [c(2), c(2)+r*sin(arc), c(2)];
            leg.TextTD.String = sprintf('%s TD: %.2f', name, solution(timingIndices(1))/solution(22));
            leg.TextLO.String = sprintf('%s LO: %.2f', name, solution(timingIndices(2))/solution(22));
        end
    end

    methods (Static)
        function [cFR, cFL, cBL, cBR] = Colors(solution)
            % legs whose touchdown and liftoff times agree within 0.02
            s = solution;
            cFR = [0 0 0]; cFL = [0 0 0]; cBL = [0 0 0]; cBR = [0 0 0];
            if abs(s(20)-s(16)) < .02 && abs(s(21)-s(17)) < .02, cFL = [.929 .694 .125]; cFR = cFL; end
            if abs(s(14)-s(18)) < .02 && abs(s(15)-s(19)) < .02, cBR = [.85 .325 .098]; cBL = cBR; end
            if abs(s(20)-s(14)) < .02 && abs(s(21)-s(15)) < .02, cFR = [1 1 0]; cBL = cFR; end
            if abs(s(20)-s(18)) < .02 && abs(s(21)-s(19)) < .02, cFR = [1 1 0]; cBR = cFR; end
            if abs(s(16)-s(14)) < .02 && abs(s(17)-s(15)) < .02, cFL = [1 1 0]; cBL = cFL; end
            if abs(s(16)-s(18)) < .02 && abs(s(17)-s(19)) < .02, cFL = [1 1 0]; cBR = cFL; end
        end
    end
end
