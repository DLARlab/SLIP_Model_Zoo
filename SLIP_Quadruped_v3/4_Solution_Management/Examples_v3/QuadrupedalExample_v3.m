function [orbit, report, framework] = QuadrupedalExample_v3(options)
%QUADRUPEDALEXAMPLE_V3 Refine a retained native seed as a v3 full cycle.
%   [ORBIT,REPORT,FRAMEWORK] = QuadrupedalExample_v3() reads one native
%   C1 PK branch point, discovers all contact events, closes a full
%   per-leg touchdown/liftoff cycle, and admits refinement through the shared
%   fixed-energy physical-chart service. The legacy 13-coordinate diagnostic
%   interface remains available. Explicit numeric legacy files are supported;
%   legacy event times and gait labels are never inputs.

    if nargin < 1 || isempty(options)
        options = struct();
    end
    defaults = struct( ...
        'FixtureFile', 'C1_PK_10_20_2.mat', ...
        'FixtureColumn', 1, ...
        'LegacyParameterPolicy', 'v2-exact', ...
        'InitialUnknownPerturbation', [], ...
        'Refine', true, ...
        'ComputeStability', false, ...
        'MaxReturnTime', 5, ...
        'MaxSectionCrossings', 8, ...
        'MaxCycleEvents', 128, ...
        'ArmTolerance', 1e-7, ...
        'SectionModeTolerance', 1e-7, ...
        'ResidualTolerance', 1e-7, ...
        'ReturnPolicy', [], ...
        'RunContext', [], ...
        'MaxWallSeconds', 240, ...
        'Energy', [], ...
        'Symmetry', 'none', ...
        'Integration', struct(), ...
        'ReplayIntegration', struct(), ...
        'SolverOptions', struct(), ...
        'StabilityOptions', struct());
    options = mergeOptions(defaults, options);

    v3Root = V3Root_v3(mfilename('fullpath'));
    originalPath = path;
    restorePath = onCleanup(@() path(originalPath)); %#ok<NASGU>
    addV3Paths(v3Root);
    fixturePath = resolveFixture(v3Root, options.FixtureFile);
    data = load(V3Path_v3(fixturePath));
    schema = QuadrupedSchema_v3.shared();
    if ~isscalar(options.FixtureColumn) || ~isfinite(options.FixtureColumn) || ...
            options.FixtureColumn ~= fix(options.FixtureColumn) || options.FixtureColumn < 1
        error('QuadrupedalExample_v3:FixtureColumn', ...
            'FixtureColumn must be a positive integer.');
    end
    if isfield(data, 'solutions') && iscell(data.solutions)
        if options.FixtureColumn > numel(data.solutions)
            error('QuadrupedalExample_v3:FixtureColumn', ...
                'FixtureColumn is outside the stored branch.');
        end
        source = data.solutions{options.FixtureColumn};
        if ~isa(source, 'HybridOrbit_v3') && ...
                ~(isstruct(source) && isscalar(source) && ...
                  all(isfield(source, {'initial_state','initial_mode','parameter'})))
            error('QuadrupedalExample_v3:FixtureFormat', ...
                'A native solutions entry must contain state, mode and parameters.');
        end
        state = schema.validateState(source.initial_state);
        convertedSeed = state(schema.DefaultUnknownIndices);
        parameter = schema.validateParameter(source.parameter);
        initialMode = schema.validateMode(source.initial_mode);
        conversionReport = struct('source_format', 'native_v3', 'conversion_performed', false);
    elseif isfield(data, 'results') && isnumeric(data.results)
        if size(data.results, 1) < 29 || options.FixtureColumn > size(data.results, 2)
            error('QuadrupedalExample_v3:FixtureColumn', ...
                'The legacy fixture needs at least 29 rows and the selected column.');
        end
        legacy = data.results(:, options.FixtureColumn);
        convertedSeed = LegacyStateAdapter_v3.toV3Unknown(legacy(1:13));
        [parameter, conversionReport] = LegacyParameterAdapter_v3.toV3( ...
            legacy(23:29), options.LegacyParameterPolicy);
        initialMode = LegacyModeAdapter_v3.toV3(false(schema.Leg.Count, 1));
    else
        error('QuadrupedalExample_v3:FixtureFormat', ...
            'The fixture must contain native solutions or a numeric legacy results array.');
    end
    perturbation = options.InitialUnknownPerturbation;
    if isempty(perturbation)
        perturbation = zeros(size(convertedSeed));
    elseif isscalar(perturbation)
        perturbation = repmat(double(perturbation), size(convertedSeed));
    else
        perturbation = double(perturbation(:));
    end
    if numel(perturbation) ~= numel(convertedSeed) || ...
            any(~isfinite(perturbation))
        error('QuadrupedalExample_v3:InitialUnknownPerturbation', ...
            'InitialUnknownPerturbation must be finite and have 13 entries.');
    end
    uSeed = convertedSeed + perturbation;

    system = Quadrupedal_Dynamics_v3();
    simulator = HybridSimulator_v3(options.Integration);
    section = PoincareSection_v3.apex(schema.State.dy, struct( ...
        'ValueTolerance', 1e-9, 'DerivativeTolerance', 1e-10));
    policyOptions = struct( ...
        'LegCount', schema.Leg.Count, ...
        'LegNames', {schema.Leg.Names});
    returnPolicy = EventCycleReturnPolicy_v3(policyOptions);
    if ~isempty(options.ReturnPolicy)
        assert(isa(options.ReturnPolicy,'ReturnPolicyBase_v3')&&isscalar(options.ReturnPolicy), ...
            'QuadrupedalExample_v3:ReturnPolicy','Supply a complete declared return-policy object.');
        returnPolicy=options.ReturnPolicy;
    end
    owner=options.RunContext;
    declaredOwner=memberOr(options.SolverOptions,'RunContext',[]);
    if isempty(owner),owner=declaredOwner;
    elseif ~isempty(declaredOwner)
        assert(owner==declaredOwner,'QuadrupedalExample_v3:RunContextConflict','Supplied owners differ.');
    end
    if ~isempty(owner),assert(isa(owner,'NumericalRunContext_v3')&&isscalar(owner));owner.check();before=owner.snapshot();end
    modeResolver = SectionModeResolver_v3(struct( ...
        'SectionModeTolerance', options.SectionModeTolerance));
    map = PoincareMap_v3(system, section, simulator, returnPolicy, struct( ...
        'ModeResolver', modeResolver, ...
        'MaxReturnTime', options.MaxReturnTime, ...
        'MaxSectionCrossings', options.MaxSectionCrossings, ...
        'MaxCycleEvents', options.MaxCycleEvents, ...
        'ArmTolerance', options.ArmTolerance,'RunContext',owner));
    problem = PeriodicOrbitResidual_v3( ...
        map, zeros(schema.State.Dimension, 1));

    solveInfo = struct('used', false, 'converged', false, ...
        'mapEvaluationCount', 0, 'functionEvaluationCount', 0, ...
        'cacheHitCount', 0, 'candidateModes', {{initialMode}});
    shared=struct();
    if options.Refine
        rawSeed=problem.fullState(uSeed);seedState=section.project(rawSeed,parameter);
        occurrence=1;if isa(returnPolicy,'BLMarkedApexReturnPolicy_v3'),occurrence=returnPolicy.BLTouchdownsPerReturn;end
        seed=struct('state',seedState,'mode',initialMode,'parameter',parameter, ...
            'return_policy',returnPolicy,'occurrence',occurrence, ...
            'provenance',struct('origin','QuadrupedalExample_v3','fixture',fixturePath, ...
            'fixture_column',options.FixtureColumn,'legacy_unknown_guess',uSeed));
        solverOptions=options.SolverOptions;
        solverOptions.ResidualAcceptanceTolerance=min(memberOr(solverOptions,'ResidualAcceptanceTolerance',1e-10),1e-10);
        solverOptions.FunctionTolerance=min(memberOr(solverOptions,'FunctionTolerance',1e-11),1e-11);
        solverOptions.StepTolerance=memberOr(solverOptions,'StepTolerance',1e-13);
        service=struct('Energy',options.Energy,'Symmetry',options.Symmetry, ...
            'Integration',options.Integration,'ReplayIntegration',options.ReplayIntegration, ...
            'RunContext',owner,'MaxWallSeconds',options.MaxWallSeconds,'SolverOptions',solverOptions, ...
            'MaxReturnTime',options.MaxReturnTime,'MaxSectionCrossings',options.MaxSectionCrossings, ...
            'MaxCycleEvents',options.MaxCycleEvents, ...
            'Acceptance',struct('FullClosureTolerance',min(1e-8,options.ResidualTolerance)));
        [orbit,shared]=PeriodicSolutionSolver_v3(seed,service);
        solveInfo=shared.solver;solveInfo.used=true;
        if ~shared.accepted
            error('QuadrupedalExample_v3:RootDidNotConverge', ...
                'Shared periodic admission failed (%s); no independently admitted orbit is returned.',shared.status);
        end
        assert(numel(fieldnames(shared.acceptance_gates))==9&&all(structfun(@logical,shared.acceptance_gates)));
        rootCoordinates=orbit.initial_state(schema.DefaultUnknownIndices);
        acceptedMode=orbit.initial_mode;details=solveInfo.evaluationInfo;
        seedDetails=shared.initial_evaluation;
        seedDetails.raw_state=rawSeed;seedDetails.phase_residual=section.value(rawSeed,parameter);
        seedResidual=[seedDetails.periodic_residual(:);seedDetails.phase_residual];
        residual=[details.periodic_residual(:);details.phase_residual(:)];
    else
        rootCoordinates = uSeed;
        acceptedMode = initialMode;
        [residual,details]=problem.evaluateWithInfo(rootCoordinates,parameter,acceptedMode);
        seedResidual=residual;seedDetails=details;
        orbit = problem.createOrbit( ...
            rootCoordinates, parameter, acceptedMode, details);
    end

    report = struct();
    report.fixture_path = fixturePath;
    report.fixture_column = options.FixtureColumn;
    report.legacy_parameter_conversion = conversionReport;
    report.converted_seed = convertedSeed;
    report.initial_guess = uSeed;
    report.initial_unknown_perturbation = perturbation;
    report.schema_metadata = schema.metadata();
    report.seed_residual = seedResidual;
    report.seed_residual_norm = norm(seedResidual, inf);
    report.residual = residual;
    report.residual_norm = norm(residual, inf);
    report.converged=logical(options.Refine&&shared.accepted);
    report.recovered=report.converged;
    report.accepted=report.converged;report.independently_admitted=report.converged;
    report.diagnostic_only=~options.Refine;
    report.diagnostic_closure_passed=report.residual_norm<=options.ResidualTolerance&&details.discrete_closed&&details.map_info.cycle_complete;
    report.periodic_solution_report=shared;
    report.acceptance_gates=memberOr(shared,'acceptance_gates',struct());
    report.status='diagnostic-replay-no-independent-admission';
    report.admission_scope='13-coordinate replay diagnostics only; no root solve or nine-gate admission performed.';
    if options.Refine
        report.status=shared.status;
        report.admission_scope='Shared PeriodicSolutionSolver fixed-energy physical-chart admission; 13-coordinate fields are compatibility diagnostics.';
    end
    report.period = orbit.period;
    report.return_multiplicity = details.map_info.return_multiplicity;
    report.event_sequence = details.map_info.event_sequence;
    report.event_times = details.map_info.event_times;
    report.event_history = details.map_info.event_history;
    report.mode_sequence = details.map_info.mode_sequence;
    report.initial_mode = details.map_info.initial_mode;
    report.final_mode = details.map_info.final_mode;
    report.event_counts_per_leg = ...
        details.map_info.event_counts_per_leg;
    report.section_relative_event_signature = ...
        details.map_info.section_relative_event_signature;
    report.cyclic_event_signature = ...
        details.map_info.cyclic_event_signature;
    report.cycle_completion_diagnostics = ...
        details.map_info.cycle_completion_diagnostics;
    report.stride_displacement = ...
        details.map_info.stride_displacement(schema.State.x);
    report.map_evaluations = memberOr( ...
        solveInfo, 'mapEvaluationCount', double(~options.Refine));
    report.function_evaluations = memberOr( ...
        solveInfo, 'functionEvaluationCount', double(~options.Refine));
    report.cache_hits = memberOr(solveInfo, 'cacheHitCount', 0);
    report.modes_attempted = numel(memberOr( ...
        solveInfo, 'candidateModes', {acceptedMode}));
    report.mode_resolution = memberOr( ...
        solveInfo, 'modeResolution', struct());
    report.solve_info = solveInfo;
    report.seed_details = seedDetails;

    if options.ComputeStability
        analyzer = FloquetAnalysis_v3();
        stability = analyzer.analyze(map, orbit.initial_state, ...
            orbit.initial_mode, parameter, options.StabilityOptions);
        orbit.setFloquetResult(stability);
        report.stability = stability;
    else
        report.stability = struct();
    end
    if ~isempty(owner)
        report.run_context=owner.snapshot();
        report.invocation_actual_map_entries=report.run_context.map_attempts-before.map_attempts;
    end

    framework = struct('schema', schema, 'system', system, ...
        'simulator', simulator, 'section', section, ...
        'returnPolicy', returnPolicy, 'modeResolver', modeResolver, ...
        'map', map, 'residual', problem);
end

function fixturePath = resolveFixture(v3Root, fixtureFile)
    fixtureFile = char(fixtureFile);
    if isfile(V3Path_v3(fixtureFile))
        fixturePath = V3Path_v3(fixtureFile);
        return
    end
    fixturePath = V3Path_v3(fullfile(v3Root, 'P1_Single_Flight_Phase_Continua', fixtureFile));
    if ~isfile(fixturePath)
        error('QuadrupedalExample_v3:FixtureMissing', ...
            'Cannot find solution dataset "%s". Supply its full path for a legacy file.', fixtureFile);
    end
end

function addV3Paths(v3Root)
    folders = {'Schema_v3', 'Adapters_v3', 'Dynamics_v3', ...
        'Simulation_v3', 'Orbit_v3', 'Numerics_v3', ...
        'Stability_v3', 'Graphics_v3'};
    for i = 1:numel(folders)
        V3LegacyAddPath_v3(fullfile(v3Root, folders{i}));
    end
end

function value = memberOr(source, name, fallback)
    value = fallback;
    if isstruct(source) && isfield(source, name)
        value = source.(name);
    end
end

function result = mergeOptions(defaults, overrides)
    if ~isstruct(overrides) || ~isscalar(overrides)
        error('QuadrupedalExample_v3:Options', ...
            'Options must be a scalar structure.');
    end
    result = defaults;
    names = fieldnames(overrides);
    for i = 1:numel(names)
        if ~isfield(defaults, names{i})
            error('QuadrupedalExample_v3:UnknownOption', ...
                'Unknown option "%s".', names{i});
        end
        result.(names{i}) = overrides.(names{i});
    end
end
