function report = BuildDaughterBranch(setName, groupIds, mode)
%BUILDDAUGHTERBRANCH Continue Phase 5b.1 seeds and save their hind images.
%   REPORT = BuildDaughterBranch(SETNAME, GROUPIDS) takes group ids or "all".
%   Add 'FromRaw' with one id to rebuild a group from its checkpoint.
%   Stored paths are relative to P2. Run with Sym_Build and the four shared
%   tool folders (including subfolders) on the MATLAB path.

    fromRaw = nargin == 3;
    if fromRaw
        assert(isscalar(string(mode)) && strcmp(mode, 'FromRaw'), ...
            'BuildDaughterBranch:UnknownMode', 'The optional mode is FromRaw.');
    end
    sets = SymSets();
    setName = string(setName);
    assert(isscalar(setName) && any(strcmp(setName, {sets.name})), ...
        'BuildDaughterBranch:UnknownSet', 'Expected one set name from SymSets.');
    set = sets(strcmp(setName, {sets.name}));
    root = fileparts(fileparts(set.folder));
    relSet = RelativePath(set.folder, root);
    logFolder = relSet + "/_logs";
    cacheFolder = logFolder + "/signatures";
    rawFolder = logFolder + "/daughters_5b";
    csvFile = relSet + "/symmetrical_daughter_branches.csv";
    matFile = logFolder + "/daughter_branches_" + setName + ".mat";

    source = load(fullfile(root, logFolder + "/ray_groups_" + setName + ".mat"), 'rays', 'groups');
    selected = SelectGroups(source.groups, source.rays, groupIds, fromRaw);
    setLock = LockSet(set.folder); %#ok<NASGU>
    options = BuildOptions();
    orderText = "(none)";
    if ~isempty(selected)
        orderText = strjoin(string([source.groups(selected).id]), " ");
    end
    fprintf('%s | group order %s\n', setName, orderText);
    T = RowTable(repmat(EmptyRow(), 0, 1));
    processing_order = zeros(1, 0);
    if isfile(fullfile(root, matFile))
        saved = load(fullfile(root, matFile), 'T', 'processing_order');
        T = UpgradeTable(saved.T);
        processing_order = saved.processing_order;
        currentGroups = T.group(T.build_version == options.build_version);
        processing_order = processing_order(ismember(processing_order, currentGroups));
    end
    MakeFolder(root, rawFolder);
    if ~isempty(selected)
        MakeFolder(root, cacheFolder);
    end
    if ~fromRaw && ~isempty(selected)
        [known, curves] = LoadKnown(root, relSet, cacheFolder, set, options);
    else
        known = struct([]);
        curves = cell(0, 1);
    end

    rows = repmat(EmptyRow(), numel(selected), 1);
    for k = 1:numel(selected)
        started = tic;
        group = source.groups(selected(k));
        row = EmptyRow();
        row.set = setName;
        row.group = group.id;
        row.build_version = options.build_version;
        rawFile = "";
        published = false;
        try
            assert(isscalar(group.seed) && group.seed >= 1 && group.seed <= numel(source.rays), ...
                'BuildDaughterBranch:MissingSeed', 'Group %d has no seed ray.', group.id);
            seed = source.rays(group.seed);
            row.seed_ray = PortablePath(seed.ray);
            row.seed_label = string(seed.label_end);
            row.seed_class = string(seed.class);
            row.in_place = seed.in_place;
            [~, seedStem] = fileparts(row.seed_ray);
            rawFile = rawFolder + "/g" + group.id + "_" + seedStem + "_raw.mat";
            data = load(fullfile(root, row.seed_ray), 'results', 'continuationInfo');
            assert(isfield(data, 'results') && ValidBranch(data.results, set.P) && ...
                size(data.results, 2) >= 2, 'BuildDaughterBranch:InvalidRay', ...
                'Expected at least two finite 29-row orbits at the set parameters in %s.', row.seed_ray);

            prior = find(T.group == row.group & T.status == "built", 1);
            if ~fromRaw && ~isempty(prior) && SameBuild(T(prior, :), row, root)
                % The pilot can be included in a later "all" without containing itself.
                row = table2struct(T(prior, :));
            else
                if fromRaw
                    raw = ReadRaw(root, rawFile, row, data.results, set.P, true);
                    results = raw.results;
                    flags = raw.flags;
                    seedInfo = raw.seed_info;
                    % Republishing an old checkpoint does not run the new stop tests.
                    if ~isfield(seedInfo, 'build_version'), seedInfo.build_version = ""; end
                    row.build_version = string(seedInfo.build_version);
                    seedInfo.continuation_seconds = 0; % Explicit FromRaw does not call FollowDaughter.
                else
                    owners = [known.group];
                    earlier = processing_order;
                    position = find(earlier == row.group, 1);
                    if ~isempty(position), earlier = earlier(1:position-1); end
                    daughters = string({known.build}) == "BuildDaughterBranch";
                    references = ~daughters | ismember(owners, earlier);
                    [row.contained_in, row.contained_distance] = ...
                        FindContaining(seed, known(references), curves(references), row.group);
                    if row.contained_distance <= options.match_tolerance
                        row.status = "contained";
                    else
                        row.contained_in = "";
                        row.contained_distance = NaN;
                        seedInfo = struct('group', row.group, 'seed_ray', row.seed_ray, ...
                            'parent', PortablePath(seed.parent), 'crossings', string(seed.crossings), ...
                            'seed_class', row.seed_class, 'seed_label', row.seed_label, ...
                            'in_place', row.in_place, 'radius', options.moving_radius, ...
                            'build_version', options.build_version, ...
                            'ray_flag', reshape(string(data.continuationInfo.flags), 1, []));
                        seedInfo.reference_files = string({known(references & daughters).file});
                        if row.in_place, seedInfo.radius = options.in_place_radius; end
                        raw = ResumeCheckpoint(root, rawFile, row, data.results, set.P, seedInfo.radius);
                        [results, flags, seedInfo] = FollowDaughter(data.results, set.P(:), seed, ...
                            curves(references), known(references), options, seedInfo, started, root, rawFile, raw);
                        SaveRawContinuation(fullfile(root, rawFile), results, flags, seedInfo);
                    end
                end
                if row.status ~= "contained"
                    row = RecordDiagnostics(row, seedInfo);
                    if strcmp(seedInfo.end_type, 'follows known branch')
                        row = RecordFollows(row, seedInfo, rawFile, size(results, 2));
                    else
                        [row, signatures] = FinishBuild( ...
                            results, flags, seedInfo, row, set, root, relSet, rawFile, fromRaw, ...
                            started, options.self_image_tolerance);
                        published = true;
                    end
                end
            end
            if published
                files = [row.file, row.image_file];
                for j = find(files ~= "")
                    [entry, curve] = ReadKnown(root, files(j), cacheFolder, set, options, signatures{j});
                    if ~fromRaw
                        known(end+1, 1) = entry; %#ok<AGROW>
                        curves{end+1, 1} = curve; %#ok<AGROW>
                    end
                end
            end
        catch ME
            row.status = "failed";
            row.message = replace(string(ME.message), string(root) + filesep, "");
            if rawFile ~= "" && isfile(fullfile(root, rawFile))
                row.message = row.message + " | raw " + rawFile;
            end
        end
        if isnan(row.seconds), row.seconds = toc(started); end
        if row.status ~= "failed" && row.build_version == options.build_version && ...
                ~ismember(row.group, processing_order)
            processing_order(end+1) = row.group; %#ok<AGROW>
        end
        T(T.group == row.group, :) = [];
        T = [T; RowTable(row)]; %#ok<AGROW>
        rows(k) = row;
        SaveMat(root, matFile, struct('T', T, 'options', options, 'processing_order', processing_order));
        WriteCsv(root, csvFile, T);
        PrintSummary(row, rawFile, published);
    end
    if isempty(selected)
        SaveMat(root, matFile, struct('T', T, 'options', options, 'processing_order', processing_order));
        WriteCsv(root, csvFile, T);
    end
    fprintf('Table %s | log %s\n', csvFile, matFile);
    report = struct('set', setName, 'groups', RowTable(rows), 'table', T, ...
        'options', options, 'csv', csvFile, 'log', matFile);
    clear setLock
end

function cleanup = LockSet(folder)
    % Name reservation and the table upsert must see one writer per set.
    directory = java.io.File(folder);
    key = java.lang.String(char(directory.getCanonicalPath()));
    [~, name] = fileparts(folder);
    file = fullfile(tempdir, sprintf('slip_daughter_5b_%s_%d.lock', name, key.hashCode()));
    handle = java.io.RandomAccessFile(file, 'rw');
    cleanup = onCleanup(@() handle.close());
    channel = handle.getChannel();
    lock = channel.tryLock();
    assert(~isempty(lock), 'BuildDaughterBranch:SetBusy', ...
        'A daughter build is already writing set %s.', name);
end

function options = BuildOptions()
    options = struct('build_version', "5b2-r3", 'parameter_tolerance', 1e-12, 'match_tolerance', 1e-3, ...
        'landing_travel', 0.01, 'follow_travel', 0.05, 'departure_ratio', 0.1, ...
        'self_image_tolerance', 1e-6, 'moving_radius', 0.05, 'in_place_radius', 0.01, ...
        'column_limit', 2500, 'time_limit', 3*60*60);
    options.solver = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    options.run_options = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'MaxIterationsPerDirection', 150, 'CoupletChangeGraceSteps', 1e9, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, ...
        'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, 'AllowNegativeSpeed', false);
end

function selected = SelectGroups(groups, rays, groupIds, fromRaw)
    actions = string({groups.action});
    eligible = ismember(actions, ["continue", "extend"]);
    if (ischar(groupIds) || isstring(groupIds)) && isscalar(string(groupIds)) && strcmp(groupIds, 'all')
        assert(~fromRaw, 'BuildDaughterBranch:RawGroup', 'FromRaw requires one group id.');
        selected = find(eligible);
        inPlace = false(numel(selected), 1);
        rank = zeros(numel(selected), 1);
        for k = 1:numel(selected)
            seed = groups(selected(k)).seed;
            if isscalar(seed) && seed >= 1 && seed <= numel(rays)
                inPlace(k) = rays(seed).in_place;
                rank(k) = SymmetryRank(rays(seed).class);
            end
        end
        ids = reshape([groups(selected).id], [], 1);
        [~, order] = sortrows([rank, inPlace, ids], [-1 -2 3]);
        selected = selected(order);
    else
        validateattributes(groupIds, {'numeric'}, {'vector', 'integer', 'positive', 'nonempty'}, ...
            mfilename, 'groupIds');
        assert(~fromRaw || isscalar(groupIds), ...
            'BuildDaughterBranch:RawGroup', 'FromRaw requires one group id.');
        groupIds = unique(reshape(groupIds, 1, []), 'stable');
        [found, selected] = ismember(groupIds, [groups.id]);
        assert(all(found) && all(eligible(selected)), ...
            'BuildDaughterBranch:UnknownGroup', 'Each group id must have action continue or extend.');
    end
end

function row = EmptyRow()
    row = struct('set', "", 'group', NaN, 'seed_ray', "", 'seed_label', "", ...
        'seed_class', "", 'in_place', false, 'status', "", 'file', "", 'image_file', "", ...
        'columns', NaN, 'ray_columns', NaN, 'end_type', "", 'landing_file', "", ...
        'landing_image', "", 'landing_column', NaN, 'landing_distance', NaN, ...
        'contained_in', "", 'contained_distance', NaN, 'label_start', "", 'label_end', "", ...
        'label_runs', "", 'speed_min', NaN, 'speed_max', NaN, 'energy_min', NaN, ...
        'energy_max', NaN, 'polish_rejected', "", 'chart_switches', "", 'seconds', NaN, 'message', "", ...
        'crossings_found', "", 'class_exits', "", 'build_version', "", ...
        'unconfirmed_closures', "", 'junction', "", 'continuation_seconds', NaN);
end

function T = UpgradeTable(T)
    % Older rows remain visible so that the checker can report them as stale.
    for name = ["crossings_found", "class_exits", "build_version", "unconfirmed_closures", "junction"]
        if ~ismember(name, string(T.Properties.VariableNames))
            T.(name) = strings(height(T), 1);
        end
        values = string(T.(name));
        values(ismissing(values)) = "";
        T.(name) = values;
    end
    if ~ismember('continuation_seconds', T.Properties.VariableNames)
        T.continuation_seconds = NaN(height(T), 1);
    end
    T = T(:, fieldnames(EmptyRow()));
end

function T = RowTable(rows)
    if isempty(rows)
        T = struct2table(EmptyRow(), 'AsArray', true);
        T(1, :) = [];
    else
        T = struct2table(rows, 'AsArray', true);
    end
end

function same = SameBuild(prior, row, root)
    same = prior.seed_ray == row.seed_ray && prior.seed_label == row.seed_label && ...
        prior.seed_class == row.seed_class && prior.in_place == row.in_place && ...
        prior.build_version == row.build_version && ...
        prior.end_type ~= "follows known branch" && ...
        prior.file ~= "" && isfile(fullfile(root, prior.file)) && ...
        (prior.image_file == "" || isfile(fullfile(root, prior.image_file)));
    if same
        file = fullfile(root, prior.file);
        fields = whos('-file', file);
        requested = {'state_jump', 'build_version'};
        % Legacy FromRaw publications have never replayed the landing tests.
        same = all(ismember([requested, {'reference_files'}], {fields.name}));
        if ~same, return; end
        data = load(file, requested{:});
        same = strcmp(data.build_version, row.build_version) && ...
            (isempty(data.state_jump) || ConfirmedStateJump(data.state_jump));
    end
end

function [file, best] = FindContaining(seed, known, curves, group)
    file = "";
    best = Inf;
    for k = 1:numel(known)
        if known(k).build ~= "BuildDaughterBranch" || ~isfinite(known(k).group) || ...
                known(k).group == group || known(k).skipped
            continue;
        end
        distance = BestImage(seed.signatures, curves{k});
        if distance < best
            best = distance;
            file = known(k).file;
        end
    end
end

function raw = ResumeCheckpoint(root, file, row, seed, P, radius)
    raw = [];
    if ~isfile(fullfile(root, file)), return; end
    try
        saved = ReadRaw(root, file, row, seed, P, false);
        assert(isequal(saved.seed_info.radius, radius), 'BuildDaughterBranch:RawRadius', ...
            'The saved continuation radius differs from the current radius.');
        raw = saved;
    catch ME
        fprintf('%s | checkpoint skipped | %s\n', file, ...
            replace(string(ME.message), string(root) + filesep, ""));
    end
end

function raw = ReadRaw(root, file, row, seed, P, fromRaw)
    assert(isfile(fullfile(root, file)), 'BuildDaughterBranch:MissingRaw', ...
        'Missing raw continuation %s.', file);
    raw = load(fullfile(root, file), 'results', 'flags', 'seed_info');
    required = {'group', 'seed_ray', 'seed_label', 'seed_class', 'in_place', ...
        'ray_columns', 'start_distance', 'end_type', 'stop_flag', 'state_jump', 'hit_column_limit', 'landing'};
    assert(all(isfield(raw, {'results','flags','seed_info'})) && ValidBranch(raw.results, P) && ...
        isscalar(raw.seed_info) && all(isfield(raw.seed_info, required)) && ...
        raw.seed_info.group == row.group && strcmp(raw.seed_info.seed_ray, row.seed_ray) && ...
        strcmp(raw.seed_info.seed_label, row.seed_label) && strcmp(raw.seed_info.seed_class, row.seed_class) && ...
        raw.seed_info.in_place == row.in_place, 'BuildDaughterBranch:InvalidRaw', ...
        'Invalid raw continuation for group %d in %s.', row.group, file);
    rayCount = raw.seed_info.ray_columns;
    assert(isscalar(rayCount) && rayCount == fix(rayCount) && ...
        rayCount >= 1 && rayCount <= min(size(seed, 2), size(raw.results, 2)) && ...
        isequal(raw.results(:, 1:rayCount), seed(:, 1:rayCount)) && ...
        numel(raw.seed_info.start_distance) == size(raw.results, 2), ...
        'BuildDaughterBranch:InvalidRaw', 'Raw continuation does not match the seed in %s.', file);
    if ~fromRaw, return; end
    % A follows checkpoint is reported as-is and has no branch to replay.
    if strcmp(raw.seed_info.end_type, 'follows known branch'), return; end

    cut = StateJump(raw.results);
    if ~isempty(cut)
        raw.results = raw.results(:, 1:cut.column);
        raw.seed_info.state_jump = cut;
        raw.seed_info.ray_columns = min(rayCount, cut.column);
        raw.seed_info.start_distance = raw.seed_info.start_distance(1:cut.column);
        raw.seed_info.hit_column_limit = false;
        raw.seed_info.end_type = '';
        raw.seed_info.landing = [];
        raw.seed_info.junction = [];
        if isfield(raw.seed_info, 'crossings_found') && ~isempty(raw.seed_info.crossings_found)
            crossings = raw.seed_info.crossings_found;
            raw.seed_info.crossings_found = crossings([crossings.column] <= cut.column);
        end
        if isfield(raw.seed_info, 'class_exits')
            exits = UpgradeExitRecords(raw.seed_info.class_exits);
            raw.seed_info.class_exits = exits([exits.column] <= cut.column + 1);
        end
        if isfield(raw.seed_info, 'unconfirmed_closures') && ~isempty(raw.seed_info.unconfirmed_closures)
            closures = raw.seed_info.unconfirmed_closures;
            raw.seed_info.unconfirmed_closures = closures([closures.column] <= cut.column);
        end
    elseif ~isempty(raw.seed_info.state_jump)
        % A truncated checkpoint lacks the column on the right of its cut.
        assert(ConfirmedStateJump(raw.seed_info.state_jump), ...
            'BuildDaughterBranch:UnconfirmedRawJump', ...
            'Raw checkpoint %s ends at an unconfirmed state jump. Rebuild the group from its seed.', file);
    end
end

function confirmed = ConfirmedStateJump(cut)
    confirmed = isfield(cut, 'signature_ratio') && cut.signature_ratio > 10;
end

function [results, flags, seedInfo] = FollowDaughter( ...
        results, P, seed, curves, known, options, seedInfo, started, root, rawFile, raw)
    followStarted = tic;
    iterationLimit = "Maximum iteration count reached.";
    closedFlag = "Algorithm stopped: closed solution component detected.";
    userStop = "Algorithm stopped by user.";
    stopFlag = "No archived continuation flag.";
    if ~isempty(seedInfo.ray_flag), stopFlag = seedInfo.ray_flag(end); end
    flags = strings(1, 0);
    rayCount = size(results, 2);
    gaitClass = PolishClass(seedInfo.seed_label, seedInfo.seed_class);
    classExits = UpgradeExitRecords([]);
    unconfirmedClosures = struct('column', {}, 'distance', {}, 'nearest_column', {}, 'image', {});
    columnLimit = options.column_limit;
    replaying = ~isempty(raw);
    if replaying
        results = raw.results;
        flags = raw.flags;
        stopFlag = raw.seed_info.stop_flag;
        rayCount = raw.seed_info.ray_columns;
        if isfield(raw.seed_info, 'class_exits')
            classExits = UpgradeExitRecords(raw.seed_info.class_exits);
        end
        if isfield(raw.seed_info, 'unconfirmed_closures') && ~isempty(raw.seed_info.unconfirmed_closures)
            unconfirmedClosures = orderfields(raw.seed_info.unconfirmed_closures, fieldnames(unconfirmedClosures));
        end
        if size(results, 2) < columnLimit && ~isempty(raw.seed_info.landing) && ...
                isfield(raw.seed_info.landing, 'right') && ...
                size(raw.seed_info.landing.right, 2) == 1 && ValidBranch(raw.seed_info.landing.right, P)
            % A left-endpoint landing retained the other endpoint as evidence.
            results = [results, raw.seed_info.landing.right];
        end
    end
    limited = min(columnLimit, size(results, 2));
    outsideLimit = results(:, limited+1:end);
    results = results(:, 1:limited);
    rayCount = min(rayCount, size(results, 2));
    queries = cellfun(@(S) S(:, 1:rayCount), seed.signatures, 'UniformOutput', false);
    identityHistory = queries{1};
    startDistance = StartDistance(queries, seed.critical_signature);
    landingState = LandingState(queries, curves);
    loadTarget = @(file) ReadResults(fullfile(root, file), P, options.parameter_tolerance);
    previousCount = rayCount;
    energy = zeros(1, 0);
    stateJump = [];
    endType = '';
    landing = [];
    junction = [];
    closure = [];
    savedColumnLimit = false;
    pieceScale = 1;
    firstPass = true;
    runOptions = options.run_options;
    runOptions.Callbacks.onControl = @() struct( ...
        'stopRequested', toc(started) >= options.time_limit, 'pauseRequested', false);
    % The shared solver always emits a debug log, even with SaveTempSol off.
    runOptions.LogFolder = tempname;
    [ok, message] = mkdir(runOptions.LogFolder);
    assert(ok, 'BuildDaughterBranch:CreateFolder', 'Could not create the temporary log folder. %s', message);
    logCleanup = onCleanup(@() rmdir(runOptions.LogFolder, 's'));

    while true
        count = size(results, 2);
        [cut, energy] = StateJump(results, energy);
        [last, stop, exitEvent, junctionEvent, identity, signatureFirst] = ...
            PieceStops(results, previousCount, gaitClass, cut, seedInfo);
        if last > previousCount
            % Include the preceding accepted column for the first segment.
            piece = results(:, previousCount:last);
            queries = ImageSignatures(piece, ...
                identity(:, previousCount-signatureFirst+1:last-signatureFirst+1));
            identityHistory = [identityHistory, queries{1}(:, 2:end)]; %#ok<AGROW>
            start = StartDistance(queries, seed.critical_signature);
            [endType, landing, landingState] = TestLanding( ...
                piece, queries, start, previousCount, known, curves, landingState, options, loadTarget);
            startDistance = [startDistance, start(2:end)]; %#ok<AGROW>
        end
        if ~isempty(landing)
            results = results(:, 1:landing.column);
            break;
        end

        nextScale = 1;
        if stop == "junction"
            junction = SaveJunction(root, rawFile, [results, outsideLimit], junctionEvent, seedInfo);
            results = results(:, 1:last);
            endType = 'junction';
            break;
        elseif stop == "exit"
            % An earlier cut discards the old suffix and its stop evidence.
            classExits = classExits([classExits.column] <= exitEvent.column);
            unconfirmedClosures = unconfirmedClosures([unconfirmedClosures.column] <= last);
            restart = nnz([classExits.restarted]) < 3 && ...
                exitEvent.column >= 3 && toc(started) < options.time_limit;
            if exitEvent.column == previousCount + 1 && pieceScale < 1
                nextScale = pieceScale / 4;
                restart = restart && nextScale >= 1/16;
            else
                nextScale = 1/4;
            end
            exit = SaveClassExit(root, rawFile, [results, outsideLimit], exitEvent, gaitClass, restart);
            classExits(end+1) = exit; %#ok<AGROW>
            results = results(:, 1:last);
            energy = energy(1:min(numel(energy), last));
            if ~exit.restarted
                endType = ExitEndType(exit.kind);
                break;
            end
        elseif stop == "jump"
            stateJump = cut;
            results = results(:, 1:last);
            break;
        else
            if replaying
                saved = raw.seed_info;
                savedType = string(saved.end_type);
                if ~isempty(saved.state_jump) && ConfirmedStateJump(saved.state_jump)
                    stateJump = saved.state_jump;
                    break;
                end
                if ismember(savedType, ["class exit", "branch switch", "junction", "time limit"])
                    endType = char(savedType);
                    if savedType == "junction", junction = saved.junction; end
                    break;
                end
                if ~isempty(saved.state_jump) || ...
                        ismember(savedType, ["landing", "follows known branch"])
                    % A terminal solver flag can belong to the discarded suffix.
                    stopFlag = iterationLimit;
                end
            end

            if firstPass && ~replaying
                if stopFlag ~= iterationLimit
                    column = results(:, end);
                    adm = ContactAdmissibility(column);
                    [~, ~, ~, ~, gait] = Gait_Identification(column);
                    if IsRest(adm.energy - P(4), max(gait.duty)) || min(gait.duty) <= 1e-3
                        break;
                    end
                end
            elseif stopFlag == closedFlag
                candidate = ClosureDistance(ClosureQueries(results, identityHistory));
                if candidate.distance <= options.match_tolerance
                    closure = candidate;
                    endType = 'closed';
                    break;
                end
                if ~replaying || isempty(unconfirmedClosures) || ...
                        unconfirmedClosures(end).column ~= candidate.column
                    unconfirmedClosures(end+1) = orderfields(candidate, fieldnames(unconfirmedClosures)); %#ok<AGROW>
                end
                if numel(unconfirmedClosures) >= 6
                    endType = 'unconfirmed closure';
                    break;
                end
                stopFlag = iterationLimit;
            elseif stopFlag == userStop
                endType = 'time limit';
                if pieceScale < 1
                    classExits(end).restarted = false;
                    endType = ExitEndType(classExits(end).kind);
                end
                break;
            elseif stopFlag ~= iterationLimit || (~replaying && (count == previousCount || ...
                    (pieceScale == 1 && count - previousCount < 2)))
                if pieceScale < 1 && count == previousCount
                    classExits(end).restarted = false;
                    endType = ExitEndType(classExits(end).kind);
                end
                break;
            end
            if replaying && saved.hit_column_limit
                savedColumnLimit = true;
                break;
            end
        end

        previousCount = size(results, 2);
        if previousCount < 2 || previousCount >= columnLimit, break; end
        if toc(started) >= options.time_limit
            endType = 'time limit';
            if nextScale < 1
                endType = ExitEndType(classExits(end).kind);
                classExits(end).restarted = false;
            end
            break;
        end

        try
            [piece, pieceFlag] = NumericalContinuation1D_Quadruped_v2( ...
                results(1:22, end-1), results(1:22, end), P, ...
                seedInfo.radius * nextScale, options.solver, runOptions);
        catch ME
            if ~ismember(string(ME.identifier), ["NumericalContinuation1D:NoRegularSeedSection", ...
                    "NumericalContinuation1D:SeedSectionMismatch"])
                rethrow(ME);
            end
            stopFlag = string(sprintf('%s: %s', ME.identifier, ME.message));
            if nextScale < 1
                endType = ExitEndType(classExits(end).kind);
                classExits(end).restarted = false;
            end
            break;
        end
        stopFlag = pieceFlag;
        flags(end+1) = pieceFlag; %#ok<AGROW>
        added = min(size(piece, 2) - 2, columnLimit - previousCount);
        results = [results, piece(:, 3:2+added)]; %#ok<AGROW>
        outsideLimit = piece(:, 3+added:end);
        firstPass = false;
        replaying = false;
        pieceScale = nextScale;
    end

    finalCount = size(results, 2);
    seedInfo.stop_flag = stopFlag;
    seedInfo.state_jump = stateJump;
    seedInfo.ray_columns = min(rayCount, finalCount);
    seedInfo.hit_column_limit = finalCount == columnLimit || savedColumnLimit;
    seedInfo.end_type = endType;
    seedInfo.landing = landing;
    seedInfo.start_distance = startDistance(1:finalCount);
    seedInfo.crossings_found = landingState.crossings([landingState.crossings.column] <= finalCount);
    seedInfo.class_exits = classExits([classExits.column] <= finalCount + 1);
    seedInfo.junction = junction;
    seedInfo.closure = closure;
    seedInfo.unconfirmed_closures = unconfirmedClosures([unconfirmedClosures.column] <= finalCount);
    seedInfo.continuation_seconds = toc(followStarted);
end

function [last, stop, exit, junction, identity, first] = PieceStops(results, previousCount, gaitClass, cut, seedInfo)
    count = size(results, 2);
    last = count;
    stop = "";
    if ~isempty(cut)
        last = cut.column;
        stop = "jump";
    end
    exit = [];
    junction = [];
    first = max(1, previousCount-1);
    identity = [];
    if last < previousCount || count <= previousCount, return; end

    % One column beyond a proposed cut allows another event to tie its kept end.
    through = min(count, last+1);
    classColumn = FirstClassExit(results, previousCount, through, gaitClass);
    if ~isempty(classColumn)
        exit = struct('column', classColumn, 'kind', 'class', 'cosine', NaN);
    end
    identity = SpeedSignature(results(:, first:through));
    cosines = CornerCosines(identity);
    corner = find(cosines < 0.5, 1);
    if ~isempty(corner)
        column = first + corner;
        if isempty(exit) || column < exit.column
            exit = struct('column', column, 'kind', 'corner', 'cosine', cosines(corner));
        end
    end
    if ~isempty(exit)
        last = exit.column - 1;
        stop = "exit";
    end
    junction = FirstJunction(results, previousCount+1, min(count, last+1), ...
        seedInfo.seed_class, seedInfo.in_place);
    if ~isempty(junction)
        last = junction.column - 1;
        stop = "junction";
    end
end

function column = FirstClassExit(results, previousCount, last, gaitClass)
    column = [];
    if isempty(gaitClass), return; end
    for j = previousCount+1:last
        if ClassDefects(results(:, j), gaitClass) > 1e-6
            column = j;
            return;
        end
    end
end

function defects = ClassDefects(results, gaitClass)
    results = PoincareSectionRegulation(results);
    [~, info] = SymmetricPolish(results, gaitClass, struct('MaxIterations', 0));
    defects = [info.constraintBefore];
end

function exits = UpgradeExitRecords(exits)
    template = struct('column', {}, 'defect', {}, 'label', {}, 'file', {}, ...
        'restarted', {}, 'kind', {}, 'cosine', {});
    if isempty(exits)
        exits = template;
        return;
    end
    if ~isfield(exits, 'kind'), [exits.kind] = deal('class'); end
    if ~isfield(exits, 'cosine'), [exits.cosine] = deal(NaN); end
    exits = orderfields(exits, fieldnames(template));
end

function type = ExitEndType(kind)
    type = 'class exit';
    if strcmp(kind, 'corner'), type = 'branch switch'; end
end

function exit = SaveClassExit(root, rawFile, results, exit, gaitClass, restart)
    column = exit.column;
    first = max(1, column - 2);
    results = results(:, first:end);
    exitIndex = column - first + 1;
    defects = nan(1, size(results, 2));
    if ~isempty(gaitClass), defects = ClassDefects(results, gaitClass); end
    labels = strings(1, size(results, 2));
    for j = 1:numel(labels)
        [~, labels(j)] = Gait_Identification(results(:, j));
    end
    % Restart only from the two preceding columns, in class if applicable.
    restart = restart && exitIndex == 3 && (isempty(gaitClass) || all(defects(1:2) <= 1e-6));
    file = SavePieceArchive(root, rawFile, "exit", ...
        struct('results', results, 'labels', labels, 'defects', defects, ...
        'exit_column', column, 'exit_index', exitIndex, 'gait_class', gaitClass, ...
        'kind', exit.kind, 'cosine', exit.cosine));
    exit = struct('column', column, 'defect', defects(exitIndex), ...
        'label', labels(exitIndex), 'file', file, 'restarted', restart, ...
        'kind', exit.kind, 'cosine', exit.cosine);
end

function junction = SaveJunction(root, rawFile, results, junction, seedInfo)
    first = max(1, junction.column - 2);
    results = results(:, first:end);
    junctionIndex = junction.column - first + 1;
    labels = strings(1, size(results, 2));
    defects = nan(1, size(results, 2));
    for j = 1:numel(labels)
        [~, labels(j), defects(j)] = ...
            JunctionColumn(results(:, j), seedInfo.seed_class, seedInfo.in_place, true);
    end
    junction.file = SavePieceArchive(root, rawFile, "junction", ...
        struct('results', results, 'labels', labels, 'defects', defects, ...
        'junction_column', junction.column, 'junction_index', junctionIndex));
end

function file = SavePieceArchive(root, rawFile, kind, contents)
    [folder, stem] = fileparts(rawFile);
    prefix = folder + "/" + regexprep(stem, '_raw$', '') + "_" + kind;
    k = 1;
    file = prefix + k + ".mat";
    while PathExists(fullfile(root, file))
        k = k + 1;
        file = prefix + k + ".mat";
    end
    SaveMat(root, file, contents, true);
end

function queries = ImageSignatures(results, identity)
    queries = cell(1, 8);
    if nargin < 2, identity = SpeedSignature(results); end
    queries{1} = identity;
    for image = 2:8
        queries{image} = SpeedSignature(results, image);
    end
end

function distances = StartDistance(queries, critical)
    count = size(queries{1}, 2);
    distances = NaN(1, count);
    if any(~isfinite(critical), 'all'), return; end
    distances(:) = Inf;
    for image = 1:numel(queries)
        S = queries{image};
        valid = all(isfinite(S), 1);
        distances(valid) = min(distances(valid), vecnorm(S(:, valid) - critical(:), 2, 1));
    end
    distances(~isfinite(distances)) = NaN;
end

function state = LandingState(seedQueries, curves)
    state.upper = BranchDistances(seedQueries, curves);
    state.exact_max = max(state.upper, [], 2);
    state.vertex_max = state.exact_max;
    state.refined_through = repmat(size(state.upper, 2), numel(curves), 1);
    state.queries = seedQueries;
    state.targets = cell(numel(curves), 1);
    state.crossings = struct('file', {}, 'image', {}, 'distance', {}, 'column', {}, ...
        'target_vertex', {}, 'label', {}, 'target_label', {});
    state.crossing_at = zeros(numel(curves), 1);
    state.crossing_index = zeros(numel(curves), 1);
end

function [distances, images, individual] = BranchDistances(queries, curves)
    count = size(queries{1}, 2);
    distances = inf(numel(curves), count);
    images = zeros(numel(curves), count);
    if nargout > 2, individual = inf(numel(queries), count, numel(curves)); end
    for b = 1:numel(curves)
        curve = curves{b};
        if isempty(curve) || ~any(curve.valid), continue; end
        for image = 1:numel(queries)
            d = PolylineDistances(queries{image}, curve);
            if nargout > 2, individual(image, :, b) = d; end
            better = d < distances(b, :);
            distances(b, better) = d(better);
            images(b, better) = image;
        end
    end
end

function [type, landing, state] = TestLanding( ...
        pieceResults, queries, start, previousCount, known, curves, state, options, loadTarget)
    % Column 1 of each input piece repeats the last retained column.
    type = '';
    landing = [];
    if isempty(known) || size(pieceResults, 2) <= 1, return; end
    tol = options.match_tolerance;
    [distances, images, individual] = BranchDistances(queries, curves);
    [lower, upper] = SegmentBounds(queries, individual);
    state.queries = cellfun(@(old, piece) [old(:, 1:previousCount-1), piece], ...
        state.queries, queries, 'UniformOutput', false);
    state.upper = [state.upper(:, 1:previousCount), upper];
    [~, targetOrder] = sort(string({known.file}));
    imageLabels = ImageLabels();
    labels = strings(1, size(pieceResults, 2));
    for j = 2:size(pieceResults, 2)
        column = previousCount + j - 1;
        pending = cell(numel(known), 1);
        if start(j) >= options.landing_travel
            candidates = targetOrder(lower(targetOrder, j-1) <= tol);
            for b = reshape(candidates, 1, [])
                [distance, image, endpoint, vertex, vertexDistance] = ...
                    SegmentEvidence(queries, j, curves{b}, tol, individual(:, j-1:j, b));
                if distance > tol, continue; end
                previousUpper = max(state.upper(b, 1:column-1));
                if ~isfinite(previousUpper) || previousUpper <= 0 || ...
                        distance > options.departure_ratio * previousUpper
                    continue;
                end
                [previousMax, state] = PreviousMaximum(state, b, column, curves{b});
                if previousMax <= 0 || distance > options.departure_ratio * previousMax
                    continue;
                end
                if strlength(labels(endpoint)) == 0
                    [~, labels(endpoint)] = Gait_Identification(pieceResults(:, endpoint));
                end
                if isempty(state.targets{b})
                    state.targets{b} = loadTarget(known(b).file);
                end
                target = state.targets{b};
                assert(size(target, 2) >= vertex, 'DaughterBranches:TargetVertex', ...
                    'Cannot load target vertex %d in %s.', vertex, known(b).file);
                [~, targetLabel] = Gait_Identification(target(:, vertex));
                endpointColumn = previousCount + endpoint - 1;
                if Dominates(labels(endpoint), queries{1}(24, endpoint), ...
                        targetLabel, curves{b}.signature(24, vertex))
                    pending{b} = struct('file', known(b).file, 'image', imageLabels(image), ...
                        'distance', distance, 'column', endpointColumn, 'target_vertex', vertex, ...
                        'label', labels(endpoint), 'target_label', string(targetLabel));
                elseif isempty(landing) || distance < landing.distance
                    type = 'landing';
                    right = [];
                    if endpoint == j-1, right = pieceResults(:, j); end
                    landing = LandingRecord(known(b).file, imageLabels(image), distance, ...
                        vertex, endpointColumn, start(j), previousMax, vertexDistance, column, right);
                end
            end
        end

        if isempty(landing) && start(j) >= options.follow_travel
            staying = targetOrder(state.vertex_max(targetOrder) <= tol & distances(targetOrder, j) <= tol);
            if ~isempty(staying)
                [distance, best] = min(distances(staying, j));
                b = staying(best);
                image = images(b, j);
                vertices = find(curves{b}.valid);
                [~, near] = min(vecnorm(curves{b}.signature(:, vertices) - queries{image}(:, j)));
                type = 'follows known branch';
                landing = LandingRecord(known(b).file, imageLabels(image), distance, ...
                    vertices(near), column, start(j), state.vertex_max(b), distance, column, []);
            end
        end

        for b = 1:numel(pending)
            item = pending{b};
            if isempty(item) || (~isempty(landing) && item.column > landing.column), continue; end
            if state.crossing_at(b) == column-1 && state.crossing_index(b) ~= 0
                index = state.crossing_index(b);
                if item.distance < state.crossings(index).distance, state.crossings(index) = item; end
            else
                state.crossings(end+1) = item;
                state.crossing_index(b) = numel(state.crossings);
            end
            state.crossing_at(b) = column;
        end
        if ~isempty(landing), return; end
        state.vertex_max = max(state.vertex_max, distances(:, j));
    end
end

function landing = LandingRecord(file, image, distance, vertex, column, start, previousMax, vertexDistance, segment, right)
    landing = struct('file', file, 'image', image, 'distance', distance, 'vertex', vertex, ...
        'column', column, 'start_distance', start, 'previous_max', previousMax, ...
        'vertex_distance', vertexDistance, 'segment', segment, 'right', right);
end

function [lower, upper] = SegmentBounds(queries, individual)
    % Endpoint distances and the 1-Lipschitz distance-to-curve function
    % bound every segment distance. When the predecessor is invalid, the
    % right vertex provides both bounds.
    count = size(individual, 2);
    numTargets = size(individual, 3);
    lower = inf(numTargets, count-1);
    upper = lower;
    for image = 1:numel(queries)
        Q = queries{image};
        valid = all(isfinite(Q), 1);
        pairs = valid(1:end-1) & valid(2:end);
        length = vecnorm(diff(Q, 1, 2));
        vertex = reshape(individual(image, :, :), count, numTargets).';
        right = vertex(:, 2:end);
        lo = right;
        hi = right;
        left = vertex(:, 1:end-1);
        hi(:, pairs) = min(left(:, pairs), right(:, pairs));
        lo(:, pairs) = min(hi(:, pairs), ...
            max(0, (left(:, pairs) + right(:, pairs) - length(pairs))/2));
        lower = min(lower, lo);
        upper = min(upper, hi);
    end
end

function [value, state] = PreviousMaximum(state, b, column, curve)
    % Keep the departure rule exact. Refine only a history segment whose
    % upper bound could raise the maximum when a near landing is tested.
    history = state.refined_through(b)+1:column-1;
    [upper, order] = sort(state.upper(b, history), 'descend');
    value = state.exact_max(b);
    for k = 1:numel(upper)
        if upper(k) <= value, break; end
        value = max(value, SegmentEvidence(state.queries, history(order(k)), curve));
    end
    state.exact_max(b) = value;
    state.refined_through(b) = column-1;
end

function [distance, image, endpoint, vertex, vertexDistance] = SegmentEvidence( ...
        queries, j, curve, tolerance, individual)
    if nargin < 4, tolerance = Inf; end
    distance = Inf;
    image = 0;
    endpoint = j;
    vertex = [];
    vertexDistance = Inf;
    if isempty(curve) || ~any(curve.valid), return; end
    if nargin < 5
        individual = inf(numel(queries), 2);
        for k = 1:numel(queries)
            individual(k, :) = PolylineDistances(queries{k}(:, j-1:j), curve);
        end
    end
    validPair = false(1, numel(queries));
    for k = 1:numel(queries)
        pair = queries{k}(:, j-1:j);
        validPair(k) = all(isfinite(pair), 'all');
        d = individual(k, 2);
        if validPair(k)
            halfLength = norm(pair(:, 2) - pair(:, 1))/2;
            if min(individual(k, :)) > tolerance + halfLength, continue; end
            [d, near] = DistanceToCurveSegment(pair, curve, individual(k, :));
        elseif d < distance && d <= tolerance
            vertices = find(curve.valid);
            [~, index] = min(vecnorm(curve.signature(:, vertices) - pair(:, 2)));
            near = vertices(index);
        else
            continue;
        end
        if d < distance && d <= tolerance
            distance = d;
            image = k;
            vertex = near;
        end
    end
    if image == 0, return; end
    endpoints = min(individual, [], 1);
    if validPair(image) && endpoints(1) < endpoints(2), endpoint = j-1; end
    vertexDistance = endpoints(endpoint-j+2);
end

function [distance, nearest] = DistanceToCurveSegment(pair, curve, endpointDistances)
    % Minimize the squared distance on the parameter box [0,1]^2 for
    % each target segment. The four boundary minima are vertex projections,
    % computed in both directions. A nonparallel interior minimum comes
    % from the orthogonalized normal equations.
    first = pair(:, 1);
    u = pair(:, 2) - first;
    uSquared = sum(u.^2);
    vertices = find(curve.valid);
    offsets = curve.signature(:, vertices) - first;
    fractions = Clamp((u.' * offsets) / max(uSquared, realmin));
    [vertexDistance, near] = min(vecnorm(offsets - u*fractions));
    nearest = vertices(near);
    distance = min([vertexDistance, endpointDistances]);
    if uSquared == 0 || isempty(curve.start), return; end

    v = curve.step;
    w = first - curve.start;
    overlap = (u.' * v) / uSquared;
    normal = v - u*overlap;
    normalSquared = sum(normal.^2, 1);
    nonparallel = normalSquared > 0;
    t = zeros(1, size(v, 2));
    t(nonparallel) = sum(w(:, nonparallel) .* normal(:, nonparallel), 1) ./ normalSquared(nonparallel);
    s = overlap .* t - (u.' * w) / uSquared;
    inside = nonparallel & t >= 0 & t <= 1 & s >= 0 & s <= 1;
    if any(inside)
        interior = w(:, inside) + u*s(inside) - v(:, inside).*t(inside);
        distance = min(distance, min(vecnorm(interior)));
    end
end

function values = Clamp(values)
    values = min(max(values, 0), 1);
end

function dominates = Dominates(label, speed, targetLabel, targetSpeed)
    rank = SymmetryRank(GaitClass(label));
    targetRank = SymmetryRank(GaitClass(targetLabel));
    inPlace = abs(speed) <= 1e-6;
    targetInPlace = abs(targetSpeed) <= 1e-6;
    dominates = DominatesKey(rank, inPlace, targetRank, targetInPlace);
end

function dominates = DominatesKey(rank, inPlace, targetRank, targetInPlace)
    dominates = rank >= targetRank && inPlace >= targetInPlace && ...
        (rank > targetRank || inPlace > targetInPlace);
end

function rank = SymmetryRank(class)
    switch char(class)
        case 'pronking'
            rank = 4;
        case 'symmetrical'
            rank = 3;
        case 'couplet'
            rank = 2;
        otherwise
            rank = 1;
    end
end

function class = GaitClass(label)
    if ~isempty(regexp(char(label), '^(PC|TR|TL)(IP)?(-W|-A)?$', 'once'))
        class = "symmetrical";
    elseif ~isempty(regexp(char(label), '^(APC|ATR)(IP)?[EGN]?\d*$', 'once'))
        class = "couplet";
    elseif startsWith(label, "PK")
        class = "pronking";
    else
        class = "asymmetrical";
    end
end

function row = RecordFollows(row, seedInfo, rawFile, count)
    row.status = "follows";
    row.columns = count;
    row.ray_columns = seedInfo.ray_columns;
    row.end_type = string(seedInfo.end_type);
    row = RecordLanding(row, seedInfo.landing);
    row.message = "Raw checkpoint " + rawFile;
end

function row = RecordLanding(row, landing)
    if isempty(landing), return; end
    row.landing_file = landing.file;
    row.landing_image = landing.image;
    row.landing_column = landing.column;
    row.landing_distance = landing.distance;
end

function row = RecordDiagnostics(row, seedInfo)
    if isfield(seedInfo, 'crossings_found') && ~isempty(seedInfo.crossings_found)
        crossings = arrayfun(@(c) sprintf('%s@%d', c.file, c.column), ...
            seedInfo.crossings_found, 'UniformOutput', false);
        row.crossings_found = string(strjoin(crossings, '; '));
    end
    if isfield(seedInfo, 'class_exits') && ~isempty(seedInfo.class_exits)
        exits = arrayfun(@(e) sprintf('%d:%s:%s', e.column, e.label, e.file), ...
            seedInfo.class_exits, 'UniformOutput', false);
        row.class_exits = string(strjoin(exits, '; '));
    end
    if isfield(seedInfo, 'unconfirmed_closures') && ~isempty(seedInfo.unconfirmed_closures)
        closures = arrayfun(@(c) sprintf('%d:%.9g', c.column, c.distance), ...
            seedInfo.unconfirmed_closures, 'UniformOutput', false);
        row.unconfirmed_closures = string(strjoin(closures, '; '));
    end
    if isfield(seedInfo, 'junction') && ~isempty(seedInfo.junction)
        junction = seedInfo.junction;
        row.junction = string(sprintf('%d:%s:%s', junction.column, junction.label, junction.file));
    end
    if isfield(seedInfo, 'continuation_seconds')
        row.continuation_seconds = seedInfo.continuation_seconds;
    end
end

function [row, signatures] = FinishBuild( ...
        results, flags, seedInfo, row, set, root, relSet, rawFile, fromRaw, started, selfImageTolerance)
    continuum = "S1";
    if seedInfo.in_place, continuum = "S0"; end
    folder = relSet + "/" + continuum;
    MakeFolder(root, folder);
    gaitClass = PolishClass(seedInfo.seed_label, seedInfo.seed_class);
    [name, imageName] = BranchNames(root, folder, seedInfo.seed_label, set.name);
    P = set.P(:);

    [results, section] = PoincareSectionRegulation(results);
    [record, energy, duty] = PrepareRecord(results, section, name, gaitClass, flags, P, []);
    computedSignature = SpeedSignature(record.results);
    record = AddProvenance(record, seedInfo, rawFile, set.name, fromRaw, energy, duty, P, computedSignature);

    [renamed, renameInfo] = RenameLegs(record.results, 'hind');
    CheckResiduals([renameInfo.residualAfter], imageName);
    renameSections = struct('status', {renameInfo.poincareStatus});
    unanchored = find(strcmp({renameInfo.poincareStatus}, 'polish-failed'));
    [image, imageEnergy, imageDuty] = PrepareRecord(renamed, renameSections, imageName, ...
        SwapPrefix(gaitClass), flags, P, unanchored);
    imageSeedInfo = seedInfo;
    imageSeedInfo.end_type = record.end_type;
    signatures = {computedSignature, SpeedSignature(image.results)};
    image = AddProvenance(image, imageSeedInfo, rawFile, set.name, fromRaw, ...
        imageEnergy, imageDuty, P, signatures{2});
    image.derived_from = name;
    image.swap = 'hind';
    image.unanchored_columns = unanchored;
    record.image_skip_reason = "";
    record.image_file = folder + "/" + imageName;
    curve = BranchPolyline(signatures{1});
    if BestImage(signatures(2), curve) <= selfImageTolerance
        record.image_skip_reason = string(sprintf( ...
            'Image skipped: median identity-signature distance <= %.1g.', selfImageTolerance));
        record.image_file = "";
    end
    record.seconds = toc(started);
    image.seconds = record.seconds;

    row.status = "built";
    row.file = folder + "/" + name;
    row.image_file = record.image_file;
    row.columns = size(record.results, 2);
    row.ray_columns = record.ray_columns;
    row.end_type = string(record.end_type);
    row = RecordLanding(row, record.landing);
    row.label_start = record.labels(1);
    row.label_end = record.labels(end);
    row.label_runs = LabelRuns(record.labels);
    row.speed_min = min(record.speeds);
    row.speed_max = max(record.speeds);
    row.energy_min = min(energy);
    row.energy_max = max(energy);
    if ~isempty(record.polish_rejected)
        row.polish_rejected = strjoin(string(record.polish_rejected), " ");
    end
    if ~isempty(record.chart_switches)
        row.chart_switches = strjoin(string(record.chart_switches), " ");
    end
    row.seconds = record.seconds;
    row.message = record.image_skip_reason;
    SaveBranchPair(fullfile(root, folder), name, record, imageName, image);
end

function record = AddProvenance(record, seedInfo, rawFile, setName, fromRaw, energy, duty, P, signature)
    record.set = string(setName);
    record.build_version = seedInfo.build_version;
    record.group = seedInfo.group;
    record.seed_ray = seedInfo.seed_ray;
    record.parent = seedInfo.parent;
    record.crossings = seedInfo.crossings;
    record.crossings_found = [];
    if isfield(seedInfo, 'crossings_found'), record.crossings_found = seedInfo.crossings_found; end
    record.class_exits = UpgradeExitRecords([]);
    if isfield(seedInfo, 'class_exits')
        record.class_exits = UpgradeExitRecords(seedInfo.class_exits);
    end
    record.unconfirmed_closures = struct('column', {}, 'distance', {}, 'nearest_column', {}, 'image', {});
    if isfield(seedInfo, 'unconfirmed_closures')
        record.unconfirmed_closures = seedInfo.unconfirmed_closures;
    end
    record.junction = [];
    if isfield(seedInfo, 'junction'), record.junction = seedInfo.junction; end
    record.continuation_seconds = seedInfo.continuation_seconds;
    if isfield(seedInfo, 'reference_files'), record.reference_files = seedInfo.reference_files; end
    record.seed_class = seedInfo.seed_class;
    record.in_place = seedInfo.in_place;
    record.ray_columns = seedInfo.ray_columns;
    record.radius = seedInfo.radius;
    record.raw_file = rawFile;
    record.ray_flag = seedInfo.ray_flag;
    record.rebuilt_from_raw = fromRaw;
    record.landing = seedInfo.landing;
    record.start_distance = seedInfo.start_distance;
    record.state_jump = seedInfo.state_jump;
    type = seedInfo.end_type;
    closure = [];
    if strcmp(type, 'closed') || (fromRaw && isempty(type) && isempty(seedInfo.state_jump) && ...
            strcmp(seedInfo.stop_flag, 'Algorithm stopped: closed solution component detected.'))
        closure = ClosureDistance(ClosureQueries(record.results, signature));
        if isempty(type)
            assert(closure.distance <= 1e-3, 'BuildDaughterBranch:UnconfirmedRawClosure', ...
                'Raw checkpoint %s has an unconfirmed closure. Use a normal build to resume it.', rawFile);
            type = 'closed';
        end
    end
    [record.end_type, record.end_evidence] = DescribeEnd(type, seedInfo.stop_flag, ...
        energy(end) - P(4), duty, record.speeds(end), seedInfo.hit_column_limit, seedInfo.state_jump, ...
        record.results(22, [1 end]));
    if ~isempty(record.landing)
        L = record.landing;
        record.end_evidence = sprintf('%s | %s | %s | d %.9g | s %.9g | prior max %.9g', ...
            record.end_evidence, L.file, L.image, L.distance, L.start_distance, L.previous_max);
    end
    if strcmp(record.end_type, 'class exit') && ~isempty(record.class_exits)
        exit = record.class_exits(end);
        record.end_evidence = sprintf('%s | class exit at column %d | defect %.9g | label %s', ...
            record.end_evidence, exit.column, exit.defect, exit.label);
    elseif strcmp(record.end_type, 'branch switch') && ~isempty(record.class_exits)
        exit = record.class_exits(end);
        record.end_evidence = sprintf('%s | corner at column %d | cosine %.9g | label %s | %s', ...
            record.end_evidence, exit.column - 1, exit.cosine, exit.label, exit.file);
    elseif strcmp(record.end_type, 'junction') && ~isempty(record.junction)
        junction = record.junction;
        record.end_evidence = sprintf('%s | junction at column %d | label %s | defect %.9g | %s', ...
            record.end_evidence, junction.column, junction.label, junction.defect, junction.file);
    elseif strcmp(record.end_type, 'closed')
        record.end_evidence = sprintf('%s | %s', record.end_evidence, ...
            ClosureEvidence(closure));
    elseif strcmp(record.end_type, 'unconfirmed closure') && ~isempty(record.unconfirmed_closures)
        record.end_evidence = sprintf('%s | unconfirmed %s', record.end_evidence, ...
            ClosureEvidence(record.unconfirmed_closures(end)));
    end
end

function evidence = ClosureEvidence(closure)
    evidence = sprintf('closure at column %d | nearest column %g | image %s | signature distance %.9g', ...
        closure.column, closure.nearest_column, closure.image, closure.distance);
end

function [name, imageName] = BranchNames(root, folder, label, setName)
    imageLabel = SwapPrefix(label);
    hind = ~(startsWith(label, "PC") || startsWith(label, "TR"));
    suffix = "";
    if hind, suffix = "_hind"; end
    tail = "_" + string(setName);
    k = 1;
    while true
        name = label + tail + ".mat";
        imageName = imageLabel + tail + suffix + ".mat";
        if ~PathExists(fullfile(root, folder, name)) && ~PathExists(fullfile(root, folder, imageName))
            break;
        end
        k = k + 1;
        tail = "_" + string(setName) + "_dup" + k;
    end
    branchParts = BranchNameParts(name);
    imageParts = BranchNameParts(imageName);
    assert(branchParts.valid && imageParts.valid, 'BuildDaughterBranch:InvalidName', ...
        'Invalid branch or image name (%s, %s).', name, imageName);
end

function label = SwapPrefix(label)
    if startsWith(label, "APC")
        label = regexprep(label, '^APC', 'ATR');
    elseif startsWith(label, "ATR")
        label = regexprep(label, '^ATR', 'APC');
    elseif startsWith(label, "PC")
        label = regexprep(label, '^PC', 'TR');
    elseif startsWith(label, "TR")
        label = regexprep(label, '^TR', 'PC');
    end
end

function class = PolishClass(label, seedClass)
    if seedClass == "asymmetrical"
        class = '';
        return;
    end
    classes = {'APC', 'ATR', 'PC', 'TR', 'TL'};
    index = find(cellfun(@(prefix) startsWith(label, prefix), classes), 1);
    assert(~isempty(index), 'BuildDaughterBranch:UnknownPolishClass', ...
        'No polish class for seed label %s.', label);
    class = classes{index};
    if strcmp(class, 'TL'), class = 'symmetric'; end
end

function runs = LabelRuns(labels)
    starts = [1, find(labels(2:end) ~= labels(1:end-1)) + 1];
    ends = [starts(2:end) - 1, numel(labels)];
    parts = strings(size(starts));
    for j = 1:numel(starts)
        parts(j) = sprintf('%s x%d', labels(starts(j)), ends(j) - starts(j) + 1);
    end
    runs = strjoin(parts, " > ");
end

function [known, curves] = LoadKnown(root, relSet, cacheFolder, set, options)
    files = strings(0, 1);
    for continuum = ["S0", "S1"]
        files = [files; ListFiles(root, relSet + "/" + continuum, '*.mat')]; %#ok<AGROW>
    end
    for continuum = ["C0", "C1", "C2"]
        folder = "2_Asymmetrical_Gaits/" + set.name + "/" + continuum;
        files = [files; ListFiles(root, folder, '*.mat')]; %#ok<AGROW>
    end
    files = sort(files);
    known = repmat(KnownEntry(), numel(files), 1);
    curves = cell(numel(files), 1);
    for k = 1:numel(files)
        [known(k), curves{k}] = ReadKnown(root, files(k), cacheFolder, set, options);
    end
end

function entry = KnownEntry()
    entry = struct('file', "", 'bytes', NaN, 'datenum', NaN, 'cache', "", ...
        'family', "", 'build', "", 'group', NaN, 'skipped', false, 'reason', "");
end

function [entry, curve] = ReadKnown(root, file, cacheFolder, set, options, signature)
    entry = KnownEntry();
    entry.file = file;
    entry.family = file;
    curve = [];
    fullSource = fullfile(root, file);
    listing = dir(fullSource);
    if isempty(listing)
        entry.skipped = true;
        entry.reason = "Source file is missing.";
        return;
    end
    entry.bytes = listing.bytes;
    entry.datenum = listing.datenum;
    entry.family = BranchFamily(fullSource, file);
    if startsWith(file, "1_Symmetrical_Gaits/")
        try
            variables = whos('-file', fullSource);
            names = {variables.name};
            if ismember('build', names)
                fields = {'build'};
                if ismember('group', names), fields{end+1} = 'group'; end
                data = load(fullSource, fields{:});
                entry.build = string(data.build);
                if isfield(data, 'group') && isnumeric(data.group) && isscalar(data.group)
                    entry.group = data.group;
                end
            end
        catch
            % ReadResults handles unreadable files.
        end
    end
    if entry.build == "BuildDaughterBranch" && ~isfile(fullfile(root, entry.family))
        entry.skipped = true;
        entry.reason = "Derived image is missing its computed branch.";
        return;
    end

    cache = cacheFolder + "/" + replace(file, "/", "__") + ".mat";
    fullCache = fullfile(root, cache);
    if nargin < 6
        signature = ReadCache(fullCache, entry);
    end
    if isempty(signature)
        [results, entry.reason] = ReadResults(fullSource, set.P, options.parameter_tolerance);
        if isempty(results)
            entry.skipped = true;
            return;
        end
        signature = SpeedSignature(results);
    end
    if ~isfile(fullCache)
        created = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
        try
            SaveMat(root, cache, struct('source', entry.file, 'bytes', entry.bytes, ...
                'datenum', entry.datenum, 'signature', signature, 'created', created), true);
        catch ME
            warning('BuildDaughterBranch:CacheWrite', 'Could not cache %s. %s', ...
                file, replace(string(ME.message), string(root) + filesep, ""));
        end
    end
    entry.cache = cache;
    curve = BranchPolyline(signature);
end

function SaveBranchPair(folder, name, record, imageName, image)
    temporary = [tempname(folder) '.tmp'];
    imageTemporary = [tempname(folder) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary, imageTemporary}));
    file = fullfile(folder, name);
    imageFile = fullfile(folder, imageName);
    save(temporary, '-struct', 'record');
    assert(~PathExists(file) && ~PathExists(imageFile), 'BuildDaughterBranch:FileExists', ...
        'A reserved branch name already exists: %s or %s.', name, imageName);
    publishImage = record.image_file ~= "";
    if publishImage
        save(imageTemporary, '-struct', 'image');
        PublishFile(imageTemporary, imageFile, true);
    end
    try
        % Publish the computed file last because it marks a complete pair.
        PublishFile(temporary, file, true);
    catch ME
        if publishImage, delete(imageFile); end
        rethrow(ME);
    end
    clear cleanup
end

function exists = PathExists(path)
    exists = isfile(path) || isfolder(path);
end

function PrintSummary(row, rawFile, published)
    fprintf('%s | g%d | %s | %s | %g columns | %s | %.1f s', ...
        row.set, row.group, row.status, row.seed_label, row.columns, row.end_type, row.seconds);
    if row.file ~= "", fprintf(' | %s', row.file); end
    if row.image_file ~= "", fprintf(' | %s', row.image_file); end
    if published, fprintf(' | raw %s', rawFile); end
    if row.contained_in ~= ""
        fprintf(' | %s (d %.9g)', row.contained_in, row.contained_distance);
    end
    if row.message ~= "", fprintf(' | %s', replace(row.message, newline, " | ")); end
    fprintf('\n');
end


function [cut, energy] = StateJump(R, energy)
    % The prefix energy cache lets continuation reuse earlier measurements.
    if nargin < 2
        energy = zeros(1, 0);
    end
    cut = [];
    count = size(R, 2);
    if count < 3
        return; % No neighbouring step is available for the ratio.
    end
    for j = numel(energy)+1:count
        adm = ContactAdmissibility(R(:, j));
        energy(j) = adm.energy;
    end
    dE = abs(diff(energy));
    dT = abs(diff(R(22, :))) ./ R(22, 1:end-1);
    steps = vecnorm(diff(R(1:13, :), 1, 2), inf, 1);
    for j = find(dE > 1e-2 | dT > 1e-2)
        neighbours = [max(1, j-3):j-1, j+1:min(count-1, j+3)];
        baseline = median(steps(neighbours));
        [right, matched] = MatchApex(R(:, j+1), R(:, j));
        if ~matched
            continue; % An unaligned section jump is not proof of a state jump.
        end
        step = norm(right(1:13) - R(1:13, j), inf);
        if step > 50*baseline
            first = max(1, j-3);
            last = min(count, j+4);
            signatures = SpeedSignature(R(:, first:last));
            signatureSteps = vecnorm(diff(signatures, 1, 2), 2, 1);
            if ~all(isfinite(signatureSteps)), continue; end
            signatureStep = signatureSteps(j-first+1);
            signatureRatio = signatureStep / median(signatureSteps(neighbours-first+1));
            if signatureRatio > 10
                cut = struct('column', j, 'ratio', step/baseline, 'dE', dE(j), ...
                    'dT_rel', dT(j), 'signature_ratio', signatureRatio);
                return;
            end
        end
    end
end

function [X, matched] = MatchApex(X, anchor)
    [~, info] = PoincareSectionRegulation(anchor);
    matched = false;
    if ~isfield(info.apex, 'is_start')
        return;
    end
    % Match the stored apex even when the canonical re-anchor failed.
    chosen = find(info.apex.is_start, 1);
    if isempty(chosen)
        return;
    end
    phase = info.apex.phase_to_BL_TD(chosen);
    options = struct('Rule', 'target', 'TargetPhaseBL', phase);
    [candidate, info] = PoincareSectionRegulation(X, options);
    matched = ismember(string(info.status), ["canonical", "shifted"]);
    if matched
        X = candidate;
    end
end

function [R, switched] = TrackApex(R, skip)
    switched = zeros(1, 0);
    count = size(R, 2);
    if count < 3
        return;
    end
    skipped = false(1, count);
    skipped(skip) = true;
    steps = vecnorm(diff(R(1:13, :), 1, 2), inf, 1);
    for j = 2:count
        step = steps(j-1);
        if j == 2
            baseline = steps(2);
        else
            baseline = median(steps(max(1, j-4):j-2));
        end
        if skipped(j) || step <= 10*baseline
            continue;
        end

        [~, info] = PoincareSectionRegulation(R(:, j));
        if ~isfield(info.apex, 'phase_to_BL_TD')
            continue;
        end
        phases = info.apex.phase_to_BL_TD;
        bestStep = Inf;
        for k = 1:numel(phases)
            options = struct('Rule', 'target', 'TargetPhaseBL', phases(k));
            [candidate, candidateInfo] = PoincareSectionRegulation(R(:, j), options);
            if ~ismember(string(candidateInfo.status), ["canonical", "shifted"])
                continue;
            end
            candidateStep = norm(candidate(1:13) - R(1:13, j-1), inf);
            if candidateStep < bestStep
                best = candidate;
                bestStep = candidateStep;
            end
        end
        if bestStep <= step/10
            R(:, j) = best;
            switched(end+1) = j; %#ok<AGROW>
            steps(j-1) = bestStep;
            if j < count
                steps(j) = norm(R(1:13, j+1) - R(1:13, j), inf);
            end
        end
    end
end

function [record, energy, endDuty] = PrepareRecord(results, section, file, gaitClass, flags, P, unanchored)
    statuses = string({section.status});
    allowed = ismember(statuses, ["canonical", "shifted"]);
    allowed(unanchored) = statuses(unanchored) == "polish-failed";
    bad = find(~allowed, 1);
    if ~isempty(bad)
        error('BuildDaughterBranch:SectionRegulation', ...
            'Branch %s column %d has section status %s.', file, bad, statuses(bad));
    end
    assert(ValidBranch(results, P), 'BuildDaughterBranch:InvalidBranch', ...
        'Expected finite 29-row orbits at the set parameters in %s.', file);
    [results, chartSwitches] = TrackApex(results, unanchored);
    [results, polish, bad] = PolishAnchoredColumns(results, gaitClass, unanchored);
    if ~isempty(bad)
        error('BuildDaughterBranch:ClassDefect', ...
            'Branch %s column %d has %s defect %.9g before polish (limit 1e-6).', ...
            file, bad, gaitClass, polish(bad).constraintBefore);
    end
    count = size(results, 2);
    anchored = true(1, count);
    anchored(unanchored) = false;
    labels = strings(1, count);
    speeds = NaN(1, count);
    energy = NaN(1, count);
    residuals = Inf(1, count);
    for j = 1:count
        if anchored(j)
            results(1:22, j) = EventTimingRegulation(results(1:22, j));
        end
        residual = Quadrupedal_ZeroFun_v2(results(1:22, j), P, 'skipSolve');
        if numel(residual) == 22 && isreal(residual) && all(isfinite(residual(:)))
            residuals(j) = norm(residual(:), inf);
        end
        [~, labels(j), ~, ~, gait] = Gait_Identification(results(:, j));
        speeds(j) = gait.meanSpeed;
        adm = ContactAdmissibility(results(:, j));
        energy(j) = adm.energy;
    end
    CheckResiduals(residuals, file);
    endDuty = [min(gait.duty), max(gait.duty)];
    assert(all(isfinite(speeds)) && all(isfinite(energy)) && all(isfinite(endDuty)), ...
        'BuildDaughterBranch:InvalidDiagnostics', 'Nonfinite orbit diagnostics in %s.', file);
    [~, id] = fileparts(file);
    record = struct('results', results, 'labels', labels, 'speeds', speeds, ...
        'section_info', section, 'polish_info', polish, 'flags', flags, ...
        'branch_id', id, 'gait_class', gaitClass, 'derived_from', '', 'swap', '', ...
        'build', 'BuildDaughterBranch', 'created', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        'offsets', [], 'partner_offsets', [], 'chart_switches', chartSwitches);
    record.polish_rejected = [];
    if ~isempty(polish)
        record.polish_rejected = find(strcmp({polish.status}, 'rejected'));
    end
end

function [results, polish, bad] = PolishAnchoredColumns(results, gaitClass, unanchored)
    polish = [];
    bad = [];
    if isempty(gaitClass), return; end
    [zeroStep, polish] = SymmetricPolish(results, gaitClass, struct('MaxIterations', 0));
    bad = find(~([polish.constraintBefore] <= 1e-6), 1);
    if ~isempty(bad), return; end

    anchored = true(1, size(results, 2));
    anchored(unanchored) = false;
    unchanged = strcmp({polish.status}, 'unchanged');
    keep = anchored & unchanged;
    results(:, keep) = zeroStep(:, keep);
    improve = anchored & ~unchanged;
    if any(improve)
        [improved, diagnostics] = SymmetricPolish(results(:, improve), gaitClass, ...
            struct('Tolerance', 1e-11, 'MaxIterations', 3));
        results(:, improve) = improved;
        polish(improve) = diagnostics;
    end
end

function isRest = IsRest(energyAboveRest, maxDuty)
    isRest = abs(energyAboveRest) <= 1e-6 || ...
        (abs(energyAboveRest) <= 1e-4 && maxDuty >= 0.99);
end

function [type, evidence] = DescribeEnd(type, flag, energyAboveRest, duty, speed, hitColumnLimit, stateJump, period)
    if isempty(type)
        if IsRest(energyAboveRest, duty(2))
            type = 'rest';
        elseif duty(1) <= 1e-3
            type = 'grazing';
        elseif duty(1) >= 1 - 1e-3
            type = 'full stance';
        elseif ~isempty(stateJump)
            type = 'jump';
        elseif flag == "Algorithm stopped: Torso height smaller than 30% of leg length."
            type = 'height';
        elseif flag == "Algorithm stopped: Torso speed faster than 15."
            type = 'speed';
        elseif flag == "Algorithm stopped: the mean speed turned negative (AllowNegativeSpeed off)."
            type = 'negative speed';
        elseif hitColumnLimit
            type = 'column limit';
        else
            type = 'numerical';
        end
    end
    evidence = sprintf(['%s | energy - ll %.9g | min duty %.9g | max duty %.9g | speed %.9g' ...
        ' | period %.9g -> %.9g'], flag, energyAboveRest, duty(1), duty(2), speed, period(1), period(2));
end

function valid = ValidBranch(results, P)
    valid = isnumeric(results) && isreal(results) && ismatrix(results) && size(results, 1) == 29 && ...
        ~isempty(results) && all(isfinite(results), 'all') && all(results(22, :) > 0) && ...
        all(abs(results(23:29, :) - P(:)) <= 1e-12, 'all');
end

function CheckResiduals(residuals, file)
    bad = find(~isfinite(residuals) | residuals > 1e-9, 1);
    if ~isempty(bad)
        error('BuildDaughterBranch:BranchResidual', ...
            'Branch %s column %d has residual %.3g.', file, bad, residuals(bad));
    end
end

function SaveRawContinuation(file, results, flags, seed_info)
    temporary = [tempname(fileparts(file)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary}));
    save(temporary, 'results', 'flags', 'seed_info');
    PublishFile(temporary, file, false);
    clear cleanup
end

function DeleteTemporaryFiles(files)
    for j = 1:numel(files)
        if isfile(files{j})
            delete(files{j});
        end
    end
end

function family = BranchFamily(fullSource, source)
    family = source;
    try
        if isempty(whos('-file', fullSource, 'derived_from')), return; end
        data = load(fullSource, 'derived_from');
    catch
        % ReadResults handles unreadable files.
        return;
    end
    leaf = PortablePath(data.derived_from);
    if leaf ~= "" && ~contains(leaf, "/")
        family = fileparts(source) + "/" + leaf;
    end
end

function signature = ReadCache(file, entry)
    signature = [];
    if ~isfile(file), return; end
    try
        data = load(file, 'source', 'bytes', 'datenum', 'signature');
        if all(isfield(data, {'source', 'bytes', 'datenum', 'signature'})) && ...
                strcmp(data.source, entry.file) && isequal(data.bytes, entry.bytes) && ...
                isequal(data.datenum, entry.datenum) && isnumeric(data.signature) && ...
                isreal(data.signature) && ismatrix(data.signature) && size(data.signature,1) == 24
            signature = data.signature;
        end
    catch
        % An unreadable cache is rebuilt from its source.
    end
end

function [results, reason] = ReadResults(file, parameters, tolerance)
    results = [];
    reason = "No nonempty real 29-row results matrix.";
    try
        if isempty(whos('-file', file, 'results')), return; end
        data = load(file, 'results');
    catch
        reason = "Source MAT file could not be read.";
        return;
    end
    R = data.results;
    if ~isnumeric(R) || ~isreal(R) || ~ismatrix(R) || size(R,1) ~= 29 || isempty(R), return; end
    if ~all(abs(R(23:29,:) - parameters(:)) <= tolerance, 'all')
        reason = "Parameter rows differ from the set.";
        return;
    end
    results = R;
    reason = "";
end

function [best, image, worst] = BestImage(queries, curve)
    best = Inf;
    worst = Inf;
    image = 0;
    if ~any(curve.valid), return; end
    for j = 1:numel(queries)
        valid = all(isfinite(queries{j}), 1);
        if ~any(valid), continue; end
        distances = PolylineDistances(queries{j}(:,valid), curve);
        distance = median(distances);
        if distance < best
            best = distance;
            image = j;
            worst = max(distances);
        end
    end
end

% The image order and polyline geometry mirror BranchDaughters_Quadruped_v2.

function labels = ImageLabels()
    labels = ["identity", "hind swap", "fore swap", "hind and fore swaps", ...
        "mirror", "mirror of hind swap", "mirror of fore swap", "mirror of hind and fore swaps"];
end

function curve = BranchPolyline(signature)
    valid = all(isfinite(signature), 1);
    % Never bridge a column whose signature could not be evaluated.
    segments = valid(1:end-1) & valid(2:end);
    a = find(segments);
    step = signature(:,a+1) - signature(:,a);
    curve = struct('signature', signature, 'valid', valid, 'start', signature(:,a), ...
        'step', step, 'length_squared', max(sum(step.^2, 1), realmin));
end

function distances = PolylineDistances(queries, curve)
    vertices = curve.signature(:,curve.valid);
    distances = inf(1, size(queries,2));
    for j = 1:numel(distances)
        if ~all(isfinite(queries(:,j))), continue; end
        % The vertices also cover isolated valid points and singletons.
        d = min(vecnorm(queries(:,j) - vertices));
        if ~isempty(curve.start)
            offset = queries(:,j) - curve.start;
            t = min(max(sum(offset .* curve.step, 1) ./ curve.length_squared, 0), 1);
            d = min(d, min(vecnorm(offset - curve.step .* t)));
        end
        distances(j) = d;
    end
end

function files = ListFiles(root, folder, pattern)
    listing = dir(fullfile(root, folder, pattern));
    names = sort(string({listing(~[listing.isdir]).name}));
    files = folder + "/" + names(:);
end

function path = RelativePath(file, root)
    file = replace(string(file), "\", "/");
    prefix = replace(string(root), "\", "/") + "/";
    assert(startsWith(file, prefix), 'BuildDaughterBranch:PathOutsideRoot', 'Expected a path under P2.');
    path = extractAfter(file, strlength(prefix));
end

function path = PortablePath(value)
    path = replace(string(value), "\", "/");
    assert(isscalar(path) && ~ismissing(path) && ...
        isempty(regexp(char(path), '^(?:/|[A-Za-z]:)|(?:^|/)\.\.(?:/|$)', 'once')), ...
        'BuildDaughterBranch:InvalidPath', 'Expected a P2-relative path in the stored data.');
end

function MakeFolder(root, folder)
    full = fullfile(root, folder);
    if ~isfolder(full)
        ok = mkdir(full);
        assert(ok, 'BuildDaughterBranch:CreateFolder', 'Could not create %s.', folder);
    end
end

function SaveMat(root, file, contents, exclusive)
    if nargin < 4, exclusive = false; end
    target = fullfile(root, file);
    temporary = [tempname(fileparts(target)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    save(temporary, '-struct', 'contents');
    PublishFile(temporary, target, exclusive);
end

function WriteCsv(root, file, T)
    target = fullfile(root, file);
    temporary = [tempname(fileparts(target)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    writetable(T, temporary, 'FileType', 'text', 'Delimiter', ',');
    PublishFile(temporary, target, false);
end

function DeleteTemporaryFile(file)
    if isfile(file), delete(file); end
end

function PublishFile(temporary, file, exclusive)
    if exclusive
        assert(~PathExists(file), 'BuildDaughterBranch:FileExists', 'File already exists: %s.', file);
        [ok, message] = movefile(temporary, file);
    else
        [ok, message] = movefile(temporary, file, 'f');
    end
    assert(ok, 'BuildDaughterBranch:PublishFailed', 'Could not publish %s. %s', file, message);
end

function queries = ClosureQueries(results, identity, n)
    if nargin < 3, n = size(results, 2); end
    queries = cell(1, 8);
    queries{1} = identity;
    if n < 31, return; end
    for image = 2:8
        queries{image} = SpeedSignature(results(:, n-1:n), image);
    end
end

function closure = ClosureDistance(queries, n)
    if nargin < 2, n = size(queries{1}, 2); end
    closure = struct('column', n, 'distance', Inf, 'nearest_column', NaN, 'image', "");
    lastEligible = n - 30;
    if lastEligible < 1, return; end

    identity = queries{1}(:, 1:n);
    steps = vecnorm(diff(identity, 1, 2), 2, 1);
    % Finite adjacent pairs provide a lower bound on travelled arc length.
    % Missing columns never add length or connect across a gap in the curve.
    steps(~isfinite(steps)) = 0;
    arc = fliplr(cumsum(fliplr(steps)));
    earlier = identity(:, 1:lastEligible);
    earlier(:, arc(1:lastEligible) < 0.05) = NaN;
    curve = BranchPolyline(earlier);
    % Nonidentity queries may contain just the last segment (ClosureQueries).
    pair = cell(size(queries));
    for image = 1:numel(queries)
        Q = queries{image};
        if size(Q, 2) == 2
            pair{image} = Q;
        else
            pair{image} = Q(:, n-1:n);
        end
    end
    [distance, image, ~, vertex] = SegmentEvidence(pair, 2, curve);
    if image ~= 0
        labels = ImageLabels();
        closure.distance = distance;
        closure.nearest_column = vertex;
        closure.image = labels(image);
    end
end

function cosines = CornerCosines(signature)
    count = size(signature, 2);
    cosines = NaN(1, count);
    if count < 3, return; end

    steps = diff(signature, 1, 2);
    lengths = vecnorm(steps, 2, 1);
    usable = isfinite(lengths) & lengths >= 1e-6;
    incoming = find(usable(1:end-1) & usable(2:end));
    u = steps(:, incoming) ./ lengths(incoming);
    v = steps(:, incoming+1) ./ lengths(incoming+1);
    cosines(incoming+1) = min(1, max(-1, sum(u .* v, 1)));
end

function junction = FirstJunction(results, first, last, seedClass, seedInPlace)
    junction = [];
    for column = first:last
        [atJunction, label, defect] = JunctionColumn(results(:, column), seedClass, seedInPlace);
        if atJunction
            junction = struct('column', column, 'label', label, 'defect', defect);
            return;
        end
    end
end

function [atJunction, label, defect] = JunctionColumn(result, seedClass, seedInPlace, measureDefect)
    if nargin < 4, measureDefect = false; end
    [~, label, ~, ~, gait] = Gait_Identification(result);
    class = GaitClass(label);
    rank = SymmetryRank(class);
    seedRank = SymmetryRank(seedClass);
    inPlace = abs(gait.meanSpeed) <= 1e-6;
    atJunction = DominatesKey(rank, inPlace, seedRank, seedInPlace);
    defect = NaN;
    if atJunction && rank == seedRank
        defect = abs(gait.meanSpeed);
    elseif (atJunction || measureDefect) && ismember(class, ["symmetrical", "couplet"])
        regulated = PoincareSectionRegulation(result);
        [~, info] = SymmetricPolish(regulated, PolishClass(label, class), struct('MaxIterations', 0));
        defect = info.constraintBefore;
        atJunction = atJunction && defect <= 1e-6;
    end
end
