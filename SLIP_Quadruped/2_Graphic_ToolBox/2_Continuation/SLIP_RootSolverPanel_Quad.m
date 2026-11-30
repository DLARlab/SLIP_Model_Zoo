classdef SLIP_RootSolverPanel_Quad < handle
%SLIP_ROOTSOLVERPANEL_QUAD fsolve settings for solving one periodic orbit.
%   P = SLIP_RootSolverPanel_Quad(PARENT, CALLBACKS) builds in PARENT (a
%   panel) the Numerical Settings of the GUI's Solve tab: Algorithm,
%   Display, MaxFunEvals, MaxIter, TolFun, TolX, ScaleProblem, UseParallel
%   (defaults of RootSolverOptions_Quadruped_v2). CALLBACKS.ChangedFcn() is
%   called after a setting changed.
%
%   [NUMOPTS, S] = P.options()  optimset options (RootSolverOptions_Quadruped_v2);
%                               the bounded values are shown in the fields
%   S = P.settings()            the settings as shown
%   S = P.snapshot(NUMOPTS)     the settings with OptionsStruct = NUMOPTS (stored
%                               with a solved seed)

    properties (SetAccess = private)
        AlgorithmDropdown
        DisplayDropdown
        MaxFunEvalsInput
        MaxIterInput
        TolFunInput
        TolXInput
        ScaleProblemDropdown
        UseParallelDropdown
    end

    properties
        Callbacks = struct()
    end

    methods
        function obj = SLIP_RootSolverPanel_Quad(parent, callbacks)
            if nargin >= 2 && ~isempty(callbacks), obj.Callbacks = callbacks; end
            g = uigridlayout(parent, [8, 3]);
            g.RowHeight = {'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit'};
            g.ColumnWidth = {'fit', '0.8x', '0.2x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            g.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;
            changed = @(~, ~) obj.changed();

            obj.AlgorithmDropdown = obj.row(g, 1, 'Algorithm', @() uidropdown(g, ...
                'Items', {'levenberg-marquardt', 'trust-region-dogleg'}, ...
                'Value', 'levenberg-marquardt', 'ValueChangedFcn', changed));
            obj.DisplayDropdown = obj.row(g, 2, 'Display', @() uidropdown(g, ...
                'Items', {'iter', 'off', 'final'}, ...
                'Value', 'off', 'ValueChangedFcn', changed));
            obj.MaxFunEvalsInput = obj.row(g, 3, 'MaxFunEvals', @() uieditfield(g, 'numeric', ...
                'RoundFractionalValues', 'on', 'Value', 15000, 'LowerLimit', 1, 'ValueChangedFcn', changed));
            obj.MaxIterInput = obj.row(g, 4, 'MaxIter', @() uieditfield(g, 'numeric', ...
                'RoundFractionalValues', 'on', 'Value', 3000, 'LowerLimit', 1, 'ValueChangedFcn', changed));
            obj.TolFunInput = obj.row(g, 5, 'TolFun', @() uieditfield(g, 'numeric', ...
                'Value', 1e-9, 'LowerLimit', 0, 'ValueChangedFcn', changed));
            obj.TolXInput = obj.row(g, 6, 'TolX', @() uieditfield(g, 'numeric', ...
                'Value', 1e-12, 'LowerLimit', 0, 'ValueChangedFcn', changed));
            obj.ScaleProblemDropdown = obj.row(g, 7, 'ScaleProblem', @() uidropdown(g, ...
                'Items', {'jacobian', 'none'}, ...
                'Value', 'jacobian', 'ValueChangedFcn', changed));
            obj.UseParallelDropdown = obj.row(g, 8, 'UseParallel', @() uidropdown(g, ...
                'Items', {'false', 'true'}, ...
                'Value', 'false', 'ValueChangedFcn', changed));
        end

        function s = settings(obj)
            s = struct( ...
                'Algorithm', char(obj.AlgorithmDropdown.Value), ...
                'ScaleProblem', char(obj.ScaleProblemDropdown.Value), ...
                'Display', char(obj.DisplayDropdown.Value), ...
                'MaxFunEvals', obj.MaxFunEvalsInput.Value, ...
                'MaxIter', obj.MaxIterInput.Value, ...
                'UseParallel', strcmpi(obj.UseParallelDropdown.Value, 'true'), ...
                'TolFun', obj.TolFunInput.Value, ...
                'TolX', obj.TolXInput.Value);
        end

        function [numOPTS, s] = options(obj)
            [numOPTS, s] = RootSolverOptions_Quadruped_v2(obj.settings());
            obj.MaxFunEvalsInput.Value = s.MaxFunEvals;
            obj.MaxIterInput.Value = s.MaxIter;
            obj.TolFunInput.Value = s.TolFun;
            obj.TolXInput.Value = s.TolX;
        end

        function s = snapshot(obj, numOPTS)
            s = struct( ...
                'Algorithm', char(obj.AlgorithmDropdown.Value), ...
                'Display', char(obj.DisplayDropdown.Value), ...
                'MaxFunEvals', obj.MaxFunEvalsInput.Value, ...
                'MaxIter', obj.MaxIterInput.Value, ...
                'TolFun', obj.TolFunInput.Value, ...
                'TolX', obj.TolXInput.Value, ...
                'ScaleProblem', char(obj.ScaleProblemDropdown.Value), ...
                'UseParallel', strcmpi(obj.UseParallelDropdown.Value, 'true'), ...
                'OptionsStruct', numOPTS);
        end
    end

    methods (Access = private)
        function control = row(~, g, rowIndex, labelText, makeControl)
            l = uilabel(g, 'Text', labelText);
            l.Layout.Row = rowIndex;
            l.Layout.Column = 1;
            control = makeControl();
            control.Layout.Row = rowIndex;
            control.Layout.Column = 2;
        end

        function changed(obj)
            if isfield(obj.Callbacks, 'ChangedFcn') && ~isempty(obj.Callbacks.ChangedFcn)
                obj.Callbacks.ChangedFcn();
            else
                obj.options();
            end
        end
    end
end
