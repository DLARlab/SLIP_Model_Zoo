function T = Test_FloquetTab_v2(options)
%TEST_FLOQUETTAB_V2 Checks of the Floquet tab of SLIP_Quadruped_GUI (Phase 5).
%   T = Test_FloquetTab_v2 opens the GUI with an invisible figure and runs
%     V5.1  path: the v2 Floquet code and the graphics class are on the
%           path, the legacy 2_Floquet_Analysis_v2 and _scratch folders are not
%     V5.2  sync: on BD1 BE (stored spectrum) the index slider and field of
%           both tabs, the current solution and the unit circle agree when
%           any of them is changed; the multipliers drawn are the stored
%           ones; selecting a crossing jumps to its bracket column
%     V5.3  player: Play in either tab plays both, Pause in either stops
%           both, the speed sliders follow each other, playing stops at
%           the last index, Reset returns both tabs to index 1
%     V5.4  removed / not selected: removing the current solution (also
%           while playing) or selecting a branch without one puts both
%           tabs at index 1; deleting the branch clears both
%     V5.5  workflow on a branch without a spectrum (a slice of BD1 BE
%           around the BE->FE point, copied to a temporary folder): the
%           unit circle says it is not analysed, the tab's index and
%           player controls are greyed and it does not follow the player
%           (the Oscillator Plot plays alone); after Analyze it joins the
%           player at its current index;
%           Analyze, Stop (partial), Resume (complete, same multipliers as
%           the stored BE spectrum); Refine the '+1' crossing (dx of the
%           BD1 verification); Find Rays; Continue a ray (file saved,
%           plotted, parent still selected)
%     V5.6  storage: spectrum, log, critical orbits and rays are in the
%           sibling folder <data folder>_Floquet, the data folder holds only
%           branches; reloading restores them; a changed branch is 'stale'
%   OPTIONS fields: Workflow (true) runs V5.5 and V5.6; SnapshotFolder ('')
%   saves PNGs of the GUI there.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, Phase 5.

    if nargin < 1 || isempty(options), options = struct(); end
    if ~isfield(options, 'Workflow'), options.Workflow = true; end
    if ~isfield(options, 'SnapshotFolder'), options.SnapshotFolder = ''; end
    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(root);
    canonical = fullfile(root, 'P2_All_Common_Quadrupedal_Gaits', '0_Road_Map_v2_Canonical');
    canonicalFloquet = [canonical '_Floquet'];
    rows = cell(0, 4);

    [fig, api] = SLIP_Quadruped_GUI('Visible', 'off');
    closer = onCleanup(@() CloseGUI(fig));
    h = api.GetState().handles;
    SelectFloquetTab(fig);

    %% V5.1 path
    p = strsplit(path, pathsep);
    legacyOn = any(contains(p, '2_Floquet_Analysis_v2'));
    scratchOn = any(contains(p, [filesep '_scratch']));
    where = {which('FloquetAnalysis_Quadruped_v2'), which('SLIP_Floquet_Quad'), which('BranchFloquetFiles'), ...
        which('CriticalOrbitRefinement_Quadruped_v2'), which('BranchSwitching_Quadruped_v2')};
    found = all(~cellfun(@isempty, where)) && all(contains(where(1:3), {'2_Floquet_Algorithm', ...
        'GraphicFunctions', '2_Floquet_Algorithm'}));
    rows(end+1,:) = {'V5.1', 'v2 Floquet code on the path, legacy and scratch off', ...
        found && ~legacyOn && ~scratchOn, sprintf('legacy on %d, scratch on %d, resolved %d', ...
        legacyOn, scratchOn, found)};

    %% V5.2 sync on a branch with a stored spectrum
    name = 'BD1_10_20_2_BE.mat';
    S = load(fullfile(canonicalFloquet, 'BD1_10_20_2_BE_floquet.mat'), 'floquet_results');
    F = S.floquet_results;
    api.LoadDataset(canonical, name);
    s = api.GetState();
    N = s.view.Count;
    ok = strcmp(s.floquetStatus, 'complete') && N == numel(F.indices) && AllAt(s, 1) && ...
        all(strcmp(s.enable.floquetIndex, 'on'));
    details = {sprintf('status %s, %d columns, start %s', s.floquetStatus, N, IndexText(s))};
    api.SelectIndex(120);                                     ok = ok & Synced(api, 120); details{end+1} = 'SelectIndex';
    Drive(h.floquetSlider, 200);                              ok = ok & Synced(api, 200); details{end+1} = 'Floquet slider';
    Drive(h.floquetInput, 250);                               ok = ok & Synced(api, 250); details{end+1} = 'Floquet index';
    Drive(h.oscillatorSlider, 260);                           ok = ok & Synced(api, 260); details{end+1} = 'Oscillator slider';
    Drive(h.oscillatorInput, 270);                            ok = ok & Synced(api, 270); details{end+1} = 'Oscillator index';
    s = api.GetState();
    lambda = F.multipliers(:, 270);
    [~, t] = min(abs(lambda - 1));
    others = lambda(setdiff(1:8, t));
    drawn = complex(s.view.ModesX(:), s.view.ModesY(:));
    multiplierError = max(abs(sort(drawn) - sort(others)));
    ok = ok && multiplierError < 1e-12 && abs(s.view.TangentX - real(lambda(t))) < 1e-12;
    b = find(strcmp({F.bifurcations.type}, '+1'), 1);
    h.crossingTable.Selection = b;
    h.crossingTable.SelectionChangedFcn(h.crossingTable, []);
    jumped = Synced(api, F.bifurcations(b).columns(1));
    ok = ok && jumped;
    rows(end+1,:) = {'V5.2', 'slider, index field, current solution and unit circle stay synchronised', ok, ...
        sprintf('%s; drawn multipliers vs stored %.1e; crossing %d jumps to column %d: %d', ...
        details{1}, multiplierError, b, F.bifurcations(b).columns(1), jumped)};
    Snapshot(fig, options.SnapshotFolder, 'v52_BE_index');

    %% V5.3 shared player
    api.SelectIndex(N - 15);
    h.floquetSpeed.Value = 3;
    h.floquetSpeed.ValueChangedFcn(h.floquetSpeed, []);
    s = api.GetState();
    speedOk = all(s.speed == 3);
    Push(h.floquetPlay);
    pause(0.15);
    s1 = api.GetState();
    Push(h.oscillatorPause);
    s2 = api.GetState();
    pause(0.3);
    s3 = api.GetState();
    pauseOk = s1.playing && ~s2.playing && s3.playerIndex == s2.playerIndex && s2.playerIndex > N - 15 ...
        && Synced(api, s2.playerIndex);
    Push(h.oscillatorPlay);
    WaitFor(@() ~api.GetState().playing, 30);
    s4 = api.GetState();
    endOk = ~s4.playing && AllAt(s4, N);
    Push(h.floquetReset);
    s5 = api.GetState();
    resetOk = AllAt(s5, 1) && isequal(s5.cursorIndex, 1);
    Push(h.oscillatorReset);
    resetOk = resetOk && AllAt(api.GetState(), 1);
    rows(end+1,:) = {'V5.3', 'one player: Play/Pause in either tab, speed, end of branch, Reset', ...
        speedOk && pauseOk && endOk && resetOk, sprintf(['speed %d; played to %d then paused ' ...
        '(held %d); end %s; reset %s'], speedOk, s2.playerIndex, s3.playerIndex == s2.playerIndex, ...
        IndexText(s4), IndexText(s5))};

    %% V5.4 removed / not selected
    api.SelectIndex(300);
    Push(h.removeSelected);
    s = api.GetState();
    removedOk = isempty(s.cursorIndex) && AllAt(s, 1);
    details = {sprintf('removed: %s', IndexText(s))};
    api.SelectIndex(10);
    Push(h.floquetPlay);
    pause(0.15);
    Push(h.removeSelected);
    s = api.GetState();
    removedPlayingOk = ~s.playing && AllAt(s, 1);
    details{end+1} = sprintf('removed while playing: playing %d, %s', s.playing, IndexText(s));
    api.SelectIndex(50);
    api.LoadDataset(canonical, 'BD1_10_20_2_FE.mat');
    s = api.GetState();
    FE = load(fullfile(canonicalFloquet, 'BD1_10_20_2_FE_floquet.mat'), 'results');
    otherOk = strcmp(s.selectedDataset, 'BD1_10_20_2_FE.mat') && strcmp(s.cursorDataset, name) && ...
        AllAt(s, 1) && strcmp(s.floquetStatus, 'complete') && s.view.Count == size(FE.results, 2);
    details{end+1} = sprintf('other branch selected: %s, status %s', IndexText(s), s.floquetStatus);
    api.DeleteSelectedDataset();
    s = api.GetState();
    deletedOk = isempty(s.selectedDataset) && strcmp(s.oscillatorTotal, '/ 0') && ...
        strcmp(s.floquetTotal, '/ 0') && s.view.Count == 0 && strcmp(s.floquetStatus, 'none') && ...
        strcmp(s.enable.play{1}, 'off') && strcmp(s.enable.play{2}, 'off');
    details{end+1} = sprintf('deleted: totals %s %s, view %d', s.oscillatorTotal, s.floquetTotal, s.view.Count);
    rows(end+1,:) = {'V5.4', 'removed or no current solution -> index 1; deleted branch -> cleared', ...
        removedOk && removedPlayingOk && otherOk && deletedOk, strjoin(details, '; ')};

    if options.Workflow
        rows = [rows; Workflow(api, h, fig, canonical, canonicalFloquet, options)];
    end
    T = cell2table(rows, 'VariableNames', {'Check', 'Description', 'Pass', 'Detail'});
    disp(T(:, {'Check', 'Pass', 'Detail'}));
    fprintf('Floquet tab: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

function rows = Workflow(api, h, fig, canonical, canonicalFloquet, options)
    rows = cell(0, 4);
    S = load(fullfile(canonicalFloquet, 'BD1_10_20_2_BE_floquet.mat'), 'results', 'floquet_results');
    F = S.floquet_results;
    k = find(strcmp({F.bifurcations.type}, '+1') & abs([F.bifurcations.coordinate] - 4.8336) < 0.05, 1);
    columns = F.bifurcations(k).columns(1) - 3 : F.bifurcations(k).columns(2) + 3;
    results = S.results(:, columns);
    work = fullfile(tempdir, ['floquet_tab_test_' datestr(now, 'yyyymmdd_HHMMSS')]); %#ok<TNOW1,DATST>
    dataFolder = fullfile(work, 'Branches');
    mkdir(dataFolder);
    save(fullfile(dataFolder, 'BE_slice.mat'), 'results');
    n = numel(columns);
    fprintf('Workflow folder: %s (BE columns %d-%d)\n', dataFolder, columns(1), columns(end));

    %% V5.5 not analysed: message, playing works
    api.LoadDataset(dataFolder, 'BE_slice.mat');
    s = api.GetState();
    noneOk = strcmp(s.floquetStatus, 'none') && contains(s.view.Message, 'No Floquet analysis') && ...
        strcmp(s.enable.analyze, 'on') && strcmp(s.enable.analyzeText, 'Analyze') && s.view.Count == n && ...
        all(strcmp(s.enable.floquetIndex, 'off')) && strcmp(s.enable.play{2}, 'off') && ...
        strcmp(s.enable.play{1}, 'on');          % the Floquet tab is not coupled to the player
    Push(h.oscillatorReset);
    Push(h.oscillatorPlay);
    WaitFor(@() ~api.GetState().playing, 20);
    s = api.GetState();
    playOk = s.playerIndex == n && s.oscillatorSlider == n && s.floquetSlider == 1 && ...
        s.view.Index == 1 && contains(s.view.Message, 'No Floquet analysis');
    Snapshot(fig, options.SnapshotFolder, 'v55_not_analysed');

    %% Analyze, Stop -> partial, Resume -> complete
    stopper = timer('StartDelay', 6, 'TimerFcn', @(~, ~) api.StopFloquet());
    start(stopper);
    t0 = tic;
    api.AnalyzeBranch();
    stopSeconds = toc(t0);
    delete(stopper);
    s = api.GetState();
    partialOk = strcmp(s.floquetStatus, 'partial') && strcmp(s.enable.analyzeText, 'Resume') && ...
        contains(s.floquetStatusText, 'Partial');
    partialText = s.floquetStatusText;
    t0 = tic;
    api.AnalyzeBranch();
    resumeSeconds = toc(t0);
    s = api.GetState();
    G = load(s.floquetFiles.analysis, 'floquet_results');
    G = G.floquet_results;
    spectrumError = 0;
    for j = 1:n
        a = sort(G.multipliers(:, j));
        b = sort(F.multipliers(:, columns(j)));
        spectrumError = max(spectrumError, max(abs(a - b)));
    end
    crossingRows = s.crossings;
    plus = find(strcmp(crossingRows(:, 2), '+1'));
    completeOk = strcmp(s.floquetStatus, 'complete') && strcmp(s.enable.analyzeText, 'Recompute') && ...
        all(strcmp(s.enable.floquetIndex, 'on')) && strcmp(s.enable.play{2}, 'on') && AllAt(s, n) && ...
        spectrumError < 1e-8 && numel(plus) >= 1;
    rows(end+1,:) = {'V5.5a', 'not analysed: message, controls greyed, not coupled; Analyze, Stop (partial), Resume (complete, joins the player)', ...
        noneOk && playOk && partialOk && completeOk, sprintf(['none %d, played to %d; stopped after ' ...
        '%.0f s: "%s"; resumed %.0f s; |lambda - stored| %.1e; +1 rows %s'], noneOk, s.playerIndex, ...
        stopSeconds, partialText, resumeSeconds, spectrumError, mat2str(plus(:).'))};
    Snapshot(fig, options.SnapshotFolder, 'v55_analysed');

    %% Refine the BE->FE crossing
    row = plus(1);
    api.RefineRows(row);
    s = api.GetState();
    dx = NaN;
    if ~isempty(s.critical), dx = s.critical(1).info.dx; end
    refineOk = numel(s.critical) == 1 && strcmp(s.critical(1).info.status, 'refined') && ...
        abs(dx - 4.83363800) < 2e-6 && s.markerCount == 1 && ~isempty(s.crossings{row, 5}) && ...
        s.selectedCritical == 1;
    rows(end+1,:) = {'V5.5b', 'Refine: critical orbit of the BE->FE crossing, marked in the State Plot', ...
        refineOk, sprintf('dx %.8f (BD1 verification 4.83363800), %s, %d marker(s)', dx, ...
        StatusOf(s), s.markerCount)};

    %% Find rays, continue one
    api.FindRays(0.01);
    s = api.GetState();
    nRays = size(s.rays, 1);
    raysOk = numel(s.switching) == 1 && nRays >= 1;
    rayText = '';
    if nRays > 0
        rayText = strjoin(cellfun(@(a, b) [a '/' b], s.rays(:, 2), s.rays(:, 3), 'UniformOutput', false), ', ');
    end
    api.ContinueRays(1, 5, 0.05, 'BE_slice_ray');
    s = api.GetState();
    rayFile = fullfile(dataFolder, 'BE_slice_ray1.mat');
    continued = [];
    if isfile(rayFile)
        R = load(rayFile, 'results', 'seed_information');
        continued = R;
    end
    continueOk = ~isempty(continued) && size(continued.results, 2) >= 5 && ...
        strcmp(continued.seed_information.parent, 'BE_slice.mat') && ...
        any(strcmp(s.plotted, 'BE_slice_ray1.mat')) && strcmp(s.selectedDataset, 'BE_slice.mat') && ...
        size(s.rays, 1) == nRays;
    pointsText = 'none';
    if ~isempty(continued)
        pointsText = sprintf('%d points, dx %.4f..%.4f', size(continued.results, 2), ...
            min(continued.results(1, :)), max(continued.results(1, :)));
    end
    rows(end+1,:) = {'V5.5c', 'Find Rays, Continue a ray: saved, plotted, parent stays selected', ...
        raysOk && continueOk, sprintf('%d ray(s) [%s]; ray 1: %s', nRays, rayText, pointsText)};
    Snapshot(fig, options.SnapshotFolder, 'v55_rays');

    %% V5.6 storage, reload, stale
    files = BranchFloquetFiles(dataFolder, 'BE_slice.mat');
    floquetFolder = [dataFolder '_Floquet'];
    inFloquet = dir(fullfile(floquetFolder, '*'));
    inFloquet = sort({inFloquet(~[inFloquet.isdir]).name});
    inData = dir(fullfile(dataFolder, '*'));
    inData = sort({inData(~[inData.isdir]).name});
    expectedFloquet = sort({'BE_slice_critical.mat', 'BE_slice_floquet.log', 'BE_slice_floquet.mat', ...
        'BE_slice_partial.mat', 'BE_slice_switching.mat'});
    placeOk = strcmp(files.folder, floquetFolder) && strcmp(s.floquetFiles.analysis, files.analysis) && ...
        isequal(inFloquet, expectedFloquet) && isequal(inData, sort({'BE_slice.mat', 'BE_slice_ray1.mat'}));
    api.SelectDataset('BE_slice.mat');
    api.DeleteSelectedDataset();
    api.LoadDataset(dataFolder, 'BE_slice.mat');
    s = api.GetState();
    reloadOk = strcmp(s.floquetStatus, 'complete') && numel(s.critical) == 1 && numel(s.switching) == 1 && ...
        size(s.rays, 1) == nRays && s.markerCount == 1;
    api.DeleteSelectedDataset();
    results(13, 2) = results(13, 2) + 1e-9;               % the branch changes
    save(fullfile(dataFolder, 'BE_slice.mat'), 'results');
    api.LoadDataset(dataFolder, 'BE_slice.mat');
    s = api.GetState();
    staleOk = strcmp(s.floquetStatus, 'stale') && strcmp(s.enable.analyzeText, 'Analyze') && ...
        strcmp(s.enable.play{2}, 'off') && all(strcmp(s.enable.floquetIndex, 'off')) && ...
        contains(s.view.Message, 'another version') && isempty(s.critical) && s.markerCount == 0;
    rows(end+1,:) = {'V5.6', 'stored next to the data folder (<folder>_Floquet); reload restores; changed branch is stale', ...
        placeOk && reloadOk && staleOk, sprintf('Floquet folder: %s; data folder: %s; reload %d; stale %d', ...
        strjoin(inFloquet, ' '), strjoin(inData, ' '), reloadOk, staleOk)};
end

%% Helpers
function ok = Synced(api, index)
    s = api.GetState();
    ok = AllAt(s, index) && isequal(s.cursorIndex, index);
end

function ok = AllAt(s, index)
    ok = s.playerIndex == index && s.oscillatorSlider == index && s.oscillatorInput == index && ...
        s.floquetSlider == index && s.floquetInput == index && s.view.Index == index && ...
        all(s.view.CursorX == index);
end

function text = IndexText(s)
    text = sprintf('player %d, oscillator %g/%g, floquet %g/%g, view %d', s.playerIndex, ...
        s.oscillatorSlider, s.oscillatorInput, s.floquetSlider, s.floquetInput, s.view.Index);
end

function text = StatusOf(s)
    text = '';
    if ~isempty(s.critical), text = char(string(s.critical(1).info.status)); end
end

function Drive(control, value)
    control.Value = value;
    control.ValueChangedFcn(control, []);
end

function Push(button)
    button.ButtonPushedFcn(button, []);
end

function WaitFor(condition, timeout)
    t0 = tic;
    while ~condition() && toc(t0) < timeout
        pause(0.1);
    end
end

function SelectFloquetTab(fig)
    tab = findobj(fig, 'Type', 'uitab', 'Title', 'Floquet');
    if ~isempty(tab)
        tab(1).Parent.SelectedTab = tab(1);
    end
end

function Snapshot(fig, folder, name)
    if isempty(folder), return; end
    try
        if ~isfolder(folder), mkdir(folder); end
        drawnow;
        exportapp(fig, fullfile(folder, [name '.png']));
    catch ME
        fprintf('snapshot %s: %s\n', name, ME.message);
    end
end

function CloseGUI(fig)
    if isgraphics(fig)
        close(fig);
    end
end
