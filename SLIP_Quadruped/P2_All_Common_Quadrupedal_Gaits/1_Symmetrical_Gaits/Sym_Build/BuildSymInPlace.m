function record = BuildSymInPlace(setName, branchId, mode)
%BUILDSYMINPLACE Continue pace or tolt at zero speed and save its hind image.
%   RECORD = BuildSymInPlace(SETNAME, 'PCIP') uses the zero-speed end of
%   the Phase 3 pace. Use 'TLIP' for the Phase 3 tolt.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path. Both outputs are saved in the set's S0 folder.
%   The seed solves constrain mean speed. The continuation uses the
%   periodic residual and reports the first column with |meanSpeed| > 1e-6.
%   The continuation output is checkpointed under the set's _logs folder
%   before the branch and its hind image are prepared for saving.
%   BuildSymInPlace(SETNAME, BRANCHID, 'FromRaw') rebuilds both files from
%   that checkpoint. The records set rebuilt_from_raw on this path.
%   chart_switches lists columns moved to follow the preceding apex chart.
%   Zero-speed end distances are Euclidean point-to-polyline distances
%   in rows 1:22, minimized over apex charts. The endpoint record also
%   stores the phases used for the fitted and source points.

    sets = SymSets();
    set = sets(strcmp({sets.name}, setName));
    assert(isscalar(set), 'BuildSymInPlace:UnknownSet', 'Unknown set %s.', char(setName));
    branchId = char(branchId);
    switch branchId
        case 'PCIP'
            sourceId = 'PC';
            gaitClass = 'PC';
            imageClass = 'TR';
            imageFile = ['TRIP_' set.name '.mat'];
        case 'TLIP'
            sourceId = 'TL';
            gaitClass = 'symmetric';
            imageClass = 'symmetric';
            imageFile = ['TLIP_' set.name '_hind.mat'];
        otherwise
            error('BuildSymInPlace:UnknownBranch', 'Expected PCIP or TLIP, got %s.', branchId);
    end

    fromRaw = nargin == 3;
    if fromRaw
        assert(isscalar(string(mode)) && strcmp(mode, 'FromRaw'), ...
            'BuildSymInPlace:UnknownMode', 'Expected the optional mode ''FromRaw''.');
    end

    P = set.P(:);
    folder = fullfile(set.folder, 'S0');
    logFolder = fullfile(set.folder, '_logs');
    MakeFolder(folder);
    MakeFolder(logFolder);
    id = [branchId '_' set.name];
    file = [id '.mat'];
    rawFile = fullfile(logFolder, [id '_raw.mat']);
    if fromRaw
        assert(isfile(rawFile), 'BuildSymInPlace:MissingRaw', 'Raw continuation file %s is missing.', rawFile);
        raw = load(rawFile, 'results', 'flags', 'seed_info');
        assert(all(isfield(raw, {'results', 'flags', 'seed_info'})) && ...
            isscalar(raw.seed_info) && all(isfield(raw.seed_info, {'seed_description', 'source_end'})), ...
            'BuildSymInPlace:InvalidRaw', 'Missing continuation or seed data in %s.', rawFile);
        results = raw.results;
        flags = raw.flags;
        seedInfo = raw.seed_info;
    else
        sourceFile = fullfile(set.folder, 'S1', [sourceId '_' set.name '.mat']);
        [results, flags, seedInfo] = ContinueInPlace(sourceFile, P, logFolder);
        SaveRawContinuation(rawFile, results, flags, seedInfo);
    end
    try
        assert(ValidBranch(results, P), 'BuildSymInPlace:InvalidBranch', ...
            'Expected a nonempty 29-row continuation at the parameters for %s.', id);
        sourceEnd = seedInfo.source_end;
        assert(size(sourceEnd, 2) == 3 && ValidBranch(sourceEnd, P), ...
            'BuildSymInPlace:InvalidSource', 'Expected three source end columns at the parameters for %s.', id);
        seedDescription = seedInfo.seed_description;
        adm = ContactAdmissibility(results(:, [1 end]));
        endEnergies = adm.energy;
        assert(all(isfinite(endEnergies)), 'BuildSymInPlace:InvalidEnergy', ...
            'Continuation returned a nonfinite end energy for %s.', branchId);
        if endEnergies(1) > endEnergies(2)
            results = fliplr(results);
        end

        [results, sectionInfo] = PoincareSectionRegulation(results);
        CheckSections(sectionInfo, file, false);
        [results, chartSwitches] = TrackApex(results, []);
        [record, energy] = PrepareRecord(results, sectionInfo, file, gaitClass, flags, ...
            seedDescription, sourceEnd, []);
        record.chart_switches = chartSwitches;
        record.rebuilt_from_raw = fromRaw;

        [renamed, renameInfo] = RenameLegs(record.results, 'hind');
        CheckResiduals([renameInfo.residualAfter], imageFile);
        imageSections = struct('status', {renameInfo.poincareStatus});
        unanchoredColumns = CheckSections(imageSections, imageFile, true);
        [renamed, imageChartSwitches] = TrackApex(renamed, unanchoredColumns);
        % Fit the renamed samples in the image's own canonical chart.
        renamedSourceEnd = RenameLegs(sourceEnd, 'hind');
        [image, imageEnergy] = PrepareRecord(renamed, imageSections, imageFile, imageClass, ...
            flags, seedDescription, renamedSourceEnd, unanchoredColumns);
        image.derived_from = file;
        image.swap = 'hind';
        image.unanchored_columns = unanchoredColumns;
        image.chart_switches = imageChartSwitches;
        image.rebuilt_from_raw = fromRaw;

        SaveBranchPair(folder, file, record, imageFile, image);
        PrintSummary(file, record, energy);
        PrintSummary(imageFile, image, imageEnergy);
    catch ME
        id = ME.identifier;
        if isempty(id)
            id = 'BuildSymInPlace:PostProcessingFailed';
        end
        failure = MException(id, '%s\nraw continuation saved to %s', ME.message, rawFile);
        throw(addCause(failure, ME));
    end
    record.status = 'built';
    record.file = fullfile(folder, file);
    record.derived_file = fullfile(folder, imageFile);
end

function [results, flags, seedInfo] = ContinueInPlace(sourceFile, P, logFolder)
    [sourceEnd, sourceColumn, sourceSpeed] = SourceEnd(sourceFile, P);
    solver = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    X1 = SolveSeed(sourceEnd(1:22, 1), P, [], solver);
    energy1 = SeedEnergy(X1, P);
    try
        X2 = SolveSeed(X1, P, energy1 + 1e-3, solver);
    catch higherEnergyFailure
        try
            X2 = SolveSeed(X1, P, energy1 - 1e-3, solver);
        catch lowerEnergyFailure
            throw(addCause(lowerEnergyFailure, higherEnergyFailure));
        end
    end
    seedDescription = struct('source_file', sourceFile, 'column', sourceColumn, ...
        'speed', sourceSpeed, 'X1_energy', energy1, 'X2_energy', SeedEnergy(X2, P));

    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 2, ...
        'MaxIterationsPerDirection', 1500, 'CoupletChangeGraceSteps', 1e9, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, ...
        'IlluSols', false, 'DisplayCommandStatus', false, 'DirectionPauseSeconds', 0, ...
        'FailurePauseSeconds', 0, 'RadiusReductionPauseSeconds', 0, ...
        'SaveTempSol', false, 'LogFolder', logFolder, 'AdmissibilityPreset', 'search', ...
        'RequireRetraction', false, 'AllowNegativeSpeed', false);
    [results, flags] = NumericalContinuation1D_Quadruped_v2(X1, X2, P, 0.01, solver, runOptions);
    seedInfo = struct('seed_description', seedDescription, 'source_end', sourceEnd, ...
        'X1', X1, 'X2', X2, 'P', P);
end

function [sourceEnd, sourceColumn, sourceSpeed] = SourceEnd(file, P)
    assert(isfile(file), 'BuildSymInPlace:MissingSource', 'Source branch %s is missing.', file);
    data = load(file, 'results');
    assert(isfield(data, 'results'), 'BuildSymInPlace:InvalidSource', ...
        'Source file %s does not contain results.', file);
    results = data.results;
    count = size(results, 2);
    assert(count >= 3 && ValidBranch(results, P), ...
        'BuildSymInPlace:InvalidSource', ...
        'Source %s must contain at least three finite solutions at the requested parameters.', file);
    adm = ContactAdmissibility(results(:, [1 end]));
    if abs(adm.meanSpeed(1)) <= 0.01
        sourceColumn = 1;
        sourceSpeed = adm.meanSpeed(1);
        sourceEnd = results(:, 1:3);
    elseif abs(adm.meanSpeed(2)) <= 0.01
        sourceColumn = count;
        sourceSpeed = adm.meanSpeed(2);
        sourceEnd = results(:, end:-1:end-2);
    else
        error('BuildSymInPlace:NoZeroSpeedEnd', ...
            'Neither end of %s has |mean speed| <= 0.01 (speeds %.6g, %.6g).', ...
            file, adm.meanSpeed(1), adm.meanSpeed(2));
    end
end

function valid = ValidBranch(results, P)
    valid = isnumeric(results) && isreal(results) && ismatrix(results) && size(results, 1) == 29 && ...
        ~isempty(results) && all(isfinite(results), 'all') && all(results(22, :) > 0) && ...
        all(results(23:29, :) == P, 'all');
end

function X = SolveSeed(guess, P, targetEnergy, solver)
    objective = @(z) SeedResidual(z, P, targetEnergy);
    X = EventTimingRegulation(fsolve(objective, guess, solver));
    residual = objective(X);
    assert(isreal(X) && all(isfinite(X)) && X(22) > 0 && ...
        isreal(residual) && all(isfinite(residual)) && norm(residual, inf) <= 1e-9, ...
        'BuildSymInPlace:SeedFailed', ...
        'In-place seed gave residual %.6g with energy target %s.', ...
        norm(residual, inf), mat2str(targetEnergy));
end

function residual = SeedResidual(z, P, targetEnergy)
    [periodic, t, Y] = Quadrupedal_ZeroFun_v2(z, P, 'skipSolve');
    % Same displacement-over-period measurement as ContactAdmissibility.
    meanSpeed = (Y(end, 1) - Y(1, 1)) / (t(end) - t(1));
    residual = [periodic(:); meanSpeed];
    if ~isempty(targetEnergy)
        residual(end + 1, 1) = SeedEnergy(z, P) - targetEnergy;
    end
end

function energy = SeedEnergy(X, P)
    contact = ContactAdmissibility([X; P]);
    energy = contact.energy;
    assert(isfinite(energy), 'BuildSymInPlace:InvalidSeedEnergy', ...
        'Could not measure the in-place seed energy.');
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

function [record, energy] = PrepareRecord(results, sectionInfo, file, gaitClass, ...
        flags, seedDescription, sourceEnd, unanchoredColumns)
    count = size(results, 2);
    anchored = true(1, count);
    anchored(unanchoredColumns) = false;
    if isempty(unanchoredColumns)
        [results, polishInfo] = SymmetricPolish(results, gaitClass);
    else
        % Assess symmetry without changing the renamed orbit in its source chart.
        [~, heldInfo] = SymmetricPolish(results(:, unanchoredColumns), gaitClass, ...
            struct('MaxIterations', 0));
        polishInfo = repmat(heldInfo(1), 1, count);
        if any(anchored)
            [anchoredResults, anchoredInfo] = SymmetricPolish(results(:, anchored), gaitClass);
            results(:, anchored) = anchoredResults;
            polishInfo(anchored) = anchoredInfo;
        end
        polishInfo(unanchoredColumns) = heldInfo;
    end
    labels = strings(1, count);
    speeds = NaN(1, count);
    residuals = Inf(1, count);
    for j = 1:count
        if anchored(j)
            results(1:22, j) = EventTimingRegulation(results(1:22, j));
        end
        residual = Quadrupedal_ZeroFun_v2(results(1:22, j), results(23:29, j), 'skipSolve');
        if numel(residual) == 22 && isreal(residual) && all(isfinite(residual(:)))
            residuals(j) = norm(residual(:), inf);
        end
        [~, labels(j), ~, ~, gait] = Gait_Identification(results(:, j));
        speeds(j) = gait.meanSpeed;
    end
    CheckResiduals(residuals, file);
    assert(all(isfinite(speeds)), 'BuildSymInPlace:InvalidSpeed', ...
        'Post-processing returned a nonfinite mean speed for %s.', file);
    adm = ContactAdmissibility(results);
    energy = adm.energy;
    assert(all(isfinite(energy)), 'BuildSymInPlace:InvalidEnergy', ...
        'Post-processing returned a nonfinite energy for %s.', file);
    firstMovingColumn = find(abs(speeds) > 1e-6, 1);
    [~, id] = fileparts(file);
    record = struct('results', results, 'labels', labels, 'speeds', speeds, ...
        'section_info', sectionInfo, 'polish_info', polishInfo, 'flags', flags, ...
        'branch_id', id, 'gait_class', gaitClass, 'derived_from', '', 'swap', '', ...
        'build', 'BuildSymInPlace', 'created', datestr(now), ...
        'seed_description', seedDescription, 'zero_speed_end', ZeroSpeedEnd(sourceEnd, results), ...
        'left_in_place', ~isempty(firstMovingColumn), 'first_moving_column', firstMovingColumn);
end

function endpoint = ZeroSpeedEnd(sourceEnd, results)
    adm = ContactAdmissibility(sourceEnd);
    speeds = adm.meanSpeed(:);
    assert(all(isfinite(speeds)) && numel(unique(speeds)) == 3, ...
        'BuildSymInPlace:InvalidEndpointSpeeds', ...
        'The source end needs three finite, distinct mean speeds for a quadratic fit.');
    samples = sourceEnd(1:22, :);
    otherPeriods = samples(22, 2:3);
    delta = samples(14:21, 2:3) - samples(14:21, 1);
    samples(14:21, 2:3) = samples(14:21, 2:3) - otherPeriods .* round(delta ./ otherPeriods);

    % Scale the abscissa while keeping the constant term at mean speed zero.
    s = speeds / max(abs(speeds));
    coefficients = [ones(3, 1), s, s.^2] \ samples.';
    X0 = coefficients(1, :).';
    assert(all(isfinite(X0)) && X0(22) > 0, 'BuildSymInPlace:InvalidEndpoint', ...
        'The zero-speed quadratic fit did not give a finite state with positive period.');
    X0 = EventTimingRegulation(X0);
    vertices = results(1:22, :);
    [distance, phase] = ApexInvariantDistance([X0; sourceEnd(23:29, 1)], vertices);
    [sourceDistance, sourcePhase] = ApexInvariantDistance(sourceEnd(:, 1), vertices);
    endpoint = struct('X0', X0, 'distance', distance, 'source_distance', sourceDistance, ...
        'apex_phase', phase, 'source_apex_phase', sourcePhase, ...
        'distance_metric', 'Euclidean point-to-polyline, rows 1:22, minimum over apex charts');
end

function [distance, phase] = ApexInvariantDistance(point29, vertices22)
    [~, info] = PoincareSectionRegulation(point29);
    distance = Inf;
    phase = NaN;
    if isfield(info.apex, 'phase_to_BL_TD')
        phases = info.apex.phase_to_BL_TD;
        for k = 1:numel(phases)
            options = struct('Rule', 'target', 'TargetPhaseBL', phases(k));
            [candidate, candidateInfo] = PoincareSectionRegulation(point29, options);
            if ~ismember(string(candidateInfo.status), ["canonical", "shifted"])
                continue;
            end
            candidate = EventTimingRegulation(candidate(1:22));
            d = PolylineDistance(candidate, vertices22);
            if d < distance
                distance = d;
                phase = candidateInfo.apex.phase_to_BL_TD(candidateInfo.chosen);
            end
        end
    end
    if isnan(phase)
        distance = PolylineDistance(point29(1:22), vertices22);
    end
end

function distance = PolylineDistance(point, vertices)
    if size(vertices, 2) == 1
        distance = norm(point - vertices);
        return;
    end
    edges = diff(vertices, 1, 2);
    offsets = point - vertices(:, 1:end-1);
    squaredLengths = sum(edges.^2, 1);
    squaredLengths(squaredLengths == 0) = 1;
    fractions = max(0, min(1, sum(offsets .* edges, 1) ./ squaredLengths));
    distance = min(vecnorm(offsets - edges .* fractions, 2, 1));
end

function unanchoredColumns = CheckSections(sectionInfo, id, allowUnanchored)
    statuses = string({sectionInfo.status});
    % The caller checks all image residuals before allowing this exception.
    unanchoredColumns = find(allowUnanchored & statuses == "polish-failed");
    good = ismember(statuses, ["canonical", "shifted"]);
    good(unanchoredColumns) = true;
    bad = find(~good, 1);
    if ~isempty(bad)
        error('BuildSymInPlace:SectionRegulation', ...
            'Branch %s column %d has section status %s.', id, bad, statuses(bad));
    end
end

function CheckResiduals(residuals, id)
    bad = find(~isfinite(residuals) | residuals > 1e-9, 1);
    if ~isempty(bad)
        error('BuildSymInPlace:BranchResidual', ...
            'Branch %s column %d has residual %.6g.', id, bad, residuals(bad));
    end
end

function MakeFolder(folder)
    if ~isfolder(folder)
        [ok, message] = mkdir(folder);
        assert(ok, 'BuildSymInPlace:CreateFolder', 'Could not create %s. %s', folder, message);
    end
end

function SaveBranchPair(folder, file, record, imageFile, image)
    temporary = [tempname(folder) '.tmp'];
    imageTemporary = [tempname(folder) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary, imageTemporary}));
    save(temporary, '-struct', 'record');
    save(imageTemporary, '-struct', 'image');
    PublishFile(imageTemporary, fullfile(folder, imageFile));
    PublishFile(temporary, fullfile(folder, file));
    clear cleanup
end

function SaveRawContinuation(rawFile, results, flags, seed_info)
    temporary = [tempname(fileparts(rawFile)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary}));
    save(temporary, 'results', 'flags', 'seed_info');
    PublishFile(temporary, rawFile);
    clear cleanup
end

function PublishFile(temporary, file)
    [ok, message] = movefile(temporary, file);
    assert(ok, 'BuildSymInPlace:PublishFailed', 'Could not publish %s. %s', file, message);
end

function DeleteTemporaryFiles(files)
    for j = 1:numel(files)
        if isfile(files{j})
            delete(files{j});
        end
    end
end

function PrintSummary(file, record, energy)
    labels = record.labels;
    starts = [1, find(labels(2:end) ~= labels(1:end-1)) + 1];
    ends = [starts(2:end) - 1, numel(labels)];
    runs = strings(size(starts));
    for j = 1:numel(starts)
        band = energy(starts(j):ends(j));
        runs(j) = sprintf('%s x%d [%.6g, %.6g]', labels(starts(j)), ...
            numel(band), min(band), max(band));
    end
    departure = '';
    if record.left_in_place
        departure = sprintf(' | left in-place family at column %d', record.first_moving_column);
    end
    unanchored = '';
    if isfield(record, 'unanchored_columns')
        unanchored = sprintf(' | unanchored %d', numel(record.unanchored_columns));
    end
    fprintf(['%s | %d columns | speed [%.6g, %.6g] | energy [%.6g, %.6g] | %s | ' ...
        'stops %s | zero-speed distance %.6g | source distance %.6g | polish rejected %d%s%s' ...
        ' | chart switches %d\n'], ...
        file, numel(labels), min(record.speeds), max(record.speeds), min(energy), max(energy), ...
        strjoin(runs, ', '), strjoin(record.flags, ' / '), ...
        record.zero_speed_end.distance, record.zero_speed_end.source_distance, ...
        nnz(string({record.polish_info.status}) == "rejected"), unanchored, departure, ...
        numel(record.chart_switches));
end
