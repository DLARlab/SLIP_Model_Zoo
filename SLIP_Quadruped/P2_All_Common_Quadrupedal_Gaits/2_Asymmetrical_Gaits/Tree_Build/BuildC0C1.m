function BuildC0C1(setName, stage)
%BUILDC0C1 Build the gaits in place and the first continuum at one parameter set.
%   BuildC0C1(SETNAME) or BuildC0C1(SETNAME, 'all') runs all stages in order.
%   BuildC0C1(SETNAME, STAGE) runs one stage. STAGE is 'PIP', 'BIP', 'PK1',
%   'BOUND', 'FG', 'HG', 'FE', 'HE', 'GALLOP', 'edges', or 'daughters-'
%   followed by PIP, PK, BG, BE, FG, HG, FE, HE, GG or GE.
%   Branch stages keep existing outputs. Daughter stages reuse Floquet and
%   ray records, and 'edges' rematches the rays against all stored branches.
%
%   See also TreeParameterSet, CheckC0C1, BranchDaughters_Quadruped_v2.

    params = TreeParameterSet(setName);
    if nargin < 2
        stage = 'all';
    end
    stage = string(stage);
    stages = ["PIP", "BIP", "PK1", "BOUND", ...
        "daughters-PIP", "daughters-PK", "daughters-BG", "daughters-BE", ...
        "FG", "HG", "FE", "HE", "daughters-FG", "daughters-HG", ...
        "daughters-FE", "daughters-HE", "GALLOP", "daughters-GG", ...
        "daughters-GE", "edges"];
    if ~isscalar(stage) || ~any(stage == [stages, "all"])
        error('BuildC0C1:UnknownStage', 'Stage must be one of %s, or all.', ...
            strjoin(stages, ', '));
    end
    if stage ~= "all"
        stages = stage;
    end

    cfg = BuildSettings(params);
    folders = struct('C0', fullfile(params.folder, 'C0'), ...
        'C1', fullfile(params.folder, 'C1'));
    EnsureFolder(folders.C0);
    EnsureFolder(folders.C1);
    for stageName = stages
        RunStage(stageName, params, cfg);
    end
end

function cfg = BuildSettings(params)
    cfg = TreeBuildSettings(params);
    cfg.bipRadius = 0.01;
    cfg.bipEnergyStep = 1e-3;
    cfg.pipHeightOffsets = 0.002 + (0:162)*0.004;
    cfg.pipPolishTolerance = 1e-6;
    cfg.pkSeedSpeed = 1;
    cfg.edgeParents = cfg.edgeParentsC0C1;
    cfg.halfBounds.C1_FG = struct('parent', "C1_BG", 'symmetry', 'sB+ sF-', ...
        'junction', 'D', 'splitMeasure', "foreSplit");
    cfg.halfBounds.C1_HG = struct('parent', "C1_BG", 'symmetry', 'sB- sF+', ...
        'junction', 'B', 'splitMeasure', "hindSplit");
    cfg.halfBounds.C1_FE = struct('parent', "C1_BE", 'symmetry', 'sB+ sF-', ...
        'junction', 'E', 'splitMeasure', "foreSplit");
    cfg.halfBounds.C1_HE = struct('parent', "C1_BE", 'symmetry', 'sB- sF+', ...
        'junction', 'C', 'splitMeasure', "hindSplit");
end

function RunStage(stageName, params, cfg)
    started = tic;
    if startsWith(stageName, "daughters-")
        branchId = "C1_" + extractAfter(stageName, "daughters-");
        if stageName == "daughters-PIP"
            branchId = "C0_PKIP";
        end
        branchFile = RequiredBranch(branchId, params, cfg);
        edges = FindDaughters(branchFile, branchId, params, cfg);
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

    branchIds = cfg.productsC0C1.(stageName);
    branchFiles = strings(size(branchIds));
    for j = 1:numel(branchIds)
        branchFiles(j) = FindBranch(branchIds(j), params);
        if strlength(branchFiles(j)) > 0
            fprintf('%s already exists.\n', branchFiles(j));
        end
    end
    if any(branchFiles == "")
        runOptions = cfg.runOptions;
        if stageName ~= "PIP"
            runOptions.LogFolder = tempname;
            EnsureFolder(runOptions.LogFolder);
            logFolder = runOptions.LogFolder;
            logCleanup = onCleanup(@() rmdir(logFolder, 's'));
        end
        [branches, seedDescription, radii, flags] = ...
            BuildBranches(stageName, params, cfg, runOptions);
        pending = find(branchFiles == "");
        records = cell(size(branchIds));
        for j = pending
            [branchFiles(j), records{j}] = PrepareBranch( ...
                branches{j}, branchIds(j), params, cfg);
        end
        build = struct('seed', seedDescription, 'radii', radii, 'flags', flags, ...
            'seconds', toc(started), 'created_at', datetime('now'));
        sourceFile = sprintf('Tree_Build/BuildC0C1.m, stage %s', stageName);
        for j = pending
            SaveBranch(branchFiles(j), records{j}, sourceFile, build);
        end
        clear logCleanup
    end
    PrintSummary(stageName, branchFiles, started);
end

function [branches, seedDescription, radii, flags] = ...
        BuildBranches(stageName, params, cfg, runOptions)
    P = params.P;
    switch stageName
        case "PIP"
            branches = {PronkingInPlace(P, cfg)};
            seedDescription = 'Closed-form vertical orbit at each apex height';
            radii = [];
            flags = strings(1, 0);
        case "BIP"
            candidates = LoadSeeds(params.seedFile, 'BG2_low', stageName, cfg);
            [~, seedIndex] = min(abs(ContactAdmissibility(candidates).meanSpeed));
            X1 = SolveInPlace(candidates(1:22, seedIndex), P, [], cfg);
            targetEnergy = ContactAdmissibility([X1; P]).energy + cfg.bipEnergyStep;
            X2 = SolveInPlace(X1, P, targetEnergy, cfg);
            seedDescription = sprintf('%s, BG2_low column %d, solved at zero speed', ...
                FileLeaf(params.seedFile), seedIndex);
            if params.bip.preset == "search"
                runOptions.AdmissibilityPreset = 'search';
                runOptions.RequireRetraction = false;
                runOptions.AllowNegativeSpeed = false;
                seedDescription = [seedDescription ', search preset'];
            end
            radii = cfg.bipRadius;
            [results, flags] = NumericalContinuation1D_Quadruped_v2( ...
                X1, X2, P, radii, cfg.solver, runOptions);
            energy = ContactAdmissibility(results(:, [1 end])).energy;
            if energy(1) > energy(end)
                results = fliplr(results);
            end
            branches = {results};
        case {"PK1", "BOUND"}
            if stageName == "PK1"
                variable = 'PK1';
                candidates = LoadSeeds(params.seedFile, variable, stageName, cfg);
                seedIndex = find(ContactAdmissibility(candidates).meanSpeed > cfg.pkSeedSpeed, 1);
                if isempty(seedIndex)
                    error('BuildC0C1:NoPKSeed', 'No PK1 seed exceeds mean speed %g in %s.', ...
                        cfg.pkSeedSpeed, params.seedFile);
                end
            else
                variable = 'C1_BG_crossings';
                candidates = LoadSeeds(params.seedFile, variable, stageName, cfg);
                seedIndex = ceil(size(candidates, 2)/2); % Lower middle column for an even count.
            end
            [X1, X2] = SeedPair(candidates, seedIndex, P, cfg);
            radii = cfg.radius;
            [results, flags] = NumericalContinuation1D_Quadruped_v2( ...
                X1, X2, P, radii, cfg.solver, runOptions);
            seedDescription = sprintf('%s, %s column %d', ...
                FileLeaf(params.seedFile), variable, seedIndex);
            if stageName == "PK1"
                speeds = ContactAdmissibility(results).meanSpeed;
                results = results(:, speeds >= cfg.minimumSpeed);
                speeds = speeds(speeds >= cfg.minimumSpeed);
                if ~isempty(speeds) && speeds(1) > speeds(end)
                    results = fliplr(results);
                end
                [results, repairCount] = RepairPronkColumns(results, P, stageName, cfg);
                if repairCount > 0
                    seedDescription = sprintf('%s, %d columns repaired', seedDescription, repairCount);
                end
                branches = {results};
            else
                [cutColumn, gatherFirst] = GapCrossing(results, stageName, cfg);
                leftPart = fliplr(results(:, 1:cutColumn));
                rightPart = results(:, cutColumn+1:end);
                if gatherFirst
                    branches = {leftPart, rightPart};
                else
                    branches = {rightPart, leftPart};
                end
            end
        otherwise
            if stageName == "GALLOP"
                parent = "C1_FG";
                symmetry = '';
                junction = 'F';
                measures = ["hindSplit", "foreSplit"];
            else
                branchId = cfg.productsC0C1.(stageName);
                halfBound = cfg.halfBounds.(branchId);
                parent = halfBound.parent;
                symmetry = halfBound.symmetry;
                junction = halfBound.junction;
                measures = ["gap", halfBound.splitMeasure];
            end
            parentFile = RequiredBranch(parent, params, cfg);
            [rayResults, rayFile] = FindRay(parentFile, parent, symmetry, ...
                params.junctions.(junction), cfg);
            [results, flags, closing, seedIndex] = ...
                FollowRay(rayResults, measures, P, stageName, cfg, runOptions);
            if stageName == "GALLOP"
                if ~isequal(closing, "foreSplit")
                    error('BuildC0C1:WrongGallopEnd', ...
                        'GALLOP must end at a fore split crossing; found %s.', strjoin(closing, ', '));
                end
                [cutColumn, gatherFirst] = GapCrossing(results, stageName, cfg);
                if ~gatherFirst
                    error('BuildC0C1:WrongGallopOrder', ...
                        'GALLOP must go from gathered at F to extended at G.');
                end
                branches = {results(:, 1:cutColumn), results(:, cutColumn+1:end)};
            else
                branches = {results};
            end
            continuum = extractBefore(parent, "_");
            seedDescription = sprintf('%s/_Rays/%s, column %d of the ray from %s at %s', ...
                continuum, FileLeaf(rayFile), seedIndex, FileLeaf(parentFile), junction);
            radii = repmat(cfg.radius, size(flags));
    end
end

function [results, repairCount] = RepairPronkColumns(results, P, stageName, cfg)
    repairCount = 0;
    for j = 1:size(results, 2)
        original = results(1:22, j);
        residual = Quadrupedal_ZeroFun_v2(original, P, 'skipSolve');
        residualBefore = norm(residual(:), inf);
        if ~(residualBefore > cfg.residualTolerance)
            continue;
        end

        [solved, info] = SolvePeriodicOrbit_Quadruped_v2(ProjectPronk(original), P, cfg.solver);
        residual = Quadrupedal_ZeroFun_v2(solved, P, 'skipSolve');
        residualAfter = norm(residual(:), inf);
        distance = norm(solved - original);
        if ~info.accepted || isempty(residual) || ...
                ~(residualAfter <= cfg.residualTolerance && distance <= cfg.repairDistanceLimit)
            error('BuildC0C1:PKRepairFailed', ...
                '%s column %d repair failed (residual %.3g to %.3g, distance moved %.3g).', ...
                stageName, j, residualBefore, residualAfter, distance);
        end

        results(1:22, j) = solved;
        repairCount = repairCount + 1;
        meanSpeed = ContactAdmissibility(results(:, j)).meanSpeed;
        fprintf('%s | repaired column %d | mean speed %.6g | residual %.3g to %.3g | distance moved %.3g\n', ...
            stageName, j, meanSpeed, residualBefore, residualAfter, distance);
    end
end

function guess = ProjectPronk(guess)
    guess(4:5) = 0;
    guess(6:2:12) = mean(guess(6:2:12));
    guess(7:2:13) = mean(guess(7:2:13));
    guess(14:2:20) = mean(guess(14:2:20));
    guess(15:2:21) = mean(guess(15:2:21));
end

function results = PronkingInPlace(P, cfg)
    legLength = P(4);
    heights = legLength + cfg.pipHeightOffsets;
    stiffness = 4*P(1);
    frequency = sqrt(stiffness);
    results = zeros(29, numel(heights));
    for j = 1:numel(heights)
        fallSpeed = sqrt(2*(heights(j) - legLength));
        stanceTime = 2*(pi - atan2(fallSpeed/frequency, 1/stiffness))/frequency;
        guess = zeros(22, 1);
        guess(2) = heights(j);
        guess(14:2:20) = fallSpeed;
        guess(15:2:21) = fallSpeed + stanceTime;
        guess(22) = 2*fallSpeed + stanceTime;
        [solved, info] = SolvePeriodicOrbit_Quadruped_v2(guess, P, cfg.solver);
        if ~info.accepted || ~(norm(solved - guess) < cfg.pipPolishTolerance)
            error('BuildC0C1:PIPPolishFailed', 'PIP polish failed at apex height %.9g.', heights(j));
        end
        results(:, j) = [solved; P];
    end
end
