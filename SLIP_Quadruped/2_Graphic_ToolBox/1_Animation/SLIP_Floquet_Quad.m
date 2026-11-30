classdef SLIP_Floquet_Quad < OutputCLASS
%SLIP_FLOQUET_QUAD Floquet multipliers of a branch: unit circle and trace.
%   OBJ = SLIP_Floquet_Quad(UNITAXES, TRACEAXES, OPTIONS) draws on two axes
%   (axes or uiaxes):
%     UNITAXES   the 8 multipliers of the current branch column in the
%                complex plane, with the unit circle and +1/-1 marked; the
%                family-tangent multiplier (= 1 along the whole branch) is
%                drawn hollow
%     TRACEAXES  along the branch (column index): distance of the other
%                multipliers to +1 and to the unit circle (log scale), the
%                detected crossings and the current index
%   OPTIONS fields: AxisMode 'unit-circle' (default) | 'fit',
%   SelectFcn  function handle called with a column index when the trace
%   is clicked.
%
%   obj = obj.setData(FLOQUET_RESULTS, COUNT)  FloquetAnalysis_Quadruped_v2
%         output for a branch of COUNT columns ([] = not analysed)
%   obj = obj.update(INDEX)                     show column INDEX
%   obj = obj.clear(MESSAGE)                    guides only, with a message
%   obj = obj.setAxisMode(MODE)
%
%   Columns that were not analysed or were rejected show a note instead of
%   multipliers. See BUILD_PLAN_Poincare_Floquet_v2.md, Phase 5.

    properties
        UnitAxes
        TraceAxes
        AxisMode = 'unit-circle'
        SelectFcn = []
        Data = []          % floquet_results or []
        Count = 0
        Index = 1
        Position = []      % branch column -> column of Data (0 = not analysed)
        Graphics = struct()
    end

    properties (Constant)
        % one colour per tracked mode, fixed order
        ModeColors = [0.145 0.490 0.878; 0.957 0.447 0.188; 0.000 0.722 0.580; ...
            0.949 0.651 0.000; 0.933 0.498 0.675; 0.000 0.541 0.090; ...
            0.416 0.298 0.886; 0.925 0.275 0.278];
        Ink = [0.10 0.10 0.10]
        Guide = [0.62 0.62 0.62]
    end

    methods
        function obj = SLIP_Floquet_Quad(unitAxes, traceAxes, options)
            obj.slowDown = 0;
            obj.rate = 0.05;
            if nargin < 3 || isempty(options), options = struct(); end
            if isfield(options, 'AxisMode'), obj.AxisMode = options.AxisMode; end
            if isfield(options, 'SelectFcn'), obj.SelectFcn = options.SelectFcn; end
            obj.UnitAxes = unitAxes;
            obj.TraceAxes = traceAxes;
            obj = obj.clear('');
        end

        function obj = setAxisMode(obj, mode)
            obj.AxisMode = mode;
            obj = obj.update(obj.Index);
        end

        function obj = clear(obj, message)
            if nargin < 2, message = ''; end
            obj.Data = []; obj.Count = 0; obj.Index = 1; obj.Position = [];
            obj = obj.initializeUnitCircle();
            obj = obj.initializeTrace();
            obj.Graphics.Message.String = message;
            obj.Graphics.TraceMessage.String = '';
            if ~isempty(message)
                obj.Graphics.TraceMessage.String = 'no spectrum';
            end
        end

        function obj = setData(obj, floquetResults, count)
            obj = obj.clear('');
            obj.Count = count;
            if isempty(floquetResults)
                obj.Graphics.Message.String = sprintf('No Floquet analysis\nfor this branch.\nPress Analyze.');
                obj.Graphics.TraceMessage.String = 'not analysed';
                obj.TraceAxes.XLim = [1 max(2, count)];
                return;
            end
            obj.Data = floquetResults;
            obj.Position = SLIP_Floquet_Quad.ColumnPositions(floquetResults, count);
            [dPlus, dUnit] = SLIP_Floquet_Quad.Distances(floquetResults, count);
            x = 1:count;
            set(obj.Graphics.Plus, 'XData', x, 'YData', dPlus);
            set(obj.Graphics.Unit, 'XData', x, 'YData', dUnit);
            obj.TraceAxes.XLim = [1 max(2, count)];
            finite = [dPlus(isfinite(dPlus)) dUnit(isfinite(dUnit))];
            if ~isempty(finite)
                obj.TraceAxes.YLim = [max(min(finite)/3, 1e-12) max(max(finite)*3, 1e-2)];
            end
            obj = obj.drawCrossings(dPlus);
            done = nnz(isfinite(dPlus));
            if done < count
                obj.Graphics.TraceMessage.String = sprintf('%d of %d columns analysed', done, count);
            end
        end

        function obj = update(obj, index)
            if obj.Count < 1
                return;
            end
            index = min(max(round(index), 1), obj.Count);
            obj.Index = index;
            set(obj.Graphics.Cursor, 'XData', [index index], 'YData', obj.TraceAxes.YLim);
            lambda = obj.ColumnMultipliers(index);
            if isempty(lambda)
                set(obj.Graphics.Modes, 'XData', NaN, 'YData', NaN);
                set(obj.Graphics.Tangent, 'XData', NaN, 'YData', NaN);
                obj.Graphics.Outside.String = '';
                if ~isempty(obj.Data)
                    obj.Graphics.Message.String = sprintf('Column %d: %s', index, obj.ColumnNote(index));
                end
                title(obj.UnitAxes, sprintf('Index %d', index), 'FontWeight', 'normal');
                obj = obj.applyLimits([]);
                return;
            end
            obj.Graphics.Message.String = '';
            [~, t] = min(abs(lambda - 1));                  % family tangent
            others = setdiff(1:numel(lambda), t);
            set(obj.Graphics.Modes, 'XData', real(lambda(others)), 'YData', imag(lambda(others)), ...
                'CData', obj.ModeColors(others, :));
            set(obj.Graphics.Tangent, 'XData', real(lambda(t)), 'YData', imag(lambda(t)));
            title(obj.UnitAxes, sprintf('Index %d   max|\\lambda| = %.4g', index, max(abs(lambda))), ...
                'FontWeight', 'normal');
            obj = obj.applyLimits(lambda);
        end
    end

    methods (Access = private)
        function obj = initializeUnitCircle(obj)
            ax = obj.UnitAxes;
            cla(ax); hold(ax, 'on');
            theta = linspace(0, 2*pi, 361);
            plot(ax, cos(theta), sin(theta), '-', 'Color', obj.Guide, 'LineWidth', 1, 'HitTest', 'off');
            plot(ax, [-10 10], [0 0], '-', 'Color', [0.85 0.85 0.85], 'LineWidth', 0.5, 'HitTest', 'off');
            plot(ax, [0 0], [-10 10], '-', 'Color', [0.85 0.85 0.85], 'LineWidth', 0.5, 'HitTest', 'off');
            plot(ax, [1 -1], [0 0], '+', 'Color', obj.Ink, 'MarkerSize', 9, 'LineWidth', 1, 'HitTest', 'off');
            text(ax, 1, -0.09, '+1', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
                'FontSize', 9, 'Color', obj.Ink, 'HitTest', 'off');
            text(ax, -1, -0.09, '-1', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
                'FontSize', 9, 'Color', obj.Ink, 'HitTest', 'off');
            g.Modes = scatter(ax, NaN, NaN, 46, [0 0 0], 'filled', 'MarkerEdgeColor', 'w', ...
                'LineWidth', 0.8, 'HitTest', 'off');
            g.Tangent = plot(ax, NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', obj.Ink, ...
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
            names = fieldnames(g);
            for i = 1:numel(names), obj.Graphics.(names{i}) = g.(names{i}); end
        end

        function obj = initializeTrace(obj)
            ax = obj.TraceAxes;
            cla(ax); hold(ax, 'on');
            ax.YScale = 'log';
            g.Plus = plot(ax, NaN, NaN, '-', 'Color', obj.ModeColors(1,:), 'LineWidth', 1.3, 'HitTest', 'off');
            g.Unit = plot(ax, NaN, NaN, '-', 'Color', obj.ModeColors(2,:), 'LineWidth', 1.1, 'HitTest', 'off');
            g.Crossings = gobjects(0);
            g.Cursor = plot(ax, [1 1], [1e-12 1], '--', 'Color', obj.Ink, 'LineWidth', 1, 'HitTest', 'off');
            g.TraceMessage = text(ax, 0.5, 0.5, '', 'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                'FontSize', 9, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
            ax.YLim = [1e-8 1]; ax.XLim = [1 2]; ax.Box = 'on';
            ax.YGrid = 'on'; ax.XGrid = 'off';
            ax.YMinorGrid = 'off';
            xlabel(ax, 'index'); ylabel(ax, 'distance');
            legend(ax, [g.Plus g.Unit], {'|\lambda - 1|', '||\lambda| - 1|'}, 'Location', 'southeast', ...
                'Box', 'off', 'FontSize', 8, 'AutoUpdate', 'off');
            ax.ButtonDownFcn = @(src, ~) SLIP_Floquet_Quad.TraceClicked(src, obj.SelectFcn);
            names = fieldnames(g);
            for i = 1:numel(names), obj.Graphics.(names{i}) = g.(names{i}); end
        end

        function obj = drawCrossings(obj, dPlus)
            ax = obj.TraceAxes;
            delete(obj.Graphics.Crossings(isgraphics(obj.Graphics.Crossings)));
            obj.Graphics.Crossings = gobjects(0);
            if ~isfield(obj.Data, 'bifurcations') || isempty(obj.Data.bifurcations)
                return;
            end
            markers = struct('plus', 'v', 'minus', '^', 'complex', 'd');
            for b = obj.Data.bifurcations(:).'
                c = b.columns(1);
                switch b.type
                    case '+1', m = markers.plus; face = obj.Ink;
                    case '-1', m = markers.minus; face = 'none';
                    otherwise, m = markers.complex; face = 'none';
                end
                y = dPlus(min(c, numel(dPlus)));
                if ~isfinite(y), y = ax.YLim(1)*2; end
                obj.Graphics.Crossings(end+1) = plot(ax, mean(b.columns), y, m, 'MarkerSize', 7, ...
                    'MarkerEdgeColor', obj.Ink, 'MarkerFaceColor', face, 'HitTest', 'off');
            end
        end

        function obj = applyLimits(obj, lambda)
            ax = obj.UnitAxes;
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

        function lambda = ColumnMultipliers(obj, index)
            lambda = [];
            F = obj.Data;
            if isempty(F) || index > numel(obj.Position) || obj.Position(index) == 0
                return;
            end
            j = obj.Position(index);
            if ~F.accepted(j), return; end
            lambda = F.multipliers(:, j);
            if any(~isfinite(lambda)), lambda = []; end
        end

        function note = ColumnNote(obj, index)
            F = obj.Data;
            note = 'not analysed';
            j = 0;
            if index <= numel(obj.Position), j = obj.Position(index); end
            if j > 0 && isfield(F, 'reasons') && j <= numel(F.reasons) && ~isempty(F.reasons{j})
                note = ['rejected (' F.reasons{j} ')'];
            end
        end
    end

    methods (Static)
        function [dPlus, dUnit] = Distances(F, count)
            % distance of the multipliers other than the family tangent to +1
            % and to the unit circle, per column (NaN where not analysed)
            dPlus = NaN(1, count); dUnit = NaN(1, count);
            position = SLIP_Floquet_Quad.ColumnPositions(F, count);
            for c = find(position > 0)
                j = position(c);
                if ~F.accepted(j), continue; end
                lambda = F.multipliers(:, j);
                if any(~isfinite(lambda)), continue; end
                [~, t] = min(abs(lambda - 1));
                lambda(t) = [];
                dPlus(c) = min(abs(lambda - 1));
                dUnit(c) = min(abs(abs(lambda) - 1));
            end
        end

        function position = ColumnPositions(F, count)
            % branch column -> column of F.multipliers (0 where not analysed)
            position = zeros(1, count);
            if isfield(F, 'indices') && ~isempty(F.indices)
                idx = F.indices(:).';
            else
                idx = 1:size(F.multipliers, 2);
            end
            k = find(idx >= 1 & idx <= count & idx == round(idx));
            position(idx(k)) = k;
        end

        function TraceClicked(ax, selectFcn)
            if isempty(selectFcn), return; end
            point = ax.CurrentPoint;
            selectFcn(round(point(1,1)));
        end
    end
end
