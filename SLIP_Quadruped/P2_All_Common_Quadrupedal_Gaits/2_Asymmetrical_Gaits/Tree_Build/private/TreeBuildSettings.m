function cfg = TreeBuildSettings(params)
%TREEBUILDSETTINGS Shared build, solver, continuation and daughter settings.

    cfg.buildName = 'BuildC0C1';
    cfg.solver = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    cfg.runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 2, ...
        'MaxIterationsPerDirection', 900, 'ResetFigureOnStart', false, ...
        'ClearCommandWindow', false, 'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false, 'LogFolder', '');
    cfg.radius = 0.05;
    cfg.minimumSpeed = -1e-6;
    cfg.rayDirections = 1;
    cfg.raySeedColumn = 20;
    cfg.rayPieceSteps = 60;
    cfg.rayColumnLimit = 2500;
    cfg.iterationLimitFlag = "Maximum iteration count reached.";
    cfg.pushBoundaryFlag = "Algorithm stopped: a stance leg pulls on the ground (AllowTension off).";
    cfg.heightLimitFlag = "Algorithm stopped: Torso height smaller than 30% of leg length.";
    cfg.residualTolerance = 1e-9;
    % Fix the position along the branch for Newton repair. Damped solver
    % steps stall where a singular value is about 1e-5.
    cfg.repairSteps = 8;
    cfg.repairJacobianStep = 1e-6;
    cfg.repairTarget = 1e-12;
    cfg.repairDistanceLimit = 1e-3;
    cfg.crossingNoise = 1e-7;
    cfg.crossingAngle = 0.2;
    cfg.returnLevel = 1e-3; % The measure magnitude must exceed this before a return.
    cfg.returnDistance = 0.02; % Maximum distance to the parent in rows 1:13.
    cfg.raySpeedTolerance = 0.2;

    cfg.loopPieceSteps = 120;
    cfg.loopStartColumn = 11; % Run past the seed junction before starting the stored loop.
    cfg.loopMinimumColumn = 50;
    cfg.loopDistance = 0.1;
    cfg.loopSeedSpeedStep = 0.02;
    cfg.loopPairTolerance = 1e-6;
    cfg.slowSpeedLimit = 4.5;

    cfg.productsC0C1 = struct('PIP', "C0_PKIP", 'BIP', "C0_BIP", 'PK1', "C1_PK", ...
        'BOUND', ["C1_BG", "C1_BE"], 'FG', "C1_FG", 'HG', "C1_HG", 'FE', "C1_FE", ...
        'HE', "C1_HE", 'GALLOP', ["C1_GG", "C1_GE"]);
    cfg.productsC2 = struct('BG2', "C2_BG", 'FG2_H', "C2_FG_H", ...
        'GG2', "C2_GG", 'FG2_L', "C2_FG_L", 'BG2_H', "C2_BG_H", ...
        'GG2_H', "C2_GG_H", 'FG2_S', "C2_FG_S", 'HG2_S', "C2_HG_S", 'GE2', "C2_GE", ...
        'FG3', "C2_FG");
    hg2Ids = [params.c2.HG2_lowId, params.c2.HG2_highId];
    if hg2Ids(1) == hg2Ids(2)
        hg2Ids = hg2Ids(1);
        cfg.hg2Stages = "HG2";
    else
        cfg.hg2Stages = ["HG2_L", "HG2_H"];
    end
    cfg.separateParents = reshape(string({params.separate.id}), 1, []);
    cfg.retractingParents = cfg.separateParents;
    if numel(hg2Ids) == 2
        cfg.retractingParents = [cfg.retractingParents, hg2Ids];
    end
    if ~isempty(params.c2.FG2_L_retractionSpeeds)
        cfg.retractingParents(end+1) = cfg.productsC2.FG2_L;
    end

    % Each row names the parent, the suffix of its daughter stage and its options.
    c1Options = struct('SpeedRange', [0 9], 'RequireRetraction', false);
    c1BGOptions = c1Options;
    % Include the C2 half-bound junction on C1 BG.
    c1BGOptions.SpeedRange(2) = max(c1Options.SpeedRange(2), ...
        params.c2.HG2_end + cfg.raySpeedTolerance);
    c1PKOptions = c1Options;
    % The half-bounds at A leave between the joint symmetry directions.
    c1PKOptions.SwapPlaneTrials = 24;
    noRetraction = struct('RequireRetraction', false);
    wideRadius = struct('Radius', 0.05, 'RequireRetraction', false);
    hg2Rows = cell(numel(hg2Ids), 3);
    for j = 1:numel(hg2Ids)
        cfg.productsC2.(cfg.hg2Stages(j)) = hg2Ids(j);
        hg2Rows(j, :) = {hg2Ids(j), cfg.hg2Stages(j), noRetraction};
    end
    daughterTable = {
        "C0_PKIP", "PIP",   wideRadius;
        "C0_BIP",  "BIP",   struct('Radius', 0.02, 'RequireRetraction', false);
        "C1_PK",   "PK",    c1PKOptions;
        "C1_BG",   "BG",    c1BGOptions;
        "C1_BE",   "BE",    c1Options;
        "C1_FG",   "FG",    c1Options;
        "C1_HG",   "HG",    c1Options;
        "C1_FE",   "FE",    c1Options;
        "C1_HE",   "HE",    c1Options;
        "C1_GG",   "GG",    c1Options;
        "C1_GE",   "GE",    c1Options;
        "C2_BG",   "BG2",   wideRadius;
        "C2_BG_H", "BG2_H", wideRadius};
    daughterTable = [daughterTable; hg2Rows; {
        "C2_FG_H", "FG2_H", noRetraction;
        "C2_FG_L", "FG2_L", noRetraction;
        "C2_GG",   "GG2",   noRetraction}];
    if ~isfinite(params.c2.BG2_H)
        daughterTable([daughterTable{:, 1}] == "C2_BG_H", :) = [];
    end
    if params.c2.FG2_L_parent ~= "C2_FG_L"
        daughterTable([daughterTable{:, 1}] == "C2_FG_L", :) = [];
    end
    cfg.allEdgeParents = [daughterTable{:, 1}];
    c0c1 = cfg.allEdgeParents == "C0_PKIP" | startsWith(cfg.allEdgeParents, "C1_");
    cfg.edgeParentsC0C1 = cfg.allEdgeParents(c0c1);
    cfg.edgeParentsC2 = cfg.allEdgeParents(~c0c1);
    % BuildC2 appends these parents when the set has their branches.
    additionalRows = {
        cfg.productsC2.FG2_S, "FG2_S", noRetraction;
        cfg.productsC2.HG2_S, "HG2_S", noRetraction;
        cfg.productsC2.GG2_H, "GG2_H", noRetraction;
        cfg.productsC2.GE2,   "GE2",   noRetraction};
    additionalParents = [additionalRows{:, 1}];
    available = ismember(additionalParents, cfg.separateParents);
    available(additionalParents == cfg.productsC2.GG2_H) = isfinite(params.c2.GG2_H);
    cfg.additionalEdgeParentsC2 = additionalParents(available);
    daughterTable = [daughterTable; additionalRows];
    for j = 1:size(daughterTable, 1)
        branchId = daughterTable{j, 1};
        cfg.daughterStages.(branchId) = "daughters-" + daughterTable{j, 2};
        cfg.daughterOptions.(branchId) = daughterTable{j, 3};
    end
    cfg.highBoundWindow = 12;
end
