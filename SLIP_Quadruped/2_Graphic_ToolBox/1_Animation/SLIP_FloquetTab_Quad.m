classdef SLIP_FloquetTab_Quad < handle
%SLIP_FLOQUETTAB_QUAD The Floquet tab of SLIP_Quadruped_GUI.
%   TAB = SLIP_FloquetTab_Quad(PARENT, HOST, SPEED) builds three subtabs in
%   the uitab PARENT, each laid out top to bottom in workflow order:
%     Spectrum          Floquet analysis of the selected branch (Analyze /
%                       Resume / Recompute, Stop), the Play and Control
%                       panel, the multipliers on the unit circle and, along
%                       the branch, their distance to +1 and to the circle
%     Bifurcations      detected crossings; Refine locates the critical
%                       orbit (CriticalOrbitRefinement_Quadruped_v2), which
%                       is marked in the State Plot
%     Branch Switching  rays through a refined '+1' critical orbit
%                       (BranchSwitching_Quadruped_v2), continued with
%                       NumericalContinuation1D_Quadruped_v2 and saved
%   The tab follows the GUI's selected branch and shares its one player
%   with the Oscillator Plot tab while the branch has a spectrum; without
%   one its index and player controls are greyed and it stays at column 1. Spectrum, critical orbits and rays are
%   stored next to the branch file, in <data folder>_Floquet
%   (BranchFloquetFiles).
%
%   HOST is a struct of GUI function handles: Figure, StateAxes,
%   GetDataset, IndexChanged, PlayerIndex, Play, Pause, Reset, SetSpeed, IsPlaying,
%   SelectIndex, SetStatus, SetBusy, IsComputing, Coordinates, DataFolder,
%   ContinuationOptions, SolverOptions, SaveContinuation, StopContinuation,
%   ContinuationStopRequested, ShowSavedBranches, SafeName.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, Phase 5.

    properties
        Host                     % GUI function handles
        View                     % SLIP_Floquet_Quad (unit circle and trace)
        State                    % spectrum, critical orbits, rays of the shown branch
        Busy = false             % an analysis, refinement, switching or continuation runs
        StopRequested = false
        UI = struct()            % widgets
        Marker = gobjects(0)     % critical orbits in the State Plot
        PlayerEnable = struct('index', 'off', 'play', 'off', 'pause', 'off', 'reset', 'off')
        ViewIsClear = false
        NumOptions
    end

    methods
        function obj = SLIP_FloquetTab_Quad(parent, host, speed)
            if nargin < 3 || isempty(speed), speed = 2; end
            obj.Host = host;
            obj.NumOptions = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
                'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
            obj.State = SLIP_FloquetTab_Quad.EmptyState();
            obj.build(parent, speed);
            obj.clearBranch();
        end

        %% Player and selection (called by the GUI)
        function clearBranch(obj)
            % no branch selected: guides only, index 1 of 0
            obj.deleteMarkers();
            if ~isempty(obj.State.datasetName) || ~obj.ViewIsClear
                obj.State = SLIP_FloquetTab_Quad.EmptyState();
                obj.View = obj.View.clear('Select a branch in the State Plot.');
                obj.ViewIsClear = true;
            end
            obj.UI.IndexSlider.Limits = [1 2];
            obj.UI.IndexSlider.Value = 1;
            obj.UI.IndexInput.Value = 1;
            obj.UI.TotalLabel.Text = '/ 0';
            obj.refreshPanels();
        end

        function showIndex(obj, dataset, index)
            % follow the shared player; without a spectrum the tab is not
            % coupled to it and stays at the first column
            obj.ensureBranch(dataset);
            count = size(dataset.results, 2);
            index = min(max(round(index), 1), count);
            if isempty(obj.State.F)
                index = 1;
            end
            obj.UI.IndexSlider.Limits = [1 max(2, count)];
            obj.UI.IndexSlider.Value = index;
            obj.UI.IndexInput.Limits = [1 max(2, count)];
            obj.UI.IndexInput.Value = index;
            obj.UI.TotalLabel.Text = sprintf('/ %d', count);
            obj.View = obj.View.update(index);
        end

        function setPlayerControls(obj, indexState, playState, pauseState, resetState)
            % enable states of the shared player; the index slider and field
            % of this tab are editable only when the branch has a spectrum
            obj.PlayerEnable = struct('index', char(indexState), 'play', char(playState), ...
                'pause', char(pauseState), 'reset', char(resetState));
            obj.applyPlayerEnable();
        end

        function setSpeed(obj, value)
            if obj.UI.SpeedSlider.Value ~= value
                obj.UI.SpeedSlider.Value = value;
            end
        end

        function refreshMarkers(obj)
            ax = obj.Host.StateAxes;
            if isempty(ax) || ~isgraphics(ax)
                return;
            end
            points = zeros(0, 3);
            if obj.UI.ShowCriticalBox.Value
                for k = 1:numel(obj.State.critical)
                    if ~isempty(obj.State.critical(k).Zc)
                        points(end + 1, :) = obj.Host.Coordinates(obj.State.critical(k).Zc); %#ok<AGROW>
                    end
                end
            end
            if isempty(points)
                obj.deleteMarkers();
                return;
            end
            if ~isempty(obj.Marker) && isgraphics(obj.Marker)
                set(obj.Marker, 'XData', points(:, 1), 'YData', points(:, 2), 'ZData', points(:, 3));
            else
                obj.Marker = plot3(ax, points(:, 1), points(:, 2), points(:, 3), 'p', ...
                    'LineStyle', 'none', 'MarkerSize', 15, 'MarkerEdgeColor', [0.1 0.1 0.1], ...
                    'MarkerFaceColor', [0.98 0.78 0.10], 'HitTest', 'off', 'PickableParts', 'none', ...
                    'Tag', 'FloquetCriticalOrbits');
            end
        end

        function refreshControls(obj)
            ui = obj.UI;
            idle = ~obj.Busy && ~obj.Host.IsComputing();
            status = obj.State.status;
            canAnalyze = idle && ~isempty(obj.State.datasetName) && ...
                ~any(strcmp(status, {'unsupported', 'unsaved'}));
            ui.AnalyzeButton.Enable = SLIP_FloquetTab_Quad.OnOff(canAnalyze);
            switch status
                case 'partial', ui.AnalyzeButton.Text = 'Resume';
                case 'complete', ui.AnalyzeButton.Text = 'Recompute';
                otherwise, ui.AnalyzeButton.Text = 'Analyze';
            end
            busy = SLIP_FloquetTab_Quad.OnOff(obj.Busy);
            ui.StopButton.Enable = busy;
            ui.RefineStopButton.Enable = busy;
            ui.ContinueStopButton.Enable = busy;
            hasCrossings = ~isempty(obj.State.F) && ~isempty(obj.State.F.bifurcations);
            ui.RefineButton.Enable = SLIP_FloquetTab_Quad.OnOff(idle && hasCrossings);
            ui.RefineAllButton.Enable = SLIP_FloquetTab_Quad.OnOff(idle && hasCrossings);
            ui.FindRaysButton.Enable = SLIP_FloquetTab_Quad.OnOff(idle && obj.selectedCritical() > 0);
            ui.ContinueButton.Enable = SLIP_FloquetTab_Quad.OnOff(idle && obj.State.switchIndex > 0 && ...
                ~isempty(ui.RayTable.Data));
        end

        function requestStop(obj)
            if ~obj.Busy
                return;
            end
            obj.StopRequested = true;
            obj.Host.StopContinuation();
            obj.Host.SetStatus('Stopping the Floquet work...');
        end

        %% Workflow
        function analyze(obj)
            if obj.Busy || obj.Host.IsComputing()
                return;
            end
            dataset = obj.Host.GetDataset();
            if isempty(dataset)
                obj.Host.SetStatus('Select a branch to analyse.');
                return;
            end
            obj.ensureBranch(dataset);
            state = obj.State;
            switch state.status
                case 'unsupported'
                    obj.alert('Floquet analysis needs a branch with 29 rows (state, timing and parameters).', ...
                        'Floquet Analysis');
                    return;
                case 'unsaved'
                    obj.alert('Save this branch to a file first: its spectrum is stored next to the file.', ...
                        'Floquet Analysis');
                    return;
            end
            files = state.files;
            resume = true;
            if strcmp(state.status, 'complete')
                choice = obj.confirm(sprintf(['The spectrum of "%s" is complete. ' ...
                    'Compute it again and replace the stored file?'], dataset.filename), ...
                    'Floquet Analysis', {'Recompute', 'Cancel'}, 'Cancel');
                if ~strcmp(choice, 'Recompute'), return; end
                resume = false;
            elseif any(strcmp(state.status, {'stale', 'unreadable'}))
                choice = obj.confirm(sprintf('The stored spectrum file does not match "%s". Replace it?', ...
                    dataset.filename), 'Floquet Analysis', {'Replace', 'Cancel'}, 'Cancel');
                if ~strcmp(choice, 'Replace'), return; end
            end
            if ~isfolder(files.folder)
                mkdir(files.folder);
            end
            obj.beginWork();
            obj.UI.StatusLabel.Text = sprintf('Analysing %d columns...', size(dataset.results, 2));
            runOptions = struct('TemporaryFile', files.partial, 'SaveEvery', 5, 'Resume', resume, ...
                'OutputFile', files.analysis, 'LogFile', files.log, 'Verbose', false, ...
                'ControlCallback', @() obj.controlState(), ...
                'Callbacks', struct('onPoint', @(point) obj.onProgress(point, dataset.filename)));
            t0 = tic;
            try
                [~, flags] = FloquetAnalysis_Quadruped_v2(dataset.results, [], [], runOptions);
                message = sprintf('Floquet analysis of %s: %s (%.0f s).\nSpectrum: %s', ...
                    dataset.filename, char(flags), toc(t0), files.analysis);
            catch ME
                message = ['Floquet analysis failed: ' ME.message];
                obj.alert(ME.message, 'Floquet Analysis Error');
            end
            if ~obj.endWork()
                return;
            end
            obj.State.datasetName = '';            % reload the stored spectrum
            current = obj.Host.GetDataset();
            if ~isempty(current)
                obj.showIndex(current, obj.Host.PlayerIndex());   % join the player where it is
            end
            obj.Host.SetStatus(message);
        end

        function refine(obj, rows)
            if obj.Busy || obj.Host.IsComputing() || isempty(obj.State.F)
                return;
            end
            B = obj.State.F.bifurcations;
            rows = rows(rows >= 1 & rows <= numel(B));
            if isempty(rows)
                obj.Host.SetStatus('Select one or more crossings in the table first.');
                return;
            end
            state = obj.State;                      % this branch, even if the selection changes
            todo = rows(arrayfun(@(r) SLIP_FloquetTab_Quad.FindCritical(state.critical, B(r)) == 0, rows));
            if isempty(todo)
                obj.Host.SetStatus('The selected crossings are refined already.');
                return;
            end
            obj.beginWork();
            refined = 0;
            failures = {};
            t0 = tic;
            for r = todo
                if obj.StopRequested || ~isgraphics(obj.Host.Figure)
                    break;
                end
                b = B(r);
                obj.Host.SetStatus(sprintf('Refining crossing %d of %s (%s, columns %d-%d), %d of %d...', ...
                    r, state.datasetName, b.type, b.columns, refined + numel(failures) + 1, numel(todo)));
                drawnow;
                t1 = tic;
                try
                    [Zc, info] = CriticalOrbitRefinement_Quadruped_v2(state.results, b, [], obj.NumOptions);
                catch ME
                    failures{end + 1} = sprintf('crossing %d: %s', r, ME.message); %#ok<AGROW>
                    continue;
                end
                state.critical(end + 1) = struct('key', [b.columns b.mode], 'type', b.type, ...
                    'columns', b.columns, 'mode', b.mode, 'ends', state.results(:, b.columns), ...
                    'record', b, 'Zc', Zc(:), 'Para', state.results(23:29, b.columns(1)), ...
                    'info', info, 'seconds', toc(t1));
                critical = state.critical; %#ok<NASGU>
                save(state.files.critical, 'critical');
                refined = refined + 1;
                if isgraphics(obj.Host.Figure) && strcmp(obj.State.datasetName, state.datasetName)
                    obj.State.critical = state.critical;
                    obj.refreshPanels();
                    drawnow;
                end
            end
            if ~obj.endWork()
                return;
            end
            obj.refreshPanels();
            message = sprintf('Refined %d crossing(s) of %s in %.0f s.\nCritical orbits: %s', ...
                refined, state.datasetName, toc(t0), state.files.critical);
            if ~isempty(failures)
                message = sprintf('%s\nFailed: %s', message, strjoin(failures, '; '));
            end
            obj.Host.SetStatus(message);
        end

        function findRays(obj, radius)
            if obj.Busy || obj.Host.IsComputing()
                return;
            end
            if nargin < 2 || isempty(radius)
                radius = obj.UI.SwitchRadiusInput.Value;
            end
            k = obj.selectedCritical();
            if k == 0
                obj.Host.SetStatus('Refine a +1 crossing first (Bifurcations tab).');
                return;
            end
            state = obj.State;
            entry = state.critical(k);
            obj.beginWork();
            obj.Host.SetStatus(sprintf('Branch switching at dx = %.6f on %s (radius %g)...', ...
                entry.info.dx, state.datasetName, radius));
            drawnow;
            t0 = tic;
            failed = '';
            try
                [X1, X2, Para, info] = BranchSwitching_Quadruped_v2(entry.Zc, entry.Para, entry.record, ...
                    radius, obj.NumOptions, struct('ParentBranch', state.results));
            catch ME
                failed = ME.message;
            end
            if ~obj.endWork()
                return;
            end
            if ~isempty(failed)
                obj.alert(failed, 'Branch Switching Error');
                obj.Host.SetStatus(['Branch switching failed: ' failed]);
                return;
            end
            record = struct('key', entry.key, 'type', entry.type, 'ends', entry.ends, 'radius', radius, ...
                'X1', X1, 'X2', X2, 'Para', Para, 'info', info, 'seconds', toc(t0));
            same = arrayfun(@(s) isequal(s.key, entry.key) && s.radius == radius, state.switching);
            state.switching(same) = [];
            state.switching(end + 1) = record;
            switching = state.switching; %#ok<NASGU>
            save(state.files.switching, 'switching');
            if strcmp(obj.State.datasetName, state.datasetName)
                obj.State.switching = state.switching;
                obj.refreshPanels();
            end
            obj.Host.SetStatus(sprintf('%s, dx = %.6f: %s (%.0f s).', state.datasetName, entry.info.dx, ...
                char(string(info.status)), toc(t0)));
        end

        function continueRays(obj, rows, steps, radius, baseName)
            if obj.Busy || obj.Host.IsComputing()
                return;
            end
            j = obj.State.switchIndex;
            if j == 0
                obj.Host.SetStatus('Find the rays of a critical orbit first.');
                return;
            end
            record = obj.State.switching(j);
            if nargin < 3 || isempty(steps), steps = obj.UI.StepsInput.Value; end
            if nargin < 4 || isempty(radius), radius = obj.UI.RayRadiusInput.Value; end
            if nargin < 5 || isempty(baseName), baseName = obj.UI.RayNameInput.Value; end
            rows = rows(rows >= 1 & rows <= size(record.X1, 2));
            if isempty(rows)
                obj.Host.SetStatus('Select one or more rays in the table first.');
                return;
            end
            parentName = obj.State.datasetName;
            [~, stem] = fileparts(parentName);
            baseName = obj.Host.SafeName(char(string(baseName)), [stem '_ray']);
            folder = obj.Host.DataFolder();
            names = arrayfun(@(r) sprintf('%s%d.mat', baseName, r), rows, 'UniformOutput', false);
            existing = names(cellfun(@(name) isfile(fullfile(folder, name)), names));
            if ~isempty(existing)
                choice = obj.confirm(sprintf('Overwrite %s in the Data Info folder?', strjoin(existing, ', ')), ...
                    'Continue Rays', {'Overwrite', 'Cancel'}, 'Cancel');
                if ~strcmp(choice, 'Overwrite'), return; end
            end
            criticalKey = record.key;
            criticalDx = NaN;
            c = find(arrayfun(@(e) isequal(e.key, criticalKey), obj.State.critical), 1);
            if ~isempty(c)
                criticalDx = obj.State.critical(c).info.dx;
            end
            obj.beginWork();
            solverOptions = obj.Host.SolverOptions();
            saved = {};
            lines = {};
            for i = 1:numel(rows)
                r = rows(i);
                if obj.StopRequested || obj.Host.ContinuationStopRequested() || ~isgraphics(obj.Host.Figure)
                    break;
                end
                options = obj.Host.ContinuationOptions(sprintf('Ray %d', r), ...
                    fullfile(tempdir, sprintf('slip_floquet_ray_%d.mat', r)));
                options.PreserveSeedOrder = true;
                options.DirectionCount = 1;
                options.MaxIterationsPerDirection = steps;
                options.CoupletChangeGraceSteps = min(steps, 15);
                try
                    [branchResults, flags, continuationInfo] = NumericalContinuation1D_Quadruped_v2( ...
                        record.X1(:, r), record.X2(:, r), record.Para, radius, solverOptions, options);
                catch ME
                    lines{end + 1} = sprintf('Ray %d failed: %s', r, ME.message); %#ok<AGROW>
                    continue;
                end
                seedPair = struct('X1', record.X1(:, r), 'X2', record.X2(:, r), 'Para', record.Para, ...
                    'source', 'Floquet branch switching', 'parent', parentName, ...
                    'critical_dx', criticalDx, 'switch_radius', record.radius, 'ray', r, ...
                    'gait', {record.info.rays(r).gait});
                obj.Host.SaveContinuation(fullfile(folder, names{i}), branchResults, flags, ...
                    continuationInfo, seedPair, radius, solverOptions);
                saved{end + 1} = names{i}; %#ok<AGROW>
                lines{end + 1} = sprintf('Ray %d: %d points -> %s (%s)', r, size(branchResults, 2), ...
                    names{i}, char(flags(1))); %#ok<AGROW>
            end
            if ~obj.endWork()
                return;
            end
            obj.Host.ShowSavedBranches(saved, parentName);
            c = find(arrayfun(@(e) isequal(e.key, criticalKey), obj.State.critical), 1);
            if strcmp(obj.State.datasetName, parentName) && ~isempty(c)
                obj.selectCritical(c);
            end
            if isempty(lines)
                lines = {'No ray was continued.'};
            end
            obj.UI.SwitchInfoLabel.Text = strjoin(lines, newline);
            obj.Host.SetStatus(sprintf('Branch switching from %s: %d ray(s) continued, saved in %s.\n%s', ...
                parentName, numel(saved), folder, strjoin(lines, newline)));
        end

        function selectCritical(obj, k)
            if any(obj.UI.CriticalDropdown.ItemsData == k)
                obj.UI.CriticalDropdown.Value = k;
                obj.criticalChanged();
            end
        end

        function s = snapshot(obj)
            % state of the tab, for tests
            g = obj.View.Graphics;
            s = struct();
            s.slider = obj.UI.IndexSlider.Value;
            s.input = obj.UI.IndexInput.Value;
            s.total = obj.UI.TotalLabel.Text;
            s.speed = obj.UI.SpeedSlider.Value;
            s.view = struct('Index', obj.View.Index, 'Count', obj.View.Count, ...
                'Message', SLIP_FloquetTab_Quad.OneLine(g.Message.String), ...
                'Title', SLIP_FloquetTab_Quad.OneLine(obj.UI.UnitAxes.Title.String), ...
                'ModesX', g.Modes.XData, 'ModesY', g.Modes.YData, 'TangentX', g.Tangent.XData, ...
                'CursorX', g.Cursor.XData, 'TraceMessage', SLIP_FloquetTab_Quad.OneLine(g.TraceMessage.String));
            s.status = obj.State.status;
            s.statusText = obj.UI.StatusLabel.Text;
            s.files = obj.State.files;
            s.busy = obj.Busy;
            s.crossings = obj.UI.CrossingTable.Data;
            s.critical = obj.State.critical;
            s.selectedCritical = obj.selectedCritical();
            s.switching = obj.State.switching;
            s.rays = obj.UI.RayTable.Data;
            s.markerCount = 0;
            if ~isempty(obj.Marker) && isgraphics(obj.Marker)
                s.markerCount = numel(obj.Marker.XData);
            end
            s.switchText = obj.UI.SwitchInfoLabel.Text;
            s.enable = struct('index', char(obj.UI.IndexSlider.Enable), 'input', char(obj.UI.IndexInput.Enable), ...
                'play', char(obj.UI.PlayButton.Enable), 'pause', char(obj.UI.PauseButton.Enable), ...
                'analyze', char(obj.UI.AnalyzeButton.Enable), 'analyzeText', char(obj.UI.AnalyzeButton.Text));
            s.handles = struct('play', obj.UI.PlayButton, 'pause', obj.UI.PauseButton, ...
                'reset', obj.UI.ResetButton, 'slider', obj.UI.IndexSlider, 'input', obj.UI.IndexInput, ...
                'speed', obj.UI.SpeedSlider, 'analyze', obj.UI.AnalyzeButton, ...
                'crossingTable', obj.UI.CrossingTable, 'rayTable', obj.UI.RayTable, ...
                'unitAxes', obj.UI.UnitAxes, 'traceAxes', obj.UI.TraceAxes);
        end

        %% Widget callbacks
        function traceSelected(obj, index)
            if obj.Host.IsPlaying() || isempty(obj.State.F) || isempty(obj.Host.GetDataset())
                return;
            end
            obj.Host.IndexChanged(index);
        end

        function setAxisMode(obj, value)
            if strcmp(value, 'Fit all')
                obj.View = obj.View.setAxisMode('fit');
            else
                obj.View = obj.View.setAxisMode('unit-circle');
            end
        end

        function crossingSelected(obj, selection)
            rows = unique(selection(:)).';
            if isempty(rows) || isempty(obj.State.F) || rows(1) > numel(obj.State.F.bifurcations)
                obj.UI.CrossingInfoLabel.Text = 'Select a crossing.';
                return;
            end
            b = obj.State.F.bifurcations(rows(1));
            obj.UI.CrossingInfoLabel.Text = obj.crossingDetail(b);
            if ~obj.Host.IsPlaying() && ~isempty(obj.Host.GetDataset())
                obj.Host.SelectIndex(b.columns(1));
            end
        end

        function criticalChanged(obj)
            obj.refreshRayTable();
            obj.refreshControls();
        end

        function rows = selectedCrossings(obj)
            rows = unique(obj.UI.CrossingTable.Selection(:)).';
        end

        function rows = plusOneCrossings(obj)
            rows = [];
            if ~isempty(obj.State.F) && ~isempty(obj.State.F.bifurcations)
                rows = find(strcmp({obj.State.F.bifurcations.type}, '+1'));
            end
        end

        function rows = selectedRays(obj)
            rows = unique(obj.UI.RayTable.Selection(:)).';
        end

        function c = controlState(obj)
            % 'run' or 'stop', polled by FloquetAnalysis_Quadruped_v2 before each column
            c = 'run';
            if obj.StopRequested || ~isgraphics(obj.Host.Figure)
                c = 'stop';
            end
        end

        function onProgress(obj, point, datasetName)
            if ~isgraphics(obj.Host.Figure)
                return;
            end
            obj.UI.StatusLabel.Text = sprintf('Analysing %s: %d of %d columns.', datasetName, ...
                point.index, point.count);
            obj.Host.SetStatus(['Floquet analysis | ' point.message]);
            drawnow;
        end
    end

    methods (Access = private)
        function applyPlayerEnable(obj)
            % without a spectrum the tab neither drives nor follows the player
            e = obj.PlayerEnable;
            if isempty(obj.State.F)
                e = struct('index', 'off', 'play', 'off', 'pause', 'off', 'reset', 'off');
            end
            obj.UI.IndexSlider.Enable = e.index;
            obj.UI.IndexInput.Enable = e.index;
            obj.UI.PlayButton.Enable = e.play;
            obj.UI.PauseButton.Enable = e.pause;
            obj.UI.ResetButton.Enable = e.reset;
        end

        function build(obj, parent, speed)
            ui = struct();
            root = uigridlayout(parent, [1, 1]);
            root.RowHeight = {'1x'}; root.ColumnWidth = {'1x'}; root.Padding = [0 0 0 0];
            tabs = uitabgroup(root);
            spectrumTab = uitab(tabs, 'Title', 'Spectrum');
            bifurcationTab = uitab(tabs, 'Title', 'Bifurcations');
            switchTab = uitab(tabs, 'Title', 'Branch Switching');

            % Spectrum: analysis runner, play and control, multipliers, trace
            grid = uigridlayout(spectrumTab, [4, 1]);
            grid.RowHeight = {'fit', 180, '1x', '0.7x'};
            grid.ColumnWidth = {'1x'}; grid.Padding = [6 6 6 6]; grid.RowSpacing = 8;
            panel = uipanel(grid, 'Title', 'Floquet Analysis');
            g = uigridlayout(panel, [3, 4]);
            g.RowHeight = {'fit', 'fit', 'fit'}; g.ColumnWidth = {'fit', '1x', '1x', '1x'};
            g.Padding = [6 4 6 4]; g.RowSpacing = 5; g.ColumnSpacing = 6;
            l = uilabel(g, 'Text', 'Branch'); l.Layout.Row = 1; l.Layout.Column = 1;
            ui.BranchLabel = uilabel(g, 'Text', 'No branch selected', 'FontWeight', 'bold');
            ui.BranchLabel.Layout.Row = 1; ui.BranchLabel.Layout.Column = [2 4];
            l = uilabel(g, 'Text', 'Spectrum', 'VerticalAlignment', 'top'); l.Layout.Row = 2; l.Layout.Column = 1;
            ui.StatusLabel = uilabel(g, 'Text', '-', 'WordWrap', 'on', 'VerticalAlignment', 'top');
            ui.StatusLabel.Layout.Row = 2; ui.StatusLabel.Layout.Column = [2 4];
            ui.AnalyzeButton = uibutton(g, 'Text', 'Analyze', ...
                'Tooltip', 'Floquet multipliers at every column of the branch (a stopped run resumes)', ...
                'ButtonPushedFcn', @(~, ~) obj.analyze());
            ui.AnalyzeButton.Layout.Row = 3; ui.AnalyzeButton.Layout.Column = [1 2];
            ui.StopButton = uibutton(g, 'Text', 'Stop', 'ButtonPushedFcn', @(~, ~) obj.requestStop());
            ui.StopButton.Layout.Row = 3; ui.StopButton.Layout.Column = 3;
            ui.ViewDropdown = uidropdown(g, 'Items', {'Unit circle', 'Fit all'}, 'Value', 'Unit circle', ...
                'Tooltip', 'Axis range of the multiplier plot', ...
                'ValueChangedFcn', @(s, ~) obj.setAxisMode(s.Value));
            ui.ViewDropdown.Layout.Row = 3; ui.ViewDropdown.Layout.Column = 4;

            % Play and Control: same layout as the Oscillator Plot tab
            panel = uipanel(grid, 'Title', 'Play and Control');
            g = uigridlayout(panel, [3, 1]);
            g.RowHeight = {'1x', '1x', '1x'}; g.ColumnWidth = {'1x'}; g.Padding = [6 4 6 4]; g.RowSpacing = 5;
            row = SLIP_FloquetTab_Quad.CenteredRow(g, 1, {'0.1x', '0.8x', '0.1x'}, [1, 4]);
            row.ColumnWidth = {'fit', '1x', 58, 'fit'}; row.ColumnSpacing = 5;
            uilabel(row, 'Text', 'Current Index');
            ui.IndexSlider = uislider(row, 'Limits', [1 2], 'Value', 1, 'MajorTicks', [], 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) obj.Host.IndexChanged(e.Value), ...
                'ValueChangedFcn', @(s, ~) obj.Host.IndexChanged(s.Value));
            box = uigridlayout(row, [3, 1]);
            box.Layout.Column = 3;
            box.RowHeight = {'0.15x', '0.7x', '0.15x'}; box.ColumnWidth = {'1x'};
            box.Padding = [0 0 0 0]; box.RowSpacing = 0;
            ui.IndexInput = uieditfield(box, 'numeric', 'Value', 1, 'RoundFractionalValues', 'on', ...
                'ValueChangedFcn', @(s, ~) obj.Host.IndexChanged(s.Value));
            ui.IndexInput.Layout.Row = 2;
            ui.TotalLabel = uilabel(row, 'Text', '/ 0');
            ui.TotalLabel.Layout.Column = 4;
            row = SLIP_FloquetTab_Quad.CenteredRow(g, 2, {'0.1x', '0.8x', '0.1x'}, [1, 4]);
            row.ColumnWidth = {'fit', 'fit', '1x', 'fit'}; row.ColumnSpacing = 4;
            uilabel(row, 'Text', 'Playing Speed');
            uilabel(row, 'Text', 'Slow', 'FontSize', 10);
            ui.SpeedSlider = uislider(row, 'Limits', [1 3], 'Value', speed, 'MajorTicks', [], 'MinorTicks', [], ...
                'ValueChangedFcn', @(s, ~) obj.Host.SetSpeed(s.Value));
            uilabel(row, 'Text', 'Fast', 'FontSize', 10);
            row = SLIP_FloquetTab_Quad.CenteredRow(g, 3, {'0.15x', '0.7x', '0.15x'}, [1, 3]);
            row.ColumnWidth = {'1x', '1x', '1x'}; row.ColumnSpacing = 5;
            ui.PlayButton = uibutton(row, 'Text', 'Play', ...
                'Tooltip', 'Play along the branch (the Oscillator Plot plays too)', ...
                'ButtonPushedFcn', @(~, ~) obj.Host.Play());
            ui.PauseButton = uibutton(row, 'Text', 'Pause', 'ButtonPushedFcn', @(~, ~) obj.Host.Pause());
            ui.ResetButton = uibutton(row, 'Text', 'Reset', ...
                'Tooltip', 'Stop and return to the first solution of the branch', ...
                'ButtonPushedFcn', @(~, ~) obj.Host.Reset());

            panel = uipanel(grid, 'Title', 'Floquet Multipliers');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'}; g.Padding = [4 4 4 4];
            ui.UnitAxes = uiaxes(g);
            SLIP_FloquetTab_Quad.QuietAxes(ui.UnitAxes);
            panel = uipanel(grid, 'Title', 'Along the Branch');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'}; g.Padding = [4 4 4 4];
            ui.TraceAxes = uiaxes(g);
            SLIP_FloquetTab_Quad.QuietAxes(ui.TraceAxes);

            % Bifurcations: detected crossings, refinement to the critical orbit
            grid = uigridlayout(bifurcationTab, [3, 1]);
            grid.RowHeight = {'1x', 'fit', 'fit'}; grid.ColumnWidth = {'1x'};
            grid.Padding = [6 6 6 6]; grid.RowSpacing = 8;
            panel = uipanel(grid, 'Title', 'Detected Crossings');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'}; g.Padding = [4 4 4 4];
            ui.CrossingTable = uitable(g, ...
                'ColumnName', {'#', 'Type', 'Cols', 'dx', 'Critical dx', 'Status'}, ...
                'ColumnWidth', {28, 52, 64, '5x', '6x', '5x'}, 'RowName', {}, ...
                'Data', cell(0, 6), 'SelectionType', 'row', 'Multiselect', 'on', ...
                'SelectionChangedFcn', @(s, ~) obj.crossingSelected(s.Selection));
            panel = uipanel(grid, 'Title', 'Critical Orbits');
            g = uigridlayout(panel, [2, 3]);
            g.RowHeight = {'fit', 'fit'}; g.ColumnWidth = {'1x', '1x', '1x'};
            g.Padding = [6 4 6 4]; g.RowSpacing = 5; g.ColumnSpacing = 6;
            ui.RefineButton = uibutton(g, 'Text', 'Refine Selected', ...
                'Tooltip', 'Locate the orbit where the multiplier crosses, between the bracket columns', ...
                'ButtonPushedFcn', @(~, ~) obj.refine(obj.selectedCrossings()));
            ui.RefineAllButton = uibutton(g, 'Text', 'Refine All +1', ...
                'ButtonPushedFcn', @(~, ~) obj.refine(obj.plusOneCrossings()));
            ui.RefineStopButton = uibutton(g, 'Text', 'Stop', 'Tooltip', 'Stop after the current orbit', ...
                'ButtonPushedFcn', @(~, ~) obj.requestStop());
            ui.ShowCriticalBox = uicheckbox(g, 'Text', 'Show critical orbits in the State Plot', ...
                'Value', true, 'ValueChangedFcn', @(~, ~) obj.refreshMarkers());
            ui.ShowCriticalBox.Layout.Row = 2; ui.ShowCriticalBox.Layout.Column = [1 3];
            panel = uipanel(grid, 'Title', 'Selected Crossing');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'fit'}; g.ColumnWidth = {'1x'}; g.Padding = [6 4 6 4];
            ui.CrossingInfoLabel = uilabel(g, 'Text', 'Select a crossing.', 'WordWrap', 'on', ...
                'VerticalAlignment', 'top');

            % Branch switching: critical orbit -> rays -> continuation
            grid = uigridlayout(switchTab, [4, 1]);
            grid.RowHeight = {'fit', '1x', 'fit', 'fit'}; grid.ColumnWidth = {'1x'};
            grid.Padding = [6 6 6 6]; grid.RowSpacing = 8;
            panel = uipanel(grid, 'Title', 'Critical Orbit (+1)');
            g = uigridlayout(panel, [2, 3]);
            g.RowHeight = {'fit', 'fit'}; g.ColumnWidth = {'fit', '1x', '1x'};
            g.Padding = [6 4 6 4]; g.RowSpacing = 5; g.ColumnSpacing = 6;
            uilabel(g, 'Text', 'Orbit');
            ui.CriticalDropdown = uidropdown(g, 'Items', {'(no refined +1 crossing)'}, 'ItemsData', 0, ...
                'ValueChangedFcn', @(~, ~) obj.criticalChanged());
            ui.CriticalDropdown.Layout.Column = [2 3];
            uilabel(g, 'Text', 'Radius');
            ui.SwitchRadiusInput = uieditfield(g, 'numeric', 'Value', 0.01, 'Limits', [1e-6 1], ...
                'LowerLimitInclusive', 'off', ...
                'Tooltip', 'Distance of the first seed from the critical orbit (section coordinates)');
            ui.FindRaysButton = uibutton(g, 'Text', 'Find Rays', ...
                'Tooltip', 'Seed pairs on every branch through the critical orbit other than this one', ...
                'ButtonPushedFcn', @(~, ~) obj.findRays());
            panel = uipanel(grid, 'Title', 'Rays');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'}; g.Padding = [4 4 4 4];
            ui.RayTable = uitable(g, ...
                'ColumnName', {'Ray', 'Gait X1', 'Gait X2', 'Residual', 'Parent dist.'}, ...
                'ColumnWidth', {36, '1x', '1x', '1x', '1x'}, 'RowName', {}, ...
                'Data', cell(0, 5), 'SelectionType', 'row', 'Multiselect', 'on');
            panel = uipanel(grid, 'Title', 'Continue Rays');
            g = uigridlayout(panel, [3, 4]);
            g.RowHeight = {'fit', 'fit', 'fit'}; g.ColumnWidth = {'fit', '1x', 'fit', '1x'};
            g.Padding = [6 4 6 4]; g.RowSpacing = 5; g.ColumnSpacing = 6;
            uilabel(g, 'Text', 'Steps');
            ui.StepsInput = uieditfield(g, 'numeric', 'Value', 30, 'Limits', [1 100000], ...
                'RoundFractionalValues', 'on');
            uilabel(g, 'Text', 'Radius');
            ui.RayRadiusInput = uieditfield(g, 'numeric', 'Value', 0.05, 'Limits', [1e-6 10], ...
                'LowerLimitInclusive', 'off');
            l = uilabel(g, 'Text', 'File name'); l.Layout.Row = 2; l.Layout.Column = 1;
            ui.RayNameInput = uieditfield(g, 'text', 'Value', 'Ray', ...
                'Tooltip', 'Saved as <name><ray>.mat in the Data Info folder');
            ui.RayNameInput.Layout.Row = 2; ui.RayNameInput.Layout.Column = [2 4];
            ui.ContinueButton = uibutton(g, 'Text', 'Continue Selected', ...
                'ButtonPushedFcn', @(~, ~) obj.continueRays(obj.selectedRays()));
            ui.ContinueButton.Layout.Row = 3; ui.ContinueButton.Layout.Column = [1 2];
            ui.ContinueStopButton = uibutton(g, 'Text', 'Stop', 'ButtonPushedFcn', @(~, ~) obj.requestStop());
            ui.ContinueStopButton.Layout.Row = 3; ui.ContinueStopButton.Layout.Column = [3 4];
            panel = uipanel(grid, 'Title', 'Result');
            g = uigridlayout(panel, [1, 1]); g.RowHeight = {'fit'}; g.ColumnWidth = {'1x'}; g.Padding = [6 4 6 4];
            ui.SwitchInfoLabel = uilabel(g, 'Text', '-', 'WordWrap', 'on', 'VerticalAlignment', 'top');

            obj.UI = ui;
            obj.View = SLIP_Floquet_Quad(ui.UnitAxes, ui.TraceAxes, ...
                struct('SelectFcn', @(index) obj.traceSelected(index)));
        end

        function ensureBranch(obj, dataset)
            if strcmp(obj.State.datasetName, dataset.filename) && ...
                    strcmp(obj.State.folder, SLIP_FloquetTab_Quad.DatasetFolder(dataset)) && ...
                    isequaln(obj.State.results, dataset.results)
                return;
            end
            obj.loadBranch(dataset);
        end

        function loadBranch(obj, dataset)
            obj.deleteMarkers();
            state = SLIP_FloquetTab_Quad.EmptyState();
            state.datasetName = dataset.filename;
            state.folder = SLIP_FloquetTab_Quad.DatasetFolder(dataset);
            state.results = dataset.results;
            state.count = size(dataset.results, 2);
            if size(dataset.results, 1) ~= 29
                state.status = 'unsupported';
            elseif isempty(state.folder)
                state.status = 'unsaved';
            else
                state.files = BranchFloquetFiles(state.folder, dataset.filename);
                [state.F, state.info, state.status] = ...
                    SLIP_FloquetTab_Quad.ReadAnalysis(state.files.analysis, dataset.results);
                if ~isempty(state.F)
                    state.critical = SLIP_FloquetTab_Quad.ReadCache(state.files.critical, 'critical', ...
                        SLIP_FloquetTab_Quad.EmptyCritical(), dataset.results);
                    state.switching = SLIP_FloquetTab_Quad.ReadCache(state.files.switching, 'switching', ...
                        SLIP_FloquetTab_Quad.EmptySwitching(), dataset.results);
                end
            end
            obj.State = state;
            obj.View = obj.View.setData(state.F, state.count);
            obj.ViewIsClear = false;
            switch state.status
                case 'stale'
                    message = sprintf('The stored spectrum is of\nanother version of this\nbranch. Press Analyze.');
                case 'unreadable'
                    message = sprintf('The stored spectrum\ncannot be read.\nPress Analyze.');
                case 'unsupported'
                    message = sprintf('Floquet analysis needs\nstate, timing and\nparameters (29 rows).');
                case 'unsaved'
                    message = sprintf('Save this branch\nto a file to\nanalyse it.');
                otherwise
                    message = '';
            end
            if ~isempty(message)
                obj.View.Graphics.Message.String = message;
            end
            [~, stem] = fileparts(dataset.filename);
            obj.UI.RayNameInput.Value = [stem '_ray'];
            obj.refreshPanels();
        end

        function refreshPanels(obj)
            ui = obj.UI;
            if isempty(obj.State.datasetName)
                ui.BranchLabel.Text = 'No branch selected';
            else
                ui.BranchLabel.Text = obj.State.datasetName;
            end
            ui.StatusLabel.Text = obj.statusText();
            ui.StatusLabel.Tooltip = '';
            if isstruct(obj.State.files)
                ui.StatusLabel.Tooltip = obj.State.files.analysis;
            end
            ui.CrossingTable.Data = obj.crossingRows();
            ui.CrossingInfoLabel.Text = 'Select a crossing.';
            obj.refreshCriticalDropdown();
            obj.refreshRayTable();
            obj.refreshMarkers();
            obj.refreshControls();
            obj.applyPlayerEnable();
        end

        function text = statusText(obj)
            state = obj.State;
            switch state.status
                case 'complete'
                    text = sprintf('Complete: %d columns, %d accepted. %s', state.count, ...
                        nnz(state.F.accepted), SLIP_FloquetTab_Quad.CrossingSummary(state.F));
                case 'partial'
                    text = sprintf('Partial: %d of %d columns analysed. %s Press Resume to go on.', ...
                        SLIP_FloquetTab_Quad.ColumnsDone(state.F, state.info), state.count, ...
                        SLIP_FloquetTab_Quad.CrossingSummary(state.F));
                case 'none'
                    if isempty(state.datasetName)
                        text = '-';
                    else
                        text = 'Not analysed.';
                    end
                case 'stale'
                    text = 'The stored spectrum does not match this branch (the branch changed). Analyze again.';
                case 'unreadable'
                    text = 'The stored spectrum cannot be read. Analyze again.';
                case 'unsupported'
                    text = 'Needs a branch with 29 rows (state, timing and parameters).';
                case 'unsaved'
                    text = 'This branch is not saved to a file.';
                otherwise
                    text = state.status;
            end
        end

        function rows = crossingRows(obj)
            rows = cell(0, 6);
            if isempty(obj.State.F) || ~isfield(obj.State.F, 'bifurcations')
                return;
            end
            B = obj.State.F.bifurcations;
            rows = cell(numel(B), 6);
            for k = 1:numel(B)
                criticalText = '';
                refineText = 'not refined';
                c = SLIP_FloquetTab_Quad.FindCritical(obj.State.critical, B(k));
                if c > 0
                    info = obj.State.critical(c).info;
                    refineText = char(string(info.status));
                    if isfield(info, 'dx') && isfinite(info.dx)
                        criticalText = sprintf('%.8f', info.dx);
                    end
                end
                rows(k, :) = {k, B(k).type, sprintf('%d-%d', B(k).columns), ...
                    sprintf('%.6f', B(k).coordinate), criticalText, refineText};
            end
        end

        function refreshCriticalDropdown(obj)
            items = {'(no refined +1 crossing)'};
            data = 0;
            C = obj.State.critical;
            for k = 1:numel(C)
                if strcmp(C(k).type, '+1') && ~isempty(C(k).Zc)
                    items{end + 1} = sprintf('dx = %.6f  (columns %d-%d, %s)', C(k).info.dx, ...
                        C(k).columns, char(string(C(k).info.status))); %#ok<AGROW>
                    data(end + 1) = k; %#ok<AGROW>
                end
            end
            if numel(items) > 1
                items(1) = [];
                data(1) = [];
            end
            previous = obj.UI.CriticalDropdown.Value;
            set(obj.UI.CriticalDropdown, 'Items', items, 'ItemsData', data);
            if isnumeric(previous) && isscalar(previous) && any(data == previous)
                obj.UI.CriticalDropdown.Value = previous;
            end
        end

        function k = selectedCritical(obj)
            k = 0;
            value = obj.UI.CriticalDropdown.Value;
            if isnumeric(value) && isscalar(value) && value >= 1 && value <= numel(obj.State.critical)
                k = value;
            end
        end

        function refreshRayTable(obj)
            rows = cell(0, 5);
            obj.State.switchIndex = 0;
            k = obj.selectedCritical();
            if k > 0
                key = obj.State.critical(k).key;
                for j = numel(obj.State.switching):-1:1
                    if isequal(obj.State.switching(j).key, key)
                        obj.State.switchIndex = j;
                        break;
                    end
                end
            end
            j = obj.State.switchIndex;
            if j > 0
                record = obj.State.switching(j);
                rays = record.info.rays;
                rows = cell(numel(rays), 5);
                for r = 1:numel(rays)
                    rows(r, :) = {r, char(string(rays(r).gait{1})), char(string(rays(r).gait{2})), ...
                        sprintf('%.1e', rays(r).residuals(end)), sprintf('%.3g', rays(r).parent_distance)};
                end
                obj.UI.SwitchInfoLabel.Text = sprintf('%s (radius %g, %.0f s).', ...
                    char(string(record.info.status)), record.radius, record.seconds);
            elseif k > 0
                obj.UI.SwitchInfoLabel.Text = 'Press Find Rays.';
            elseif ~isempty(obj.State.F)
                obj.UI.SwitchInfoLabel.Text = 'Refine a +1 crossing first (Bifurcations tab).';
            else
                obj.UI.SwitchInfoLabel.Text = '-';
            end
            obj.UI.RayTable.Data = rows;
        end

        function deleteMarkers(obj)
            if ~isempty(obj.Marker) && isgraphics(obj.Marker)
                delete(obj.Marker);
            end
            obj.Marker = gobjects(0);
        end

        function text = crossingDetail(obj, b)
            lines = {sprintf('%s crossing of mode %d between columns %d and %d (dx %.6f to %.6f).', ...
                b.type, b.mode, b.columns, obj.State.results(1, b.columns))};
            lines{end + 1} = sprintf('Multiplier %s at column %d, %s at column %d.', ...
                SLIP_FloquetTab_Quad.FormatMultiplier(b.multiplier(1)), b.columns(1), ...
                SLIP_FloquetTab_Quad.FormatMultiplier(b.multiplier(2)), b.columns(2));
            k = SLIP_FloquetTab_Quad.FindCritical(obj.State.critical, b);
            if k > 0
                info = obj.State.critical(k).info;
                lines{end + 1} = sprintf('Critical orbit at dx = %.10g (%s, %.0f s).', info.dx, ...
                    char(string(info.status)), obj.State.critical(k).seconds);
            else
                lines{end + 1} = 'Not refined yet.';
            end
            text = strjoin(lines, newline);
        end

        function beginWork(obj)
            obj.Busy = true;
            obj.StopRequested = false;
            obj.Host.SetBusy(true);
            obj.refreshControls();
            drawnow;
        end

        function alive = endWork(obj)
            obj.Busy = false;
            obj.StopRequested = false;
            alive = isgraphics(obj.Host.Figure);
            if ~alive
                return;
            end
            obj.Host.SetBusy(false);
            obj.refreshControls();
        end

        function alert(obj, message, titleText)
            fig = obj.Host.Figure;
            if isgraphics(fig) && strcmp(fig.Visible, 'on')
                uialert(fig, message, titleText);
            elseif isgraphics(fig)
                obj.Host.SetStatus([titleText ': ' message]);
            end
        end

        function choice = confirm(obj, message, titleText, options, defaultOption)
            choice = defaultOption;
            fig = obj.Host.Figure;
            if isgraphics(fig) && strcmp(fig.Visible, 'on')
                choice = uiconfirm(fig, message, titleText, 'Options', options, ...
                    'DefaultOption', defaultOption, 'CancelOption', defaultOption);
            end
        end
    end

    methods (Static)
        function state = EmptyState()
            state = struct('datasetName', '', 'folder', '', 'files', [], 'count', 0, ...
                'results', [], 'F', [], 'info', [], 'status', 'none', ...
                'critical', SLIP_FloquetTab_Quad.EmptyCritical(), ...
                'switching', SLIP_FloquetTab_Quad.EmptySwitching(), 'switchIndex', 0);
        end

        function critical = EmptyCritical()
            critical = struct('key', {}, 'type', {}, 'columns', {}, 'mode', {}, 'ends', {}, ...
                'record', {}, 'Zc', {}, 'Para', {}, 'info', {}, 'seconds', {});
        end

        function switching = EmptySwitching()
            switching = struct('key', {}, 'type', {}, 'ends', {}, 'radius', {}, 'X1', {}, ...
                'X2', {}, 'Para', {}, 'info', {}, 'seconds', {});
        end

        function folder = DatasetFolder(dataset)
            folder = '';
            if isfield(dataset, 'folder') && ~isempty(dataset.folder)
                folder = char(string(dataset.folder));
            end
        end

        function [F, info, status] = ReadAnalysis(file, branchResults)
            % stored spectrum of a branch: 'none' | 'complete' | 'partial' |
            % 'stale' (stored for another version of the branch) | 'unreadable'
            F = []; info = []; status = 'none';
            if ~isfile(file)
                return;
            end
            warningState = warning('off', 'MATLAB:load:variableNotFound');
            restoreWarning = onCleanup(@() warning(warningState));
            try
                S = load(file, 'results', 'floquet_results', 'info');
            catch
                status = 'unreadable';
                return;
            end
            if ~isfield(S, 'results') || ~isfield(S, 'floquet_results')
                status = 'unreadable';
                return;
            end
            if ~isequaln(S.results, branchResults)
                status = 'stale';
                return;
            end
            F = S.floquet_results;
            if isfield(S, 'info')
                info = S.info;
            end
            status = 'complete';
            if SLIP_FloquetTab_Quad.ColumnsDone(F, info) < size(branchResults, 2)
                status = 'partial';
            end
        end

        function done = ColumnsDone(F, info)
            done = numel(unique(F.indices));
            if isstruct(info) && isfield(info, 'n_not_run')
                done = done - info.n_not_run;
            end
        end

        function records = ReadCache(file, name, records, branchResults)
            % stored records whose bracket columns are unchanged on this branch
            if ~isfile(file)
                return;
            end
            try
                S = load(file, name);
                stored = S.(name);
            catch
                return;
            end
            keep = false(1, numel(stored));
            for k = 1:numel(stored)
                columns = stored(k).key(1:2);
                keep(k) = all(columns >= 1 & columns <= size(branchResults, 2)) && ...
                    isequaln(stored(k).ends, branchResults(:, columns));
            end
            records = stored(keep);
        end

        function text = CrossingSummary(F)
            types = {};
            if isfield(F, 'bifurcations') && ~isempty(F.bifurcations)
                types = {F.bifurcations.type};
            end
            text = sprintf('Crossings: %d at +1, %d at -1, %d complex.', nnz(strcmp(types, '+1')), ...
                nnz(strcmp(types, '-1')), nnz(strcmp(types, 'complex')));
        end

        function k = FindCritical(critical, b)
            k = 0;
            for j = 1:numel(critical)
                if isequal(critical(j).key, [b.columns b.mode]) && strcmp(critical(j).type, b.type)
                    k = j;
                    return;
                end
            end
        end

        function text = FormatMultiplier(z)
            if abs(imag(z)) < 1e-12
                text = sprintf('%.6f', real(z));
            else
                text = sprintf('%.5f%+.5fi', real(z), imag(z));
            end
        end

        function state = OnOff(value)
            if value
                state = 'on';
            else
                state = 'off';
            end
        end

        function text = OneLine(value)
            % text of a graphics String (char, char matrix, cell or string) on one line
            if isempty(value)
                text = '';
                return;
            end
            if ischar(value)
                value = cellstr(value);
            end
            text = char(join(strip(string(value(:))), ' '));
            text = strrep(text, newline, ' ');
        end

        function row = CenteredRow(parent, rowIndex, heights, shape)
            % a control row centred in a band of PARENT's row ROWINDEX, as in
            % the Oscillator Plot tab (HEIGHTS = {margin, row, margin})
            band = uigridlayout(parent, [3, 1]);
            band.Layout.Row = rowIndex;
            band.RowHeight = heights; band.ColumnWidth = {'1x'};
            band.Padding = [0 0 0 0]; band.RowSpacing = 0;
            row = uigridlayout(band, shape);
            row.Layout.Row = 2;
            row.Padding = [0 0 0 0];
        end

        function QuietAxes(axisHandle)
            try, axtoolbar(axisHandle, {}); catch, end %#ok<NOCOMMA>
            try, disableDefaultInteractivity(axisHandle); catch, end %#ok<NOCOMMA>
        end
    end
end
