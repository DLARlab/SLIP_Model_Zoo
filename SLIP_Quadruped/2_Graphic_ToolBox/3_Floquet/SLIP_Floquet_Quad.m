classdef SLIP_Floquet_Quad < OutputCLASS
%SLIP_FLOQUET_QUAD Floquet multipliers of a branch: unit circle and trace.
%   OBJ = SLIP_Floquet_Quad(UNITAXES, TRACEAXES, OPTIONS) draws on two axes
%   (axes or uiaxes):
%     UNITAXES   the 8 multipliers of the current branch column in the
%                complex plane, with the unit circle and +1/-1 marked; the
%                family-tangent multiplier (= 1 along the whole branch) is
%                drawn hollow (SLIP_UnitCircle_Quad)
%     TRACEAXES  along the branch (column index): distance of the other
%                multipliers to +1 and to the unit circle (log scale), the
%                detected crossings and the current index
%                (SLIP_MultiplierTrace_Quad)
%   OPTIONS fields: AxisMode 'unit-circle' (default) | 'fit',
%   SelectFcn  function handle called with a column index when the trace
%   is clicked.
%
%   obj = obj.setData(FLOQUET_RESULTS, COUNT)  FloquetAnalysis_Quadruped_v2
%         output for a branch of COUNT columns ([] = not analysed)
%   obj = obj.update(INDEX)                     show column INDEX
%   obj = obj.clear(MESSAGE)                    guides only, with a message
%   obj = obj.setAxisMode(MODE)
%   Graphics holds the graphics of both views (Message, Modes, Tangent,
%   Outside, Plus, Unit, Crossings, Cursor, TraceMessage).
%
%   Columns that were not analysed or were rejected show a note instead of
%   multipliers. See BUILD_PLAN_Poincare_Floquet_v2.md, Phase 5; FloquetPlot
%   opens a stored spectrum in a window of its own.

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
        UnitCircle         % SLIP_UnitCircle_Quad
        Trace              % SLIP_MultiplierTrace_Quad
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
            obj.UnitCircle = SLIP_UnitCircle_Quad(obj.UnitAxes, struct('AxisMode', obj.AxisMode));
            obj.Trace = SLIP_MultiplierTrace_Quad(obj.TraceAxes, struct('SelectFcn', obj.SelectFcn));
            obj = obj.collectGraphics();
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
            bifurcations = [];
            if isfield(floquetResults, 'bifurcations')
                bifurcations = floquetResults.bifurcations;
            end
            obj.Trace = obj.Trace.update(dPlus, dUnit, bifurcations);
            obj = obj.collectGraphics();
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
            obj.Trace = obj.Trace.setCursor(index);
            obj.UnitCircle.AxisMode = obj.AxisMode;
            lambda = obj.ColumnMultipliers(index);
            if isempty(lambda)
                note = '';
                if ~isempty(obj.Data)
                    note = sprintf('Column %d: %s', index, obj.ColumnNote(index));
                end
                obj.UnitCircle = obj.UnitCircle.showNote(sprintf('Index %d', index), note);
                return;
            end
            obj.UnitCircle = obj.UnitCircle.update(lambda, ...
                sprintf('Index %d   max|\\lambda| = %.4g', index, max(abs(lambda))));
        end
    end

    methods (Access = private)
        function obj = collectGraphics(obj)
            % one struct of the graphics of both views (the handles are shared)
            g = obj.UnitCircle.Graphics;
            t = obj.Trace.Graphics;
            names = fieldnames(t);
            for i = 1:numel(names), g.(names{i}) = t.(names{i}); end
            obj.Graphics = g;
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
    end
end
