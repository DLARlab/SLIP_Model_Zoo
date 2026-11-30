classdef SLIP_SeedEditorPanel_Quad < handle
%SLIP_SEEDEDITORPANEL_QUAD Seed entries, edited one by one: states, timing, parameters.
%   P = SLIP_SeedEditorPanel_Quad(PANEL, CALLBACKS) builds in the uipanel
%   PANEL three tables (States (13), Timing (9), Parameters (7)) with the
%   columns Entry, Current (the seed) and Tune (editable). A Tune value
%   that is not a finite number is put back. CALLBACKS.EditedFcn() is called
%   after a valid edit.
%
%   P.show(X, PARA)            the seed X (22x1) and PARA (7x1), Tune = Current
%   P.clear()                  no seed ('n/a')
%   [S, T, Q] = P.tuned()      Tune columns (NaN where not a number)
%   SEED = P.apply(SEED)       SEED with the Tune values
%                              (ApplySeedEdits_Quadruped_v2)

    properties (SetAccess = private)
        StateTable
        TimingTable
        ParameterTable
    end

    properties
        Callbacks = struct()
    end

    properties (Constant)
        StateNames = {'dx', 'y', 'dy', 'phi', 'dphi', ...
            'alphaBL', 'dalphaBL', 'alphaFL', 'dalphaFL', ...
            'alphaBR', 'dalphaBR', 'alphaFR', 'dalphaFR'}
        TimingNames = {'tBL_TD', 'tBL_LO', 'tFL_TD', 'tFL_LO', ...
            'tBR_TD', 'tBR_LO', 'tFR_TD', 'tFR_LO', 'tAPEX'}
        ParameterNames = {'k_leg', 'k_swing', 'J_pitch', 'l_leg', ...
            'phi_neutral', 'l_b', 'k_r_leg'}
    end

    methods
        function obj = SLIP_SeedEditorPanel_Quad(panel, callbacks)
            if nargin >= 2 && ~isempty(callbacks), obj.Callbacks = callbacks; end
            g = uigridlayout(panel, [3, 1]);
            g.RowHeight = {'13x', '9x', '7x'};
            g.ColumnWidth = {'1x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
            titles = {'States (13)', 'Timing (9)', 'Parameters (7)'};
            names = {obj.StateNames, obj.TimingNames, obj.ParameterNames};
            tables = cell(1, 3);
            for i = 1:3
                p = uipanel(g, 'Title', titles{i});
                p.Layout.Row = i;
                p.Layout.Column = 1;
                tables{i} = obj.createTable(p, names{i});
            end
            obj.StateTable = tables{1};
            obj.TimingTable = tables{2};
            obj.ParameterTable = tables{3};
        end

        function show(obj, X, Para)
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.StateTable, obj.StateNames, X(1:13), X(1:13));
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.TimingTable, obj.TimingNames, X(14:22), X(14:22));
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.ParameterTable, obj.ParameterNames, Para, Para);
        end

        function clear(obj)
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.StateTable, obj.StateNames, [], []);
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.TimingTable, obj.TimingNames, [], []);
            SLIP_SeedEditorPanel_Quad.SetTableData(obj.ParameterTable, obj.ParameterNames, [], []);
        end

        function [stateValues, timingValues, parameterValues] = tuned(obj, parameterCount)
            if nargin < 2, parameterCount = 7; end
            stateValues = SLIP_SeedEditorPanel_Quad.ReadTune(obj.StateTable, 13);
            timingValues = SLIP_SeedEditorPanel_Quad.ReadTune(obj.TimingTable, 9);
            parameterValues = SLIP_SeedEditorPanel_Quad.ReadTune(obj.ParameterTable, parameterCount);
        end

        function seed = apply(obj, seed)
            [stateValues, timingValues, parameterValues] = obj.tuned(numel(seed.Para));
            seed = ApplySeedEdits_Quadruped_v2(seed, stateValues, timingValues, parameterValues);
        end
    end

    methods (Access = private)
        function tableHandle = createTable(obj, parentPanel, entryNames)
            tableGrid = uigridlayout(parentPanel, [1, 1]);
            tableGrid.RowHeight = {'1x'};
            tableGrid.ColumnWidth = {'1x'};
            tableGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            tableHandle = uitable(tableGrid, ...
                'ColumnName', {'Entry', 'Current', 'Tune'}, ...
                'ColumnEditable', [false false true], ...
                'ColumnFormat', {'char', 'char', 'numeric'}, ...
                'RowName', [], ...
                'CellEditCallback', @(src, event) obj.tableEdited(src, event));
            tableHandle.Layout.Row = 1;
            tableHandle.Layout.Column = 1;
            SLIP_SeedEditorPanel_Quad.SetTableData(tableHandle, entryNames, [], []);
        end

        function tableEdited(obj, src, event)
            if isempty(event.Indices) || event.Indices(2) ~= 3
                return;
            end
            newValue = event.NewData;
            if ~(isnumeric(newValue) && isscalar(newValue) && isfinite(newValue))
                tableData = src.Data;
                tableData{event.Indices(1), event.Indices(2)} = event.PreviousData;
                src.Data = tableData;
                return;
            end
            if isfield(obj.Callbacks, 'EditedFcn') && ~isempty(obj.Callbacks.EditedFcn)
                obj.Callbacks.EditedFcn();
            end
        end
    end

    methods (Static)
        function SetTableData(tableHandle, entryNames, currentValues, tunedValues)
            rowCount = numel(entryNames);
            data = cell(rowCount, 3);
            for i = 1:rowCount
                data{i, 1} = entryNames{i};
                if isempty(currentValues)
                    data{i, 2} = 'n/a';
                else
                    data{i, 2} = sprintf('%.6g', currentValues(i));
                end
                if isempty(tunedValues)
                    data{i, 3} = NaN;
                else
                    data{i, 3} = tunedValues(i);
                end
            end
            tableHandle.Data = data;
        end

        function values = ReadTune(tableHandle, entryCount)
            % Tune column; NaN where an entry is not a finite number
            values = NaN(entryCount, 1);
            if isempty(tableHandle) || ~isgraphics(tableHandle)
                return;
            end
            tableData = tableHandle.Data;
            if isempty(tableData)
                return;
            end
            for i = 1:min(entryCount, size(tableData, 1))
                candidate = tableData{i, 3};
                if isnumeric(candidate) && isscalar(candidate) && isfinite(candidate)
                    values(i) = candidate;
                end
            end
        end
    end
end
