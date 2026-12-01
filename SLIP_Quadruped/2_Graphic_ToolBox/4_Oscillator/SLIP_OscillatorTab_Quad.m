classdef SLIP_OscillatorTab_Quad < handle
%SLIP_OSCILLATORTAB_QUAD The Oscillator Plot tab of SLIP_Quadruped_GUI.
%   TAB = SLIP_OscillatorTab_Quad(PARENT, CALLBACKS, OPTIONS) builds in the
%   uitab (or figure) PARENT the Play and Control panel
%   (SLIP_PlayerPanel_Quad, with a GIF settings button) above the four leg
%   cycles of the current solution (SLIP_Oscillator_Quad).
%   CALLBACKS are passed to the player panel: IndexFcn(value),
%   SpeedFcn(value), PlayFcn(), PauseFcn(), ResetFcn().
%   OPTIONS fields: Speed (2), SetStatus (function handle, for GIF messages).
%
%   TAB.clear()                     no solution
%   TAB.show(X, INDEX, COUNT)       solution X, column INDEX of COUNT
%   TAB.setControls(INDEX, PLAY, PAUSE, RESET, SETTINGS)   'on' / 'off'
%   TAB.setSpeed(VALUE)
%   GIF recording during playback (settings button):
%   TAB.beginRecording(FOLDER), TAB.appendFrame(DELAY),
%   PATH = TAB.endRecording(WASPLAYING), TAB.openSettings()

    properties
        Panel           % SLIP_PlayerPanel_Quad
        View            % SLIP_Oscillator_Quad
        Axes
        Gif = struct('Enabled', false, 'Filename', 'OscillatorAnimation.gif', ...
            'Path', '', 'FirstFrame', true)
    end

    methods
        function obj = SLIP_OscillatorTab_Quad(parent, callbacks, options)
            if nargin < 2 || isempty(callbacks), callbacks = struct(); end
            if nargin < 3 || isempty(options), options = struct(); end
            if ~isfield(options, 'Speed'), options.Speed = 2; end
            callbacks.SettingsFcn = @() obj.openSettings();

            mainGrid = uigridlayout(parent, [2, 1]);
            mainGrid.RowHeight = {180, '1x'};
            mainGrid.ColumnWidth = {'1x'};
            mainGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            mainGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.Panel = SLIP_PlayerPanel_Quad(mainGrid, callbacks, struct('Speed', options.Speed, ...
                'SettingsTooltip', 'GIF recording settings'));
            obj.Panel.Panel.Layout.Row = 1;

            axesPanel = uipanel(mainGrid, 'Title', 'Oscillator Plots', 'BorderType', 'line');
            axesPanel.Layout.Row = 2;
            axesGrid = uigridlayout(axesPanel, [1, 1]);
            axesGrid.RowHeight = {'1x'};
            axesGrid.ColumnWidth = {'1x'};
            axesGrid.Padding = SLIP_GUIStyle_Quad.Padding.Axes;
            obj.Axes = uiaxes(axesGrid);
            obj.Axes.Layout.Row = 1;
            obj.Axes.Layout.Column = 1;
            obj.View = SLIP_Oscillator_Quad(obj.Axes);
            try, axtoolbar(obj.Axes, {}); catch, end %#ok<NOCOMMA>
            if isprop(obj.Axes, 'Toolbar') && ~isempty(obj.Axes.Toolbar)
                obj.Axes.Toolbar.Visible = 'off';
            end
        end

        function clear(obj)
            obj.View = obj.View.clear();
            obj.Panel.clear();
        end

        function show(obj, solution, index, count)
            obj.Panel.show(index, count);
            obj.View = obj.View.update(solution);
        end

        function setControls(obj, indexState, playState, pauseState, resetState, settingsState)
            obj.Panel.setEnable(indexState, playState, pauseState, resetState);
            obj.Panel.setSettingsEnable(settingsState);
        end

        function setSpeed(obj, value)
            obj.Panel.setSpeed(value);
        end

        %% GIF recording
        function beginRecording(obj, folder)
            obj.Gif.FirstFrame = true;
            obj.Gif.Path = '';
            if obj.Gif.Enabled                  % into the _Media subfolder of FOLDER
                obj.Gif.Path = fullfile(ResultFolder(folder, 'Media'), obj.Gif.Filename);
            end
        end

        function appendFrame(obj, delay)
            if ~obj.Gif.Enabled || isempty(obj.Gif.Path), return; end
            frame = getframe(obj.Axes);
            [imageData, map] = rgb2ind(frame2im(frame), 256);
            if obj.Gif.FirstFrame
                imwrite(imageData, map, obj.Gif.Path, 'gif', 'LoopCount', inf, 'DelayTime', delay);
                obj.Gif.FirstFrame = false;
            else
                imwrite(imageData, map, obj.Gif.Path, 'gif', 'WriteMode', 'append', 'DelayTime', delay);
            end
        end

        function gifPath = endRecording(obj, wasPlaying)
            % the GIF written by the playback that just stopped ('' if none)
            gifPath = '';
            if wasPlaying && obj.Gif.Enabled && ~isempty(obj.Gif.Path) && isfile(obj.Gif.Path)
                gifPath = obj.Gif.Path;
            end
        end

        function openSettings(obj)
            fig = ancestor(obj.Axes, 'figure');
            settingsDialog = uifigure('Name', 'Oscillator GIF Settings', ...
                'Position', [fig.Position(1)+80 fig.Position(2)+80 360 170], ...
                'WindowStyle', 'modal', 'Resize', 'off');
            settingsGrid = uigridlayout(settingsDialog, [3, 2]);
            settingsGrid.RowHeight = {'fit', 'fit', '1x'};
            settingsGrid.ColumnWidth = {'fit', '1x'};
            enabledBox = uicheckbox(settingsGrid, 'Text', 'Record GIF during playback', 'Value', obj.Gif.Enabled);
            enabledBox.Layout.Column = [1 2];
            uilabel(settingsGrid, 'Text', 'Filename');
            filenameField = uieditfield(settingsGrid, 'text', 'Value', obj.Gif.Filename);
            buttonGrid = uigridlayout(settingsGrid, [1, 2]);
            buttonGrid.Layout.Row = 3; buttonGrid.Layout.Column = [1 2];
            buttonGrid.ColumnWidth = {'1x', '1x'}; buttonGrid.Padding = SLIP_GUIStyle_Quad.Padding.DialogButtons;
            uibutton(buttonGrid, 'Text', 'Cancel', 'ButtonPushedFcn', @(~, ~) delete(settingsDialog));
            uibutton(buttonGrid, 'Text', 'OK', 'ButtonPushedFcn', ...
                @(~, ~) obj.applySettings(settingsDialog, enabledBox.Value, filenameField.Value));
        end
    end

    methods (Access = private)
        function applySettings(obj, settingsDialog, enabled, filename)
            filename = strtrim(char(string(filename)));
            [pathPart, stem, extension] = fileparts(filename);
            if ~isempty(pathPart) || isempty(stem) || ~any(strcmpi(extension, {'', '.gif'})) || ...
                    isempty(regexp(stem, '^[A-Za-z0-9][A-Za-z0-9 _.-]*$', 'once'))
                uialert(settingsDialog, 'Enter a GIF filename without folders or path traversal.', 'Invalid Filename');
                return;
            end
            obj.Gif.Enabled = logical(enabled);
            obj.Gif.Filename = [stem '.gif'];
            delete(settingsDialog);
        end
    end
end
