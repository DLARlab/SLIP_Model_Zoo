classdef SLIP_PlayerPanel_Quad < handle
%SLIP_PLAYERPANEL_QUAD The Play and Control panel of a branch player.
%   P = SLIP_PlayerPanel_Quad(PARENT, CALLBACKS, OPTIONS) builds the panel
%   'Play and Control' in the grid layout PARENT (set P.Panel.Layout.Row to
%   place it) with three rows:
%       Current Index   slider, index field, '/ count'
%       Playing Speed   Slow - slider (1 to 3) - Fast
%       Play, Pause, Reset, and a settings button if CALLBACKS.SettingsFcn is set
%   CALLBACKS (function handles, each optional):
%       IndexFcn(value)   slider moved or an index typed
%       SpeedFcn(value)   speed slider changed
%       PlayFcn(), PauseFcn(), ResetFcn(), SettingsFcn()
%   OPTIONS fields: Speed (2), PlayTooltip (none), SettingsText (gear),
%   SettingsTooltip ('Settings').
%
%   P.clear()                no branch: index 1 of 0
%   P.show(INDEX, COUNT)     index INDEX of a branch of COUNT columns
%   P.setSpeed(VALUE)
%   P.setEnable(INDEX, PLAY, PAUSE, RESET)   'on' / 'off': index slider and
%                            field, Play, Pause, Reset
%   P.setSettingsEnable(STATE)
%
%   The panel only shows and reports; SLIP_BranchPlayer_Quad holds the
%   index, the speed and the timer. Used by SLIP_OscillatorTab_Quad and
%   SLIP_FloquetTab_Quad (one player drives both).

    properties (SetAccess = private)
        Panel
        IndexSlider
        IndexInput
        TotalLabel
        SpeedSlider
        PlayButton
        PauseButton
        ResetButton
        SettingsButton = gobjects(0)
    end

    properties
        Callbacks = struct()
    end

    methods
        function obj = SLIP_PlayerPanel_Quad(parent, callbacks, options)
            if nargin < 2 || isempty(callbacks), callbacks = struct(); end
            if nargin < 3 || isempty(options), options = struct(); end
            if ~isfield(options, 'Speed') || isempty(options.Speed), options.Speed = 2; end
            if ~isfield(options, 'PlayTooltip'), options.PlayTooltip = ''; end
            if ~isfield(options, 'SettingsText'), options.SettingsText = char(9881); end
            if ~isfield(options, 'SettingsTooltip'), options.SettingsTooltip = 'Settings'; end
            obj.Callbacks = callbacks;
            obj.build(parent, options);
        end

        function clear(obj)
            obj.IndexSlider.Limits = [1 2];
            obj.IndexSlider.Value = 1;
            obj.IndexInput.Value = 1;
            obj.TotalLabel.Text = '/ 0';
        end

        function show(obj, index, count)
            obj.IndexSlider.Limits = [1 max(2, count)];
            obj.IndexSlider.Value = index;
            obj.IndexInput.Limits = [1 max(2, count)];
            obj.IndexInput.Value = index;
            obj.TotalLabel.Text = sprintf('/ %d', count);
        end

        function setSpeed(obj, value)
            if obj.SpeedSlider.Value ~= value
                obj.SpeedSlider.Value = value;
            end
        end

        function setEnable(obj, indexState, playState, pauseState, resetState)
            obj.IndexSlider.Enable = indexState;
            obj.IndexInput.Enable = indexState;
            obj.PlayButton.Enable = playState;
            obj.PauseButton.Enable = pauseState;
            obj.ResetButton.Enable = resetState;
        end

        function setSettingsEnable(obj, state)
            if isgraphics(obj.SettingsButton)
                obj.SettingsButton.Enable = state;
            end
        end
    end

    methods (Access = private)
        function build(obj, parent, options)
            obj.Panel = uipanel(parent, 'Title', 'Play and Control');
            g = uigridlayout(obj.Panel, [3, 1]);
            g.RowHeight = {'1x', '1x', '1x'};
            g.ColumnWidth = {'1x'};
            g.Padding = SLIP_GUIStyle_Quad.Padding.Controls;
            g.RowSpacing = SLIP_GUIStyle_Quad.Gap.S;

            % Current Index
            row = SLIP_GUIStyle_Quad.CenteredRow(g, 1, {'0.1x', '0.8x', '0.1x'}, [1, 4]);
            row.ColumnWidth = {'fit', '1x', 58, 'fit'};
            row.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.S;
            uilabel(row, 'Text', 'Current Index');
            obj.IndexSlider = uislider(row, 'Limits', [1 2], ...
                'Value', 1, 'MajorTicks', [], 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) obj.call('IndexFcn', e.Value), ...
                'ValueChangedFcn', @(s, ~) obj.call('IndexFcn', s.Value));
            box = uigridlayout(row, [3, 1]);
            box.Layout.Column = 3;
            box.RowHeight = {'0.15x', '0.7x', '0.15x'};
            box.ColumnWidth = {'1x'};
            box.Padding = SLIP_GUIStyle_Quad.Padding.None;
            box.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            obj.IndexInput = uieditfield(box, 'numeric', ...
                'Value', 1, 'RoundFractionalValues', 'on', ...
                'ValueChangedFcn', @(s, ~) obj.call('IndexFcn', s.Value));
            obj.IndexInput.Layout.Row = 2;
            obj.TotalLabel = uilabel(row, 'Text', '/ 0');
            obj.TotalLabel.Layout.Column = 4;

            % Playing Speed
            row = SLIP_GUIStyle_Quad.CenteredRow(g, 2, {'0.1x', '0.8x', '0.1x'}, [1, 4]);
            row.ColumnWidth = {'fit', 'fit', '1x', 'fit'};
            row.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.XS;
            uilabel(row, 'Text', 'Playing Speed');
            uilabel(row, 'Text', 'Slow', 'FontSize', 10);
            obj.SpeedSlider = uislider(row, 'Limits', [1 3], ...
                'Value', options.Speed, 'MajorTicks', [], 'MinorTicks', [], ...
                'ValueChangedFcn', @(s, ~) obj.call('SpeedFcn', s.Value));
            uilabel(row, 'Text', 'Fast', 'FontSize', 10);

            % Play, Pause, Reset (, settings): buttons of their natural height,
            % as Analyze / Stop of the Floquet tab
            hasSettings = isfield(obj.Callbacks, 'SettingsFcn') && ~isempty(obj.Callbacks.SettingsFcn);
            if hasSettings
                row = SLIP_GUIStyle_Quad.CenteredRow(g, 3, {'1x', 'fit', '1x'}, [1, 4]);
                row.ColumnWidth = {'1x', '1x', '1x', 42};
            else
                row = SLIP_GUIStyle_Quad.CenteredRow(g, 3, {'1x', 'fit', '1x'}, [1, 3]);
                row.ColumnWidth = {'1x', '1x', '1x'};
            end
            row.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.S;
            obj.PlayButton = uibutton(row, 'Text', 'Play', ...
                'ButtonPushedFcn', @(~, ~) obj.call('PlayFcn'));
            if ~isempty(options.PlayTooltip)
                obj.PlayButton.Tooltip = options.PlayTooltip;
            end
            obj.PauseButton = uibutton(row, 'Text', 'Pause', ...
                'ButtonPushedFcn', @(~, ~) obj.call('PauseFcn'));
            obj.ResetButton = uibutton(row, 'Text', 'Reset', ...
                'Tooltip', 'Stop and return to the first solution of the branch', ...
                'ButtonPushedFcn', @(~, ~) obj.call('ResetFcn'));
            if hasSettings
                obj.SettingsButton = uibutton(row, 'Text', options.SettingsText, ...
                    'Tooltip', options.SettingsTooltip, ...
                    'ButtonPushedFcn', @(~, ~) obj.call('SettingsFcn'));
            end
        end

        function call(obj, name, varargin)
            if isfield(obj.Callbacks, name) && ~isempty(obj.Callbacks.(name))
                obj.Callbacks.(name)(varargin{:});
            end
        end
    end
end
