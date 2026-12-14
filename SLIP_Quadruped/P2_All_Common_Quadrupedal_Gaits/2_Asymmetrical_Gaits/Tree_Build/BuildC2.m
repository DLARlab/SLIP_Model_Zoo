function BuildC2(setName, stage)
%BUILDC2 Build the second continuum at one parameter set.
%   BuildC2(SETNAME) or BuildC2(SETNAME, 'all') runs all stages in order.
%   BuildC2(SETNAME, STAGE) runs BG2, FG2_H, GG2, FG2_L, BG2_H, edges,
%   or 'daughters-' followed by BIP or a C2 branch stage. The sets with
%   J = 0.85 have HG2 and FG2_S stages. The one with leg length 0.65
%   also has HG2_S. The one with leg length 0.70 also has GG2_H and GE2.
%   The set with J = 1 has HG2_L and HG2_H stages.
%   The set 10_20_2 has HG2_L and HG2_H stages. Its FG3 stage restores the
%   separate branch and available Floquet records before edges. The set
%   has no FG2_L, BG2_H or GG2_H stages, and FG3 has no daughter stage.
%   Daughter searches on seeded separate branches, the two parts of HG2 and the
%   open FG2_L use only the retracting columns.
%   Run BuildC0C1 first to supply BIP and the first continuum. Branch stages
%   keep existing outputs. Daughter stages reuse Floquet and ray records,
%   and 'edges' rematches the rays against all stored branches.
%
%   See also TreeParameterSet, BuildC0C1, CheckC2.

    params = TreeParameterSet(setName);
    if nargin < 2
        stage = 'all';
    end
    stage = string(stage);
    cfg = BuildSettings(params);
    separateStages = ["FG2_S", "HG2_S", "GE2"];
    separateIds = [cfg.productsC2.FG2_S, cfg.productsC2.HG2_S, cfg.productsC2.GE2];
    separateStages = [separateStages; "daughters-" + separateStages];
    lowForeStages = ["FG2_L", "daughters-FG2_L"];
    fastBoundStages = ["BG2_H", "daughters-BG2_H"];
    fastGallopStages = ["GG2_H", "daughters-GG2_H"];
    restoreStages = strings(1, 0);
    unavailableRestoreStages = "FG3";
    if ~isempty(cfg.fg3Restore) && ~isempty(cfg.fg3Restore.source)
        restoreStages = "FG3";
        unavailableRestoreStages = strings(1, 0);
    end
    stages = ["BG2", "daughters-BIP", "daughters-BG2", cfg.hg2Stages, "FG2_H", ...
        "daughters-" + cfg.hg2Stages, "daughters-FG2_H", "GG2", "daughters-GG2", ...
        lowForeStages, fastBoundStages, fastGallopStages, ...
        separateStages(:).', restoreStages, "edges"];
    otherHG2 = setdiff(["HG2", "HG2_L", "HG2_H"], cfg.hg2Stages, 'stable');
    otherHG2 = [otherHG2, "daughters-" + otherHG2];
    if ~isscalar(stage) || ~any(stage == [stages, otherHG2, unavailableRestoreStages, "all"])
        error('BuildC2:UnknownStage', 'Stage must be one of %s, or all.', ...
            strjoin(stages, ', '));
    end
    unavailableSeparate = separateStages(:, ~ismember(separateIds, cfg.separateParents));
    unavailableStages = [otherHG2, unavailableSeparate(:).', unavailableRestoreStages];
    if params.c2.FG2_L_parent ~= "C2_FG_L"
        unavailableStages = [unavailableStages, lowForeStages];
    end
    if ~isfinite(params.c2.BG2_H)
        unavailableStages = [unavailableStages, fastBoundStages];
    end
    if ~isfinite(params.c2.GG2_H)
        unavailableStages = [unavailableStages, fastGallopStages];
    end
    if stage == "all"
        stages = stages(~ismember(stages, unavailableStages));
    elseif any(stage == unavailableStages, 'all')
        error('BuildC2:UnavailableStage', 'Parameter set %s has no %s branch.', ...
            params.name, erase(stage, "daughters-"));
    else
        stages = stage;
    end

    EnsureFolder(fullfile(params.folder, 'C2'));
    for stageName = stages
        RunStage(stageName, params, cfg);
    end
end

function cfg = BuildSettings(params)
    cfg = TreeBuildSettings(params);
    cfg.buildName = 'BuildC2';
    cfg.fg3Restore = params.separate(cfg.separateParents == cfg.productsC2.FG3);
    cfg.allEdgeParents = [cfg.allEdgeParents, cfg.additionalEdgeParentsC2];
    cfg.edgeParents = [cfg.edgeParentsC2, cfg.additionalEdgeParentsC2];
    cfg.runOptions.AdmissibilityPreset = 'search';
    cfg.runOptions.RequireRetraction = false;
    cfg.runOptions.AllowNegativeSpeed = false;
    cfg.bgSeedColumn = 5;
    hg2EndTargets = ["crossing", "push"];
    cfg.rays.(cfg.hg2Stages(1)) = struct('parent', "C2_BG", 'symmetry', 'sB- sF+', ...
        'speed', params.c2.HG2, 'measures', "hindSplit", 'seedColumn', cfg.raySeedColumn, ...
        'endTarget', hg2EndTargets(1 + ~isempty(params.c2.HG2_lowPushSpeed)));
    if numel(cfg.hg2Stages) == 2
        % Farther from the weak crossing, the second seed solve converges faster.
        cfg.rays.(cfg.hg2Stages(2)) = struct('parent', "C1_BG", 'symmetry', 'sB- sF+', ...
            'speed', params.c2.HG2_end, 'measures', "hindSplit", 'seedColumn', 61, ...
            'endTarget', hg2EndTargets(1 + ~isempty(params.c2.HG2_highPushSpeed)));
    end
    cfg.rays.FG2_H = struct('parent', "C2_BG", 'symmetry', 'sB+ sF-', ...
        'speed', params.c2.FG2_H, 'measures', "foreSplit", 'seedColumn', cfg.raySeedColumn, ...
        'endTarget', "crossing");
    cfg.rays.GG2 = struct('parent', params.c2.HG2_highId, 'symmetry', '', ...
        'speed', params.c2.GG2, 'measures', ["hindSplit", "foreSplit"], ...
        'seedColumn', cfg.raySeedColumn, 'endTarget', "crossing");
    cfg.rays.GG2_H = struct('parent', "C2_FG_L", 'symmetry', 'sB- sF+', ...
        'speed', params.c2.GG2_H, 'measures', ["hindSplit", "foreSplit"], ...
        'seedColumn', cfg.raySeedColumn, 'endTarget', "height");
    cfg.bgHighSeedOffset = 23;
end

function RunStage(stageName, params, cfg)
    started = tic;
    if stageName == "FG3"
        branchFile = RestoreBranch(params, cfg.fg3Restore.source);
        PrintSummary(stageName, branchFile, started);
        return;
    end
    if startsWith(stageName, "daughters-")
        daughterStages = string(struct2cell(cfg.daughterStages));
        parentIds = string(fieldnames(cfg.daughterStages));
        parentId = parentIds(daughterStages == stageName);
        branchFile = RequiredBranch(parentId, params, cfg);
        edges = FindDaughters(branchFile, parentId, params, cfg);
        disp(edges);
        PrintSummary(stageName, branchFile, started);
        return;
    end
    if stageName == "edges"
        [edges, edgeFile, branchFiles] = WriteEdgeTable(params, cfg);
        disp(edges(:, {'parent', 'daughter', 'energy', 'status'}));
        PrintSummary(stageName, branchFiles, started, FileLeaf(edgeFile) + " (parent branches)");
        return;
    end

    branchId = cfg.productsC2.(stageName);
    branchFile = FindBranch(branchId, params);
    if branchFile ~= ""
        fprintf('%s already exists.\n', branchFile);
    else
        runOptions = cfg.runOptions;
        logFolder = tempname;
        EnsureFolder(logFolder);
        logCleanup = onCleanup(@() rmdir(logFolder, 's'));
        runOptions.LogFolder = logFolder;

        [results, seedDescription, flags, closed] = BuildBranch(stageName, params, cfg, runOptions);
        [branchFile, record] = PrepareBranch(results, branchId, params, cfg);
        build = struct('seed', seedDescription, 'radii', repmat(cfg.radius, size(flags)), ...
            'flags', flags, 'seconds', toc(started), 'created_at', datetime('now'));
        if closed ~= ""
            build.closed = char(closed);
        end
        sourceFile = sprintf('Tree_Build/BuildC2.m, stage %s', stageName);
        SaveBranch(branchFile, record, sourceFile, build);
        if closed ~= ""
            fprintf('%s | closure %s\n', stageName, closed);
        end
        clear logCleanup
    end
    PrintSummary(stageName, branchFile, started);
end

function branchFile = RestoreBranch(params, source)
    sourceFile = fullfile(fileparts(params.folder), source);
    branchFolder = fullfile(params.folder, 'C2');
    datasetName = FileLeaf(sourceFile);
    branchFile = fullfile(branchFolder, datasetName);
    if isfile(branchFile)
        fprintf('%s already exists. Keeping the existing file.\n', branchFile);
    else
        if ~isfile(sourceFile)
            error('BuildC2:MissingRestoreSource', 'Missing restore source %s.', sourceFile);
        end
        % Keep the original branch variables and provenance.
        record = load(sourceFile);
        record.restored_from = source;
        record.restored_on = char(datetime('today', 'Format', 'yyyy-MM-dd'));
        temporary = [tempname(branchFolder) '.tmp'];
        temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
        save(temporary, '-struct', 'record');
        PublishFile(temporary, branchFile, false);
        clear temporaryCleanup
    end

    sourceFloquet = BranchFloquetFiles(fileparts(sourceFile), datasetName);
    targetFloquet = BranchFloquetFiles(branchFolder, datasetName);
    for field = {'analysis', 'log', 'critical', 'partial'}
        fromFile = sourceFloquet.(field{1});
        toFile = targetFloquet.(field{1});
        if isfile(fromFile) && ~isfile(toFile)
            EnsureFolder(targetFloquet.folder);
            temporary = [tempname(targetFloquet.folder) '.tmp'];
            temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
            [copied, message] = copyfile(fromFile, temporary);
            if ~copied
                error('BuildC2:CopyFloquetFailed', 'Could not copy %s. %s', fromFile, message);
            end
            PublishFile(temporary, toFile, false);
            clear temporaryCleanup
        end
    end
end

function [results, seedDescription, flags, closed] = BuildBranch(stageName, params, cfg, runOptions)
    P = params.P;
    closed = "";
    switch stageName
        case "BG2"
            variable = 'BG2_crossings';
            candidates = LoadSeeds(params.seedFile, variable, stageName, cfg);
            seedColumn = cfg.bgSeedColumn;
            if size(candidates, 2) < seedColumn
                error('BuildC2:ShortSeedBranch', 'BG2 needs column %d of %s in %s.', ...
                    seedColumn, variable, params.seedFile);
            end
            [X1, X2] = SeedPair(candidates, seedColumn, P, cfg);
            [results, flags, info] = NumericalContinuation1D_Quadruped_v2( ...
                X1, X2, P, cfg.radius, cfg.solver, runOptions);
            speeds = info.admissibility.meanSpeed;
            if any(~isfinite(speeds))
                error('BuildC2:InvalidBG2Speed', 'BG2 has columns with invalid mean speed.');
            end
            keep = speeds >= cfg.minimumSpeed;
            results = results(:, keep);
            speeds = speeds(keep);
            if ~isempty(speeds) && speeds(1) > speeds(end)
                results = fliplr(results);
            end
            seedDescription = sprintf('%s, %s column %d', FileLeaf(params.seedFile), variable, seedColumn);
        case {"HG2", "HG2_L", "HG2_H", "FG2_H", "GG2", "GG2_H"}
            ray = cfg.rays.(stageName);
            parentFile = RequiredBranch(ray.parent, params, cfg);
            [rayResults, rayFile] = FindRay(parentFile, ray.parent, ray.symmetry, ray.speed, cfg);
            cfg.raySeedColumn = ray.seedColumn;
            if ray.endTarget == "push"
                runOptions.AdmissibilityPreset = 'physical';
            end
            [results, flags, closing, seedColumn] = ...
                FollowRay(rayResults, ray.measures, P, stageName, cfg, runOptions, ray.endTarget);
            if ray.endTarget == "height"
                closed = closing;
            end
            if stageName == "GG2" && ~isequal(closing, "hindSplit")
                error('BuildC2:WrongGallopEnd', ...
                    'GG2 must end at a hind split crossing; found %s.', strjoin(closing, ', '));
            end
            seedDescription = sprintf('%s/_Rays/%s, column %d of the ray from %s', ...
                extractBefore(ray.parent, "_"), FileLeaf(rayFile), seedColumn, FileLeaf(parentFile));
        case {"FG2_L", "BG2_H", "FG2_S", "HG2_S", "GE2"}
            [results, seedDescription, flags, closed] = BuildLoop(stageName, params, cfg, runOptions);
    end
end

function [results, seedDescription, flags, closed] = BuildLoop(stageName, params, cfg, runOptions)
    allowForeSwap = stageName == "FG2_L";
    speedLimit = [];
    entry = params.separate(cfg.separateParents == cfg.productsC2.(stageName));
    if isempty(entry)
        [seeds, seedDescription] = ProjectLoopSeeds(stageName, params, cfg, allowForeSwap);
    else
        variable = entry.seedVariable;
        candidates = LoadSeeds(params.seedFile, variable, stageName, cfg);
        seedColumn = ceil(size(candidates, 2)/2);
        [X1, X2] = SeedPair(candidates, seedColumn, params.P, cfg);
        seeds = [X1, X2];
        seedDescription = sprintf('%s, %s column %d', FileLeaf(params.seedFile), variable, seedColumn);
    end
    if stageName == "FG2_S" || (stageName == "FG2_L" && ~isempty(params.c2.FG2_L_retractionSpeeds))
        speedLimit = cfg.slowSpeedLimit;
    end

    [firstPart, firstFlags, closed] = ...
        FollowPieces(seeds, params.P, allowForeSwap, speedLimit, stageName, cfg, runOptions);
    results = firstPart;
    flags = firstFlags;
    if closed ~= "open"
        return;
    end
    if any(stageName == ["HG2_S", "GE2"])
        error(['BuildC2:Open' char(stageName)], '%s did not close at %d columns (%s).', ...
            stageName, size(firstPart, 2), strjoin(firstFlags, ' | '));
    end

    [secondPart, secondFlags, otherClosure] = ...
        FollowPieces(fliplr(seeds), params.P, allowForeSwap, speedLimit, stageName, cfg, runOptions);
    flags = [firstFlags, secondFlags];
    if otherClosure ~= "open"
        results = secondPart;
        closed = otherClosure;
    elseif allowForeSwap || ~isempty(speedLimit)
        % Both parts include the same seed pair, stored once at the join.
        results = [fliplr(firstPart), secondPart(:, 3:end)];
    else
        error('BuildC2:OpenBG2_H', ...
            ['BG2_H did not close in either direction. The first had %d columns (%s); ' ...
            'the second had %d columns (%s).'], ...
            size(firstPart, 2), strjoin(firstFlags, ' | '), ...
            size(secondPart, 2), strjoin(secondFlags, ' | '));
    end
end

function [seeds, seedDescription] = ProjectLoopSeeds(stageName, params, cfg, allowForeSwap)
    if allowForeSwap
        sourceFile = RequiredBranch("C2_GG", params, cfg);
        source = load(sourceFile, 'results');
        sourceColumns = size(source.results, 2);
        speed = ContactAdmissibility(source.results(:, end)).meanSpeed;
        targets = [speed, speed + cfg.loopSeedSpeedStep];
        eventRows = [14 18];
        stateRows = [6 10];
    else
        sourceFile = RequiredBranch("C2_FG_H", params, cfg);
        source = load(sourceFile, 'results');
        lastColumn = size(source.results, 2);
        sourceColumns = [lastColumn - cfg.bgHighSeedOffset, lastColumn];
        if sourceColumns(1) < 1
            error('BuildC2:ShortFG2_H', 'BG2_H needs at least %d columns of %s.', ...
                cfg.bgHighSeedOffset + 1, sourceFile);
        end
        % The speed near this junction is nearly stationary.
        targets = [];
        eventRows = [16 20];
        stateRows = [8 12];
    end
    seeds = SolveLoopSeeds(source.results(1:22, sourceColumns), eventRows, stateRows, ...
        targets, params.P, stageName, cfg);
    seedDescription = sprintf('%s, source columns %s projected onto paired legs', ...
        FileLeaf(sourceFile), mat2str(sourceColumns));
end

function seeds = SolveLoopSeeds(guesses, eventRows, stateRows, targets, P, stageName, cfg)
    seeds = zeros(22, 2);
    for j = 1:2
        if j == 2 && ~isempty(targets)
            guess = seeds(:, 1);
        else
            guess = guesses(:, j);
            for offset = 0:1
                eventPair = eventRows + offset;
                statePair = stateRows + offset;
                delta = StrideDifference(guess(eventPair(2)) - guess(eventPair(1)), guess(22));
                guess(eventPair) = guess(eventPair(1)) + delta/2;
                guess(statePair) = mean(guess(statePair));
            end
        end
        if isempty(targets)
            objective = @(z) LoopResidual(z, P, []);
        else
            objective = @(z) LoopResidual(z, P, targets(j));
        end
        [solved, residual] = fsolve(objective, guess, cfg.solver);
        residualNorm = norm(residual, inf);
        period = solved(22);
        separation = StrideDifference(solved(eventRows(2)) - solved(eventRows(1)), period);
        if isempty(residual) || ~(residualNorm < cfg.residualTolerance && ...
                abs(separation) < cfg.loopPairTolerance*period)
            error('BuildC2:LoopSeedFailed', ...
                '%s seed %d has residual %.3g and a touchdown separation of %.3g strides.', ...
                stageName, j, residualNorm, abs(separation)/period);
        end
        seeds(:, j) = solved;
    end
end

function residual = LoopResidual(z, P, targetSpeed)
    if isempty(targetSpeed)
        residual = Quadrupedal_ZeroFun_v2(z, P, 'skipSolve');
        residual = residual(:);
        return;
    end
    [residual, timeSamples, stateSamples] = Quadrupedal_ZeroFun_v2(z, P, 'skipSolve');
    meanSpeed = (stateSamples(end, 1) - stateSamples(1, 1))/(timeSamples(end) - timeSamples(1));
    residual = [residual(:); meanSpeed - targetSpeed];
end

function delta = StrideDifference(delta, period)
    delta = delta - period*round(delta/period);
end

function [results, flags, closed] = FollowPieces(seeds, P, allowForeSwap, speedLimit, stageName, cfg, runOptions)
    runOptions.DirectionCount = cfg.rayDirections;
    runOptions.MaxIterationsPerDirection = cfg.loopPieceSteps;
    runOptions.CoupletChangeGraceSteps = cfg.loopPieceSteps;
    results = [seeds; P, P];
    flags = strings(1, 0);
    closed = "open";
    seekClosure = isempty(speedLimit);
    if seekClosure
        signatures = OrbitSignature(results);
    end

    while true
        [piece, pieceFlag, info] = NumericalContinuation1D_Quadruped_v2( ...
            results(1:22, end-1), results(1:22, end), P, cfg.radius, cfg.solver, runOptions);
        % Replace the seed columns with those returned by the new piece.
        prefixLength = size(results, 2) - 2;
        results = [results(:, 1:prefixLength), piece];
        flags(end+1) = pieceFlag; %#ok<AGROW>
        columnCount = size(results, 2);
        speeds = info.admissibility.meanSpeed;
        meanSpeed = speeds(end);
        fprintf('%s | %d columns | mean speed %.6g | %s\n', stageName, columnCount, meanSpeed, pieceFlag);

        overLimit = columnCount > cfg.rayColumnLimit;
        if seekClosure
            signatures = [signatures(:, 1:prefixLength), OrbitSignature(piece)];
            [closureColumn, closed] = LoopClosure(results, signatures, allowForeSwap, stageName, cfg);
            if ~isempty(closureColumn)
                results = results(:, cfg.loopStartColumn:closureColumn);
                return;
            end
            if overLimit
                error('BuildC2:LoopColumnLimit', ...
                    'Stage %s ended without closing at %d columns (limit %d) and mean speed %.6g.', ...
                    stageName, columnCount, cfg.rayColumnLimit, meanSpeed);
            end
            if pieceFlag ~= cfg.iterationLimitFlag
                return;
            end
        else
            cutoff = find(isfinite(speeds) & speeds > speedLimit & ~info.admissibility.retract, 1);
            if ~isempty(cutoff) && prefixLength + cutoff <= cfg.rayColumnLimit
                % Earlier pieces did not reach a non-retracting column above the limit.
                results = results(:, 1:prefixLength+cutoff);
                return;
            end
            if overLimit || pieceFlag ~= cfg.iterationLimitFlag
                error('BuildC2:SlowBranchLimit', ...
                    ['Stage %s stopped at %d columns (limit %d) and last mean speed %.6g ' ...
                    '(target above %.6g without retraction). The continuation flag was %s'], ...
                    stageName, columnCount, cfg.rayColumnLimit, meanSpeed, speedLimit, pieceFlag);
            end
        end
    end
end

function [closureColumn, closed] = LoopClosure(results, signatures, allowForeSwap, stageName, cfg)
    closureColumn = [];
    closed = "open";
    startColumn = cfg.loopStartColumn;
    candidates = startColumn + cfg.loopMinimumColumn + 1:size(signatures, 2)-1;
    if isempty(candidates)
        return;
    end

    targets = signatures(:, startColumn);
    closureTypes = "itself";
    if allowForeSwap
        targets(:, 2) = OrbitSignature(ExchangeForeLegs(results(:, startColumn)));
        closureTypes(2) = "fore swap";
    end
    if any(~isfinite(targets), 'all')
        error('BuildC2:LoopSignature', ...
            '%s could not compute the orbit signature at loop start column %d.', stageName, startColumn);
    end

    for j = 1:numel(closureTypes)
        distances = vecnorm(signatures - targets(:, j), 2, 1);
        localMinimum = distances(candidates) < distances(candidates-1) & ...
            distances(candidates) < distances(candidates+1) & distances(candidates) < cfg.loopDistance;
        candidate = candidates(find(localMinimum, 1));
        if ~isempty(candidate) && (isempty(closureColumn) || candidate < closureColumn)
            closureColumn = candidate;
            closed = closureTypes(j);
        end
    end
end
