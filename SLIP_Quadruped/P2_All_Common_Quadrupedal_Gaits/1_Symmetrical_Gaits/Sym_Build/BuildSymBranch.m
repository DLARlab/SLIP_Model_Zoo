function record = BuildSymBranch(setName, branchId)
%BUILDSYMBRANCH Continue one symmetrical branch and save its hind-swap image.
%   RECORD = BuildSymBranch(SETNAME, BRANCHID) uses the recipe from SymSets.
%   Stored columns follow branch order, with the low-speed end first.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path. Build predecessor sets first, and try PC before PC-W.

    sets = SymSets();
    set = sets(strcmp({sets.name}, setName));
    assert(isscalar(set), 'BuildSymBranch:UnknownSet', 'Unknown set %s.', char(setName));
    recipe = set.branches(strcmp({set.branches.id}, branchId));
    assert(isscalar(recipe), 'BuildSymBranch:UnknownBranch', ...
        'Unknown branch %s for %s.', char(branchId), set.name);
    branchId = recipe.id;
    folder = fullfile(set.folder, 'S1');
    logFolder = fullfile(set.folder, '_logs');
    MakeFolder(folder);
    MakeFolder(logFolder);

    radius = 0.05;
    solver = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    [X1, X2, P, seedDescription] = SourceSeed(set, recipe, radius, solver);
    [X1, X2, P, seedDescription.parameter_moves] = ...
        CarrySeed(X1, X2, P, recipe.moves, solver);
    assert(isequal(P(:), set.P(:)), 'BuildSymBranch:WrongParameters', ...
        'Carried seed parameters differ from set %s.', set.name);

    containing = ContainingFile(folder, X1, P);
    if ~isempty(containing)
        seedDescription.reconditioned = false;
        record = struct('status', ['contained in ' containing], 'branch_id', branchId, ...
            'gait_class', recipe.gaitClass, 'seed_description', seedDescription);
        fprintf('%s %s | %s\n', set.name, branchId, record.status);
        return;
    end

    [X1, X2] = ReconditionSeedPair_Quadruped_v2(X1, X2, P, radius, solver);
    seedDescription.reconditioned = true;

    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 2, ...
        'MaxIterationsPerDirection', 1250, 'ResetFigureOnStart', false, ...
        'ClearCommandWindow', false, 'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false, 'LogFolder', logFolder, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, 'AllowNegativeSpeed', false);
    [results, flags, info] = NumericalContinuation1D_Quadruped_v2( ...
        X1, X2, P, radius, solver, runOptions);
    speeds = info.admissibility.meanSpeed;
    assert(all(isfinite(speeds)), 'BuildSymBranch:InvalidSpeed', ...
        'Continuation returned a nonfinite mean speed for %s.', branchId);
    keep = find(speeds >= -1e-6);
    assert(~isempty(keep), 'BuildSymBranch:EmptyBranch', ...
        'No columns meet the speed cutoff for %s.', branchId);
    assert(all(diff(keep) == 1), 'BuildSymBranch:NoncontiguousBranch', ...
        'The speed cutoff leaves a gap in branch %s.', branchId);
    results = results(:, keep);
    if speeds(keep(1)) > speeds(keep(end))
        results = fliplr(results);
    end
    [results, sectionInfo] = PoincareSectionRegulation(results);
    CheckSections(sectionInfo, branchId);
    assert(all(results(23:29, :) == P(:), 'all'), 'BuildSymBranch:WrongParameters', ...
        'Continuation changed the parameters for %s.', branchId);

    record = PrepareRecord(results, sectionInfo, branchId, recipe.gaitClass, flags, seedDescription);
    file = BranchFileName(record.results, branchId);

    [renamed, renameInfo] = RenameLegs(record.results, 'hind');
    if strcmp(recipe.gaitClass, 'PC')
        imageId = strrep(branchId, 'PC', 'TR');
        imageClass = 'TR';
        imageFile = BranchFileName(renamed, imageId);
    else
        imageId = branchId;
        imageClass = recipe.gaitClass;
        imageFile = [file(1:end-4) '_hind.mat'];
    end
    renameSections = struct('status', {renameInfo.poincareStatus});
    CheckSections(renameSections, imageFile);
    CheckResiduals([renameInfo.residualAfter], imageFile);
    image = PrepareRecord(renamed, renameSections, imageId, imageClass, flags, seedDescription);
    image.derived_from = file;
    image.swap = 'hind';

    SaveBranchPair(folder, file, record, imageFile, image);
    PrintSummary(file, record);
    PrintSummary(imageFile, image);
    record.status = 'built';
    record.file = fullfile(folder, file);
    record.derived_file = fullfile(folder, imageFile);
end

function [X1, X2, P, description] = SourceSeed(set, recipe, radius, solver)
    sourceFile = recipe.sourceFile;
    useAlternate = ~isfile(sourceFile) && ~isempty(recipe.sourceSet) && strcmp(recipe.gaitClass, 'PC');
    if useAlternate
        % A pace component can also supply the walking seed, or vice versa.
        otherId = 'PC';
        if strcmp(recipe.id, 'PC')
            otherId = 'PC-W';
        end
        alternative = fullfile(fileparts(sourceFile), [otherId '_' recipe.sourceSet '.mat']);
        if isfile(alternative)
            sourceFile = alternative;
        end
    end
    assert(isfile(sourceFile), 'BuildSymBranch:MissingSeedFile', ...
        'Seed branch %s is missing. Build the prerequisite branch first.', sourceFile);
    data = load(sourceFile, 'results');
    source = data.results;
    expectedP = set.P(:);
    for move = recipe.moves
        expectedP(move.index) = move.from;
    end
    assert(size(source, 1) == 29 && ~isempty(source) && all(isfinite(source), 'all') && ...
        all(source(23:29, :) == expectedP, 'all'), 'BuildSymBranch:InvalidSeedBranch', ...
        'Seed file %s must contain finite 29-row solutions at the recipe source parameters.', sourceFile);

    adm = ContactAdmissibility(source);
    distance = abs(adm.meanSpeed - recipe.seedSpeed);
    distance(~isfinite(distance)) = Inf;
    if useAlternate
        for j = 1:size(source, 2)
            [~, label] = Gait_Identification(source(1:22, j));
            if ~strcmp(label, recipe.id)
                distance(j) = Inf;
            end
        end
    end
    [nearest, index] = min(distance);
    assert(isfinite(nearest), 'BuildSymBranch:NoSeedColumn', ...
        'No eligible seed column for %s in %s.', recipe.id, sourceFile);
    X1 = source(1:22, index);
    P = source(23:29, index);
    seed = struct('X', X1, 'Para', P, 'results', source, 'index', index);
    X2 = SeedAtRadius_Quadruped_v2(seed, radius, solver);
    description = struct('source_file', sourceFile, 'column', index, ...
        'speed', adm.meanSpeed(index), 'parameter_moves', recipe.moves);
end

function [X1, X2, P, moves] = CarrySeed(X1, X2, P, moves, solver)
    for j = 1:numel(moves)
        move = moves(j);
        options = struct('Steps', move.steps);
        try
            [X1, X2, P] = ParameterInterimSearch_Quadruped_v2( ...
                X1, X2, P, move.parameter, move.target, solver, options);
        catch firstFailure
            options.Steps = 2 * move.steps;
            try
                [X1, X2, P] = ParameterInterimSearch_Quadruped_v2( ...
                    X1, X2, P, move.parameter, move.target, solver, options);
            catch retryFailure
                throw(addCause(retryFailure, firstFailure));
            end
        end
        moves(j).steps = options.Steps;
    end
end

function file = ContainingFile(folder, X, P)
    file = '';
    files = dir(fullfile(folder, '*.mat'));
    if isempty(files)
        return;
    end
    % Compare in the same apex and event chart used by stored branches.
    [canonical, section] = PoincareSectionRegulation([X; P]);
    comparison = X;
    if ismember(string(section.status), ["canonical", "shifted"])
        comparison = EventTimingRegulation(canonical(1:22));
    end
    for j = 1:numel(files)
        data = load(fullfile(folder, files(j).name), 'results', 'derived_from');
        if ~isfield(data, 'derived_from') || ~isempty(char(data.derived_from)) || ...
                ~isfield(data, 'results') || size(data.results, 1) ~= 29 || ...
                isempty(data.results) || ~all(isfinite(data.results), 'all') || ...
                ~all(data.results(23:29, :) == P(:), 'all')
            continue;
        end
        vertices = data.results(1:22, :);
        if WithinPolyline(X, vertices, 1e-3) || WithinPolyline(comparison, vertices, 1e-3)
            file = files(j).name;
            return;
        end
    end
end

function contained = WithinPolyline(point, vertices, tolerance)
    if size(vertices, 2) == 1
        contained = norm(point - vertices, inf) <= tolerance;
        return;
    end
    % A segment enters the infinity-norm ball when one interpolation
    % fraction satisfies the bounds of every coordinate.
    edges = diff(vertices, 1, 2);
    offsets = point - vertices(:, 1:end-1);
    flat = edges == 0;
    edges(flat) = 1;
    first = (offsets - tolerance) ./ edges;
    second = (offsets + tolerance) ./ edges;
    lower = min(first, second);
    upper = max(first, second);
    lower(flat) = -Inf;
    upper(flat) = Inf;
    valid = all(~flat | abs(offsets) <= tolerance, 1);
    contained = any(valid & max(0, max(lower, [], 1)) <= min(1, min(upper, [], 1)));
end

function record = PrepareRecord(results, sectionInfo, id, gaitClass, flags, seedDescription)
    [results, polishInfo] = SymmetricPolish(results, gaitClass);
    count = size(results, 2);
    labels = strings(1, count);
    speeds = NaN(1, count);
    residuals = Inf(1, count);
    for j = 1:count
        results(1:22, j) = EventTimingRegulation(results(1:22, j));
        residual = Quadrupedal_ZeroFun_v2(results(1:22, j), results(23:29, j), 'skipSolve');
        if ~isempty(residual) && all(isfinite(residual(:)))
            residuals(j) = norm(residual(:), inf);
        end
        [~, labels(j), ~, ~, gait] = Gait_Identification(results(:, j));
        speeds(j) = gait.meanSpeed;
    end
    CheckResiduals(residuals, id);
    assert(all(isfinite(speeds)), 'BuildSymBranch:InvalidSpeed', ...
        'Post-processing returned a nonfinite mean speed for %s.', id);
    record = struct('results', results, 'labels', labels, 'speeds', speeds, ...
        'section_info', sectionInfo, 'polish_info', polishInfo, 'flags', flags, ...
        'seed_description', seedDescription, 'branch_id', id, 'gait_class', gaitClass, ...
        'derived_from', '', 'build', 'BuildSymBranch', 'created', datestr(now));
end

function CheckSections(sectionInfo, id)
    statuses = string({sectionInfo.status});
    bad = find(~ismember(statuses, ["canonical", "shifted"]), 1);
    if ~isempty(bad)
        error('BuildSymBranch:SectionRegulation', ...
            'Branch %s column %d has section status %s.', id, bad, statuses(bad));
    end
end

function CheckResiduals(residuals, id)
    bad = find(~isfinite(residuals) | residuals > 1e-9, 1);
    if ~isempty(bad)
        error('BuildSymBranch:BranchResidual', ...
            'Branch %s column %d has residual %.3g.', id, bad, residuals(bad));
    end
end

function MakeFolder(folder)
    if ~isfolder(folder)
        [ok, message] = mkdir(folder);
        assert(ok, 'BuildSymBranch:CreateFolder', 'Could not create %s. %s', folder, message);
    end
end

function SaveBranchPair(folder, file, record, imageFile, image)
    temporary = [tempname(folder) '.tmp'];
    imageTemporary = [tempname(folder) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary, imageTemporary}));
    save(temporary, '-struct', 'record');
    save(imageTemporary, '-struct', 'image');
    % Publish the computed file last since it is used for the skip test.
    PublishFile(imageTemporary, fullfile(folder, imageFile));
    PublishFile(temporary, fullfile(folder, file));
    clear cleanup
end

function PublishFile(temporary, file)
    [ok, message] = movefile(temporary, file);
    assert(ok, 'BuildSymBranch:PublishFailed', 'Could not publish %s. %s', file, message);
end

function DeleteTemporaryFiles(files)
    for j = 1:numel(files)
        if isfile(files{j})
            delete(files{j});
        end
    end
end

function PrintSummary(file, record)
    labels = record.labels;
    starts = [1, find(labels(2:end) ~= labels(1:end-1)) + 1];
    ends = [starts(2:end) - 1, numel(labels)];
    runs = strings(1, numel(starts));
    for j = 1:numel(starts)
        columns = starts(j):ends(j);
        band = record.speeds(columns);
        runs(j) = sprintf('%s x%d [%.6g, %.6g]', labels(starts(j)), ...
            numel(columns), min(band), max(band));
    end
    status = string({record.polish_info.status});
    fprintf(['%s | %d columns | speed [%.6g, %.6g] | %s | stops %s | ' ...
        'polish %d polished, %d unchanged, %d rejected\n'], ...
        file, numel(labels), min(record.speeds), max(record.speeds), strjoin(runs, ', '), ...
        strjoin(record.flags, ' / '), nnz(status == "polished"), ...
        nnz(status == "unchanged"), nnz(status == "rejected"));
end
