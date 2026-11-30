classdef SLIP_SeedNoisePanel_Quad < handle
%SLIP_SEEDNOISEPANEL_QUAD Random noise on a seed: mode, state and parameter levels.
%   P = SLIP_SeedNoisePanel_Quad(PARENT, CALLBACKS) builds in PARENT (a
%   panel) the Noise controls of the GUI's Solve tab: Noise Mode (Percent
%   or Absolute), State Noise, Parameter Noise and Apply Noise.
%   CALLBACKS: ChangedFcn() after a setting changed, ApplyFcn() on Apply Noise.
%
%   [X, PARA] = P.perturb(X, PARA)  the seed with noise (PerturbSeed_Quadruped_v2,
%                 states first, then parameters; timings wrapped, parameters bounded)
%   S = P.settings()              struct with Mode, StateNoise, ParameterNoise

    properties (SetAccess = private)
        ModeDropdown
        StateNoiseInput
        ParameterNoiseInput
        ApplyButton
    end

    properties
        Callbacks = struct()
    end

    methods
        function obj = SLIP_SeedNoisePanel_Quad(parent, callbacks)
            if nargin >= 2 && ~isempty(callbacks), obj.Callbacks = callbacks; end
            g = uigridlayout(parent, [4, 3]);
            g.RowHeight = {'fit', 'fit', 'fit', 'fit'};
            g.ColumnWidth = {'fit', '0.8x', '0.2x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Tool;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            g.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            l = uilabel(g, 'Text', 'Noise Mode');
            l.Layout.Row = 1; l.Layout.Column = 1;
            obj.ModeDropdown = uidropdown(g, ...
                'Items', {'Percent', 'Absolute'}, ...
                'Value', 'Percent', ...
                'ValueChangedFcn', @(~, ~) obj.call('ChangedFcn'));
            obj.ModeDropdown.Layout.Row = 1; obj.ModeDropdown.Layout.Column = 2;

            l = uilabel(g, 'Text', 'State Noise');
            l.Layout.Row = 2; l.Layout.Column = 1;
            obj.StateNoiseInput = uieditfield(g, 'numeric', 'Value', 0, ...
                'ValueChangedFcn', @(~, ~) obj.call('ChangedFcn'));
            obj.StateNoiseInput.Layout.Row = 2; obj.StateNoiseInput.Layout.Column = 2;

            l = uilabel(g, 'Text', 'Parameter Noise');
            l.Layout.Row = 3; l.Layout.Column = 1;
            obj.ParameterNoiseInput = uieditfield(g, 'numeric', 'Value', 0, ...
                'ValueChangedFcn', @(~, ~) obj.call('ChangedFcn'));
            obj.ParameterNoiseInput.Layout.Row = 3; obj.ParameterNoiseInput.Layout.Column = 2;

            obj.ApplyButton = uibutton(g, 'Text', 'Apply Noise', ...
                'ButtonPushedFcn', @(~, ~) obj.call('ApplyFcn'));
            obj.ApplyButton.Layout.Row = 4; obj.ApplyButton.Layout.Column = [1 2];
        end

        function s = settings(obj)
            s = struct('Mode', char(obj.ModeDropdown.Value), ...
                'StateNoise', obj.StateNoiseInput.Value, ...
                'ParameterNoise', obj.ParameterNoiseInput.Value);
        end

        function [X, Para] = perturb(obj, X, Para)
            s = obj.settings();
            X = EventTimingRegulation(PerturbSeed_Quadruped_v2(X, s.StateNoise, s.Mode));
            Para = EnforcePositiveParameters_Quadruped_v2(PerturbSeed_Quadruped_v2(Para, s.ParameterNoise, s.Mode));
        end
    end

    methods (Access = private)
        function call(obj, name)
            if isfield(obj.Callbacks, name) && ~isempty(obj.Callbacks.(name))
                obj.Callbacks.(name)();
            end
        end
    end
end
