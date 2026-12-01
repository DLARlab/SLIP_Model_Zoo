classdef SLIP_VisualizationTab_Quad < handle
%SLIP_VISUALIZATIONTAB_QUAD The Visualization tab of SLIP_Quadruped_GUI: one solution in motion.
%   TAB = SLIP_VisualizationTab_Quad(PARENT, HOST) builds in PARENT (a uitab
%   or a figure) the Playback/Record panel (normalized stride slider and
%   field, Run, Stop, settings) above two tabs:
%       Animation      the quadruped (SLIP_Animation_Quad) and its periodic
%                      orbit (SLIP_PeriodicOrbit_Quad)
%       Trajectories   torso and leg trajectories (SLIP_Trajectories_Quad)
%                      and ground reaction forces (SLIP_GRF_Quad)
%   HOST fields: Figure (the window, for recording and dialogs),
%   DataFolder (function handle: its _Media subfolder gets GIF/, Video/ and Keyframes/).
%
%   TAB.show(NAME, INDEX, X, PARA, COLUMN)  solution X (22x1) with PARA, column
%                         INDEX of branch NAME (COLUMN = its results column, for
%                         the gait colour); simulated by Quadrupedal_ZeroFun_v2
%   TAB.clear(), TAB.run(), TAB.stop(), TAB.layout() (after a resize),
%   TAB.release() (before the window closes)
%   The settings dialog chooses which plots update frame by frame and what
%   is recorded during Run (GIF, MPEG-4 video, PDF keyframes).
%   See AnimateSolution for a window of its own.

    properties
        Host
        Solution = struct('datasetName', '', 'index', [], 'X', [], 'Para', [], 'column', [])
        T = []
        Y = []
        P = []
        GRF = []
        Color = [0 0 0]
        Objects = struct('Animation', [], 'Orbit', [], 'Trajectories', [], 'GRF', [])
        SelectionKey = ''
        Playing = false
        StopRequested = false
        FrameSettings = struct('Torso', false, 'Legs', false, 'GRF', false)
        RecordSettings = struct('GIF', false, 'Video', false, 'Keyframes', false)
        Recording = struct('video', [], 'videoOpen', false, 'gifPath', '', 'gifFirst', true)
        FPS = 25
        UI = struct()
    end

    methods
        function obj = SLIP_VisualizationTab_Quad(parent, host)
            obj.Host = host;
            obj.build(parent);
        end

        function show(obj, datasetName, index, X, Para, column)
            obj.Solution = struct('datasetName', datasetName, 'index', index, 'X', X, ...
                'Para', Para, 'column', column);
            obj.showSolution();
        end

        function showSolution(obj)
            signatureWeights = (1:numel(obj.Solution.X))';
            selectionKey = sprintf('%s:%d:%.15g', obj.Solution.datasetName, obj.Solution.index, ...
                sum(obj.Solution.X(:) .* signatureWeights));
            if strcmp(selectionKey, obj.SelectionKey) && ~isempty(obj.T)
                return;
            end
            obj.stop();
            try
                X = obj.Solution.X(:);
                Para = obj.Solution.Para(:);
                [~, obj.T, obj.Y, obj.P, obj.GRF, ~] = ...
                    Quadrupedal_ZeroFun_v2(X, Para);
                [~, ~, obj.Color, ~] = Gait_Identification(obj.Solution.column);
                cla(obj.UI.AnimationAxes(1), 'reset'); cla(obj.UI.AnimationAxes(2), 'reset');
                for iAxis = 1:numel(obj.UI.TrajectoryAxes), cla(obj.UI.TrajectoryAxes(iAxis), 'reset'); end
                options = SLIP_VisualizationTab_Quad.DefaultOptions(struct('AnimationMode', 'Detailed'));
                obj.Objects.Animation = SLIP_Animation_Quad(obj.P, obj.UI.AnimationAxes(1).Position, obj.UI.AnimationAxes(1), options);
                obj.Objects.Orbit = SLIP_PeriodicOrbit_Quad(obj.Y, obj.UI.AnimationAxes(2).Position, obj.UI.AnimationAxes(2), obj.Color);
                obj.Objects.Trajectories = SLIP_Trajectories_Quad(obj.T, obj.Y, obj.UI.TrajectoryAxes(1:3));
                obj.Objects.GRF = SLIP_GRF_Quad(obj.T, obj.GRF, obj.UI.TrajectoryAxes(4));
                obj.SelectionKey = selectionKey;
                obj.UI.Slider.Value = 0;
                obj.UI.TimeInput.Value = 0;
                obj.setControlsEnabled(true);
                obj.UI.StatusLabel.Text = sprintf('%s, solution %d', obj.Solution.datasetName, obj.Solution.index);
                obj.layout();
                obj.updateFrame(0);
            catch ME
                obj.clear();
                obj.UI.StatusLabel.Text = ['Unable to initialize visualization: ' ME.message];
            end
        end

        function clear(obj)
            obj.stop();
            obj.closeRecording();
            obj.T = []; obj.Y = []; obj.P = []; obj.GRF = [];
            obj.SelectionKey = '';
            obj.Objects = struct('Animation', [], 'Orbit', [], 'Trajectories', [], 'GRF', []);
            if isfield(obj.UI, 'AnimationAxes')
                for iAxis = 1:numel(obj.UI.AnimationAxes)
                    if isgraphics(obj.UI.AnimationAxes(iAxis)), cla(obj.UI.AnimationAxes(iAxis), 'reset'); end
                end
            end
            if isfield(obj.UI, 'TrajectoryAxes')
                for iAxis = 1:numel(obj.UI.TrajectoryAxes)
                    if isgraphics(obj.UI.TrajectoryAxes(iAxis)), cla(obj.UI.TrajectoryAxes(iAxis), 'reset'); end
                end
            end
            if isfield(obj.UI, 'Slider') && isgraphics(obj.UI.Slider)
                obj.UI.Slider.Value = 0; obj.UI.TimeInput.Value = 0;
                obj.UI.StatusLabel.Text = 'Select a branch solution to enable visualization.';
                obj.setControlsEnabled(false);
            end
        end

        function stop(obj)
            obj.StopRequested = true;
            obj.Playing = false;
            obj.closeRecording();
            if isfield(obj.UI, 'RunButton') && isgraphics(obj.UI.RunButton)
                obj.setControlsEnabled(~isempty(obj.T));
            end
        end

        function release(obj)
            % stop playback and close a recording (the window is closing)
            obj.StopRequested = true;
            obj.Playing = false;
            obj.closeRecording();
        end

        function run(obj)
            if isempty(obj.T) || obj.Playing, return; end
            obj.closeRecording();
            obj.Playing = true; obj.StopRequested = false;
            obj.setControlsEnabled(true);
            startNorm = obj.UI.Slider.Value;
            if startNorm >= 1, startNorm = 0; obj.UI.Slider.Value = 0; obj.UI.TimeInput.Value = 0; end
            obj.prepareRecording();
            norms = linspace(startNorm, 1, max(2, round((1-startNorm)*120)));
            try
                for iFrame = 1:numel(norms)
                    frameStart = tic;
                    if obj.StopRequested || ~isgraphics(obj.Host.Figure), break; end
                    obj.UI.Slider.Value = norms(iFrame);
                    obj.UI.TimeInput.Value = round(norms(iFrame), 2);
                    obj.updateFrame(norms(iFrame) * obj.T(end));
                    drawnow limitrate;
                    obj.captureFrame();
                    remaining = 1/obj.FPS - toc(frameStart); if remaining > 0, pause(remaining); end
                end
                if obj.RecordSettings.Keyframes && ~obj.StopRequested
                    obj.recordKeyframes();
                end
            catch ME
                if isgraphics(obj.Host.Figure), obj.UI.StatusLabel.Text = ['Playback stopped: ' ME.message]; end
            end
            obj.Playing = false;
            obj.closeRecording();
            if isgraphics(obj.Host.Figure), obj.setControlsEnabled(~isempty(obj.T)); end
        end

        function layout(obj)
            if ~isfield(obj.UI, 'Tabs') || ~isgraphics(obj.UI.Tabs), return; end
            % A throttled draw can leave the tab group at its construction-time
            % size.  Full drawnow is required here because these dimensions drive
            % the fixed-aspect plot containers and scroll extents.
            drawnow;
            tabPos = getpixelposition(obj.UI.Tabs, true);
            width = max(260, tabPos(3)-12); height = max(180, tabPos(4)-42);
            obj.UI.AnimationScroll.Position = [1 1 width height]; obj.UI.TrajectoryScroll.Position = [1 1 width height];
            margin = 2; gap = 12; axisWidth = max(240, width-2*margin);
            plotWidth = max(1, axisWidth-10);
            animationHeight = round(plotWidth * 3/4) + 30;
            animationContentHeight = max(height+1, 2*animationHeight+3*gap);
            obj.UI.AnimationContent.Position = [1 1 width animationContentHeight];
            for iAxis = 1:2
                y = animationContentHeight-gap-iAxis*animationHeight-(iAxis-1)*gap;
                obj.UI.AnimationPanels(iAxis).Position = [margin y axisWidth animationHeight];
            end
            fullPlotHeight = round(plotWidth * 3/4) + 30;
            legPlotHeight = round(plotWidth * 3/8) + 30;
            legSectionHeight = 2*legPlotHeight + gap + 28;
            trajectoryContentHeight = max(height, 2*fullPlotHeight+legSectionHeight+4*gap);
            obj.UI.TrajectoryContent.Position = [1 1 width trajectoryContentHeight];
            y = trajectoryContentHeight-gap-fullPlotHeight;
            obj.UI.TorsoPanel.Position = [margin y axisWidth fullPlotHeight];
            y = y-gap-legSectionHeight;
            obj.UI.LegPanel.Position = [margin y axisWidth legSectionHeight];
            legInnerHeight = legSectionHeight-28;
            obj.UI.TrajectoryPanels(2).Position = [4 legInnerHeight-legPlotHeight axisWidth-8 legPlotHeight];
            obj.UI.TrajectoryPanels(3).Position = [4 0 axisWidth-8 legPlotHeight];
            y = y-gap-fullPlotHeight;
            obj.UI.GRFPanel.Position = [margin y axisWidth fullPlotHeight];
        end

        function openSettings(obj)
            if isempty(obj.T), return; end
            dlg = uifigure('Name', 'Visualization Settings', 'Position', ...
                [obj.Host.Figure.Position(1)+80 obj.Host.Figure.Position(2)+100 430 310], 'WindowStyle', 'modal', 'Resize', 'off');
            grid = uigridlayout(dlg, [8 2]); grid.RowHeight = repmat({'fit'}, 1, 8);
            uilabel(grid, 'Text', 'Frame-by-frame updates', 'FontWeight', 'bold'); uilabel(grid, 'Text', 'Recording', 'FontWeight', 'bold');
            cbTorso = uicheckbox(grid, 'Text', 'Torso trajectories', 'Value', obj.FrameSettings.Torso);
            cbGIF = uicheckbox(grid, 'Text', 'GIF', 'Value', obj.RecordSettings.GIF);
            cbLegs = uicheckbox(grid, 'Text', 'Leg trajectories', 'Value', obj.FrameSettings.Legs);
            cbVideo = uicheckbox(grid, 'Text', 'Video (.mp4)', 'Value', obj.RecordSettings.Video);
            cbGRF = uicheckbox(grid, 'Text', 'Ground reaction force', 'Value', obj.FrameSettings.GRF);
            cbKeys = uicheckbox(grid, 'Text', 'Animation keyframes (.pdf)', 'Value', obj.RecordSettings.Keyframes);
            note = uilabel(grid, 'Text', 'Animation and periodic orbit always update. Recording locks direct time controls.', 'WordWrap', 'on');
            note.Layout.Row = [5 7]; note.Layout.Column = [1 2];
            ok = uibutton(grid, 'Text', 'OK', 'ButtonPushedFcn', @(~,~) obj.applySettings(dlg, cbTorso, cbLegs, cbGRF, cbGIF, cbVideo, cbKeys)); ok.Layout.Row = 8; ok.Layout.Column = [1 2];
        end
    end

    methods (Access = private)
        function build(obj, parent)
            visualizationGrid = uigridlayout(parent, [2, 1]);
            visualizationGrid.RowHeight = {130, '1x'};
            visualizationGrid.ColumnWidth = {'1x'};
            visualizationGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            visualizationGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;

            visualizationControls = uipanel(visualizationGrid, 'Title', 'Playback/Record');
            visualizationControls.Layout.Row = 1;
            visualizationControlGrid = uigridlayout(visualizationControls, [2, 1]);
            visualizationControlGrid.RowHeight = {60, 34};
            visualizationControlGrid.ColumnWidth = {'1x'};
            visualizationControlGrid.Padding = SLIP_GUIStyle_Quad.Padding.Controls;
            visualizationControlGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XXS;
            visualizationControlGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.S;

            visualizationSliderRowGrid = uigridlayout(visualizationControlGrid, [3, 1]);
            visualizationSliderRowGrid.Layout.Row = 1;
            visualizationSliderRowGrid.RowHeight = {'0.1x', '0.8x', '0.1x'};
            visualizationSliderRowGrid.ColumnWidth = {'1x'};
            visualizationSliderRowGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            visualizationSliderRowGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            visualizationSliderContentGrid = uigridlayout(visualizationSliderRowGrid, [1, 6]);
            visualizationSliderContentGrid.Layout.Row = 2;
            visualizationSliderContentGrid.RowHeight = {'1x'};
            visualizationSliderContentGrid.ColumnWidth = {'fit', '1x', '1x', '1x', '1x', 64};
            visualizationSliderContentGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            visualizationSliderContentGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.S;

            visualizationButtonRowGrid = uigridlayout(visualizationControlGrid, [3, 1]);
            visualizationButtonRowGrid.Layout.Row = 2;
            visualizationButtonRowGrid.RowHeight = {'0.1x', '0.8x', '0.1x'};
            visualizationButtonRowGrid.ColumnWidth = {'1x'};
            visualizationButtonRowGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            visualizationButtonRowGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            visualizationButtonContentGrid = uigridlayout(visualizationButtonRowGrid, [1, 6]);
            visualizationButtonContentGrid.Layout.Row = 2;
            visualizationButtonContentGrid.RowHeight = {'1x'};
            visualizationButtonContentGrid.ColumnWidth = {64, '1x', '1x', '1x', '1x', 'fit'};
            visualizationButtonContentGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            visualizationButtonContentGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.S;

            visualizationStrideLabel = uilabel(visualizationSliderContentGrid, 'Text', 'Normalized stride');
            visualizationStrideLabel.Layout.Column = 1;
            obj.UI.Slider = uislider(visualizationSliderContentGrid, 'Limits', [0 1], ...
                'MajorTicks', [0 .5 1], 'ValueChangingFcn', @(~, e) obj.sliderChanged(e.Value), ...
                'ValueChangedFcn', @(s, ~) obj.sliderChanged(s.Value));
            obj.UI.Slider.Layout.Column = [2 5];
            visualizationTimeInputGrid = uigridlayout(visualizationSliderContentGrid, [3, 1]);
            visualizationTimeInputGrid.Layout.Column = 6;
            visualizationTimeInputGrid.RowHeight = {'0.15x', '0.7x', '0.15x'};
            visualizationTimeInputGrid.ColumnWidth = {'1x'};
            visualizationTimeInputGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            visualizationTimeInputGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            obj.UI.TimeInput = uieditfield(visualizationTimeInputGrid, 'numeric', 'Limits', [0 1], ...
                'ValueDisplayFormat', '%.2f', 'ValueChangedFcn', @(s, ~) obj.sliderChanged(s.Value));
            obj.UI.TimeInput.Layout.Row = 2;
            obj.UI.RunButton = uibutton(visualizationButtonContentGrid, 'Text', 'Run', ...
                'ButtonPushedFcn', @(~, ~) obj.run());
            obj.UI.RunButton.Layout.Column = [1 2];
            obj.UI.StopButton = uibutton(visualizationButtonContentGrid, 'Text', 'Stop', ...
                'ButtonPushedFcn', @(~, ~) obj.stop());
            obj.UI.StopButton.Layout.Column = [3 4];
            obj.UI.SettingsButton = uibutton(visualizationButtonContentGrid, 'Text', char(9881), ...
                'Tooltip', 'Frame update and recording settings', ...
                'ButtonPushedFcn', @(~, ~) obj.openSettings());
            obj.UI.SettingsButton.Layout.Column = [5 6];
            obj.UI.StatusLabel = uilabel(visualizationControls, ...
                'Text', 'Select a branch solution to enable visualization.', 'Visible', 'off');

            obj.UI.Tabs = uitabgroup(visualizationGrid);
            obj.UI.Tabs.Layout.Row = 2;
            obj.UI.Tabs.SelectionChangedFcn = @(~, ~) obj.layout();
            animationTab = uitab(obj.UI.Tabs, 'Title', 'Animation');
            trajectoriesTab = uitab(obj.UI.Tabs, 'Title', 'Trajectories');

            obj.UI.AnimationScroll = uipanel(animationTab, 'BorderType', 'none', 'Scrollable', 'on');
            obj.UI.AnimationScroll.Position = [1 1 100 100];
            obj.UI.AnimationContent = uipanel(obj.UI.AnimationScroll, 'BorderType', 'none', 'Position', [1 1 500 720]);
            obj.UI.AnimationPanels = gobjects(2,1); animationAxesGrids = gobjects(2,1); obj.UI.AnimationAxes = gobjects(2,1);
            animationPanelTitles = {'Quadruped Animation', 'Periodic Orbit'};
            for k = 1:2
                obj.UI.AnimationPanels(k) = uipanel(obj.UI.AnimationContent, ...
                    'Title', animationPanelTitles{k});
                animationAxesGrids(k) = uigridlayout(obj.UI.AnimationPanels(k), [1 1]);
                animationAxesGrids(k).RowHeight = {'1x'};
                animationAxesGrids(k).ColumnWidth = {'1x'};
                animationAxesGrids(k).Padding = SLIP_GUIStyle_Quad.Padding.Axes;
                obj.UI.AnimationAxes(k) = uiaxes(animationAxesGrids(k));
                SLIP_VisualizationTab_Quad.QuietAxes(obj.UI.AnimationAxes(k));
            end

            obj.UI.TrajectoryScroll = uipanel(trajectoriesTab, 'BorderType', 'none', 'Scrollable', 'on');
            obj.UI.TrajectoryScroll.Position = [1 1 100 100];
            obj.UI.TrajectoryContent = uipanel(obj.UI.TrajectoryScroll, 'BorderType', 'none', 'Position', [1 1 500 930]);
            obj.UI.TorsoPanel = uipanel(obj.UI.TrajectoryContent, 'Title', 'Torso Trajectory');
            obj.UI.LegPanel = uipanel(obj.UI.TrajectoryContent, 'Title', 'Leg Trajectories');
            obj.UI.GRFPanel = uipanel(obj.UI.TrajectoryContent, 'Title', 'Ground-Reaction Force');
            obj.UI.TrajectoryPanels = gobjects(4,1); trajectoryAxesGrids = gobjects(4,1); obj.UI.TrajectoryAxes = gobjects(4,1);
            obj.UI.TrajectoryPanels(1) = obj.UI.TorsoPanel;
            obj.UI.TrajectoryPanels(2) = uipanel(obj.UI.LegPanel, 'Title', 'Back Legs');
            obj.UI.TrajectoryPanels(3) = uipanel(obj.UI.LegPanel, 'Title', 'Front Legs');
            obj.UI.TrajectoryPanels(4) = obj.UI.GRFPanel;
            for k = 1:4
                trajectoryAxesGrids(k) = uigridlayout(obj.UI.TrajectoryPanels(k), [1 1]);
                trajectoryAxesGrids(k).RowHeight = {'1x'};
                trajectoryAxesGrids(k).ColumnWidth = {'1x'};
                trajectoryAxesGrids(k).Padding = SLIP_GUIStyle_Quad.Padding.Axes;
                obj.UI.TrajectoryAxes(k) = uiaxes(trajectoryAxesGrids(k));
                SLIP_VisualizationTab_Quad.QuietAxes(obj.UI.TrajectoryAxes(k));
            end
            obj.setControlsEnabled(false);
        end

        function setControlsEnabled(obj, enabled)
            state = SLIP_GUIStyle_Quad.OnOff(enabled);
            obj.UI.RunButton.Enable = state;
            obj.UI.SettingsButton.Enable = state;
            anyRecording = obj.RecordSettings.GIF || obj.RecordSettings.Video || obj.RecordSettings.Keyframes;
            obj.UI.StopButton.Enable = SLIP_GUIStyle_Quad.OnOff(enabled && (obj.Playing || anyRecording));
            obj.UI.Slider.Enable = SLIP_GUIStyle_Quad.OnOff(enabled && ~anyRecording && ~obj.Playing);
            obj.UI.TimeInput.Enable = obj.UI.Slider.Enable;
        end

        function sliderChanged(obj, value)
            if isempty(obj.T), return; end
            value = round(min(max(value, 0), 1), 2);
            obj.UI.Slider.Value = value; obj.UI.TimeInput.Value = value;
            obj.updateFrame(value * obj.T(end));
        end

        function updateFrame(obj, t)
            if isempty(obj.T), return; end
            t = min(max(t, 0), obj.T(end));
            y = interp1(obj.T' + linspace(0, 1e-5, numel(obj.T)), obj.Y, t, 'linear', 'extrap');
            mask = obj.T <= t; if ~any(mask), mask(1) = true; end
            try
                obj.Objects.Animation.update(t, y, obj.P);
                obj.Objects.Orbit.update(y);
                if obj.FrameSettings.Torso || obj.FrameSettings.Legs
                    obj.Objects.Trajectories.update(obj.T(mask), obj.Y(mask,:), ...
                        obj.FrameSettings.Torso, obj.FrameSettings.Legs);
                end
                if obj.FrameSettings.GRF
                    obj.Objects.GRF.update(obj.T(mask), obj.GRF(mask,:));
                end
            catch ME
                if ~obj.StopRequested, obj.UI.StatusLabel.Text = ['Frame update stopped: ' ME.message]; end
                obj.StopRequested = true;
            end
        end

        function applySettings(obj, dlg, cbTorso, cbLegs, cbGRF, cbGIF, cbVideo, cbKeys)
            previous = obj.FrameSettings;
            obj.FrameSettings = struct('Torso', cbTorso.Value, 'Legs', cbLegs.Value, 'GRF', cbGRF.Value);
            obj.RecordSettings = struct('GIF', cbGIF.Value, 'Video', cbVideo.Value, 'Keyframes', cbKeys.Value);
            tNow = obj.UI.Slider.Value * obj.T(end); mask = obj.T <= tNow; if ~any(mask), mask(1)=true; end
            if previous.Torso && ~obj.FrameSettings.Torso, obj.Objects.Trajectories.update(obj.T, obj.Y, true, false); end
            if previous.Legs && ~obj.FrameSettings.Legs, obj.Objects.Trajectories.update(obj.T, obj.Y, false, true); end
            if previous.GRF && ~obj.FrameSettings.GRF, obj.Objects.GRF.update(obj.T, obj.GRF); end
            if ~previous.Torso && obj.FrameSettings.Torso, obj.Objects.Trajectories.update(obj.T(mask), obj.Y(mask,:), true, false); end
            if ~previous.Legs && obj.FrameSettings.Legs, obj.Objects.Trajectories.update(obj.T(mask), obj.Y(mask,:), false, true); end
            if ~previous.GRF && obj.FrameSettings.GRF, obj.Objects.GRF.update(obj.T(mask), obj.GRF(mask,:)); end
            obj.setControlsEnabled(true); delete(dlg);
        end

        function prepareRecording(obj)
            anyCapture = obj.RecordSettings.GIF || obj.RecordSettings.Video;
            if ~anyCapture, return; end
            stem = regexprep(sprintf('%s_sol%d', obj.Solution.datasetName, obj.Solution.index), '[^a-zA-Z0-9_-]', '_');
            if obj.RecordSettings.GIF
                outDir = fullfile(ResultFolder(obj.Host.DataFolder(), 'Media'), 'GIF'); if ~isfolder(outDir), mkdir(outDir); end
                obj.Recording.gifPath = fullfile(outDir, [stem '_visualization.gif']);
                if isfile(obj.Recording.gifPath), delete(obj.Recording.gifPath); end
                obj.Recording.gifFirst = true;
            end
            if obj.RecordSettings.Video
                outDir = fullfile(ResultFolder(obj.Host.DataFolder(), 'Media'), 'Video'); if ~isfolder(outDir), mkdir(outDir); end
                obj.Recording.video = VideoWriter(fullfile(outDir, [stem '_visualization.mp4']), 'MPEG-4');
                obj.Recording.video.FrameRate = obj.FPS; open(obj.Recording.video);
                obj.Recording.videoOpen = true;
            end
        end

        function captureFrame(obj)
            if ~(obj.RecordSettings.GIF || obj.RecordSettings.Video), return; end
            frame = getframe(obj.Host.Figure); imageData = frame2im(frame);
            imageData = imageData(1:end-mod(size(imageData,1),2), 1:end-mod(size(imageData,2),2), :);
            if obj.RecordSettings.GIF
                [indexed, map] = rgb2ind(imageData, 256);
                if obj.Recording.gifFirst
                    imwrite(indexed, map, obj.Recording.gifPath, 'gif', 'LoopCount', inf, 'DelayTime', 1/obj.FPS);
                    obj.Recording.gifFirst = false;
                else
                    imwrite(indexed, map, obj.Recording.gifPath, 'gif', 'WriteMode', 'append', 'DelayTime', 1/obj.FPS);
                end
            end
            if obj.Recording.videoOpen, writeVideo(obj.Recording.video, imageData); end
        end

        function recordKeyframes(obj)
            outDir = fullfile(ResultFolder(obj.Host.DataFolder(), 'Media'), 'Keyframes'); if ~isfolder(outDir), mkdir(outDir); end
            stem = regexprep(sprintf('%s_sol%d', obj.Solution.datasetName, obj.Solution.index), '[^a-zA-Z0-9_-]', '_');
            times = unique(sort([obj.P(1:min(9,numel(obj.P))); obj.T(round(end/2))]));
            for iFrame = 1:numel(times)
                if obj.StopRequested, break; end
                y = interp1(obj.T' + linspace(0,1e-5,numel(obj.T)), obj.Y, times(iFrame), 'linear', 'extrap');
                obj.Objects.Animation.update(times(iFrame)+.001, y, obj.P);
                exportgraphics(obj.UI.AnimationAxes(1), fullfile(outDir, sprintf('%s_f%d.pdf', stem, iFrame)), 'ContentType', 'vector');
            end
        end

        function closeRecording(obj)
            if obj.Recording.videoOpen
                try, close(obj.Recording.video); catch, end
            end
            obj.Recording = struct('video', [], 'videoOpen', false, 'gifPath', '', 'gifFirst', true);
        end
    end

    methods (Static)
        function QuietAxes(axisHandle)
            try, axtoolbar(axisHandle, {}); catch, end
            if isprop(axisHandle, 'Toolbar') && ~isempty(axisHandle.Toolbar), axisHandle.Toolbar.Visible = 'off'; end
        end

        function options = DefaultOptions(options)
            defaults = struct('ShowAnimation','On','ShowTrajectories','On','ShowPeriodicOrbit','On', ...
                'ShowGRF','On','ShowPhaseDiagram','Off','SaveAnimation','Off','SaveTrajectories','Off', ...
                'SavePeriodicOrbit','Off','SaveGRF','Off','AnimationRepeatTime','1');
            names = fieldnames(defaults);
            for iName = 1:numel(names), if ~isfield(options,names{iName}) || isempty(options.(names{iName})), options.(names{iName})=defaults.(names{iName}); end, end
        end
    end
end
