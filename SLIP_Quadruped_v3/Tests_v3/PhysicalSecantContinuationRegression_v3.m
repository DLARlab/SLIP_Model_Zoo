function report=PhysicalSecantContinuationRegression_v3(firstFile,secondFile)
%PHYSICALSECANTCONTINUATIONREGRESSION_V3 Two admitted B points seed one step.
% This tests numerical prediction/correction/admission, not attachment or
% physical regularity of a secant direction.
    first=load(firstFile,'orbit','report');second=load(secondFile,'orbit','report');
    assert(first.report.accepted&&second.report.accepted);
    a=first.orbit;b=second.orbit;
    assert(isequal(a.parameter,b.parameter)&&isequal(a.initial_mode,b.initial_mode));
    [policy,policyEvidence]=RecordedReturnPolicy_v3(second.report);
    if ~policyEvidence.complete
        % Known serialization-summary parser defect: use the complete
        % configured object itself for this experiment, without guessing a
        % policy name or settings. The pure restoration regression remains.
        declared=second.report.correction_return_policy;
        expected={'Name';'BLTouchdownsPerReturn';'RequireModeClosure';'LookaheadMaxTime';'LookaheadMaxEvents';'TimeTolerance'};
        assert(isa(declared,'BLMarkedApexReturnPolicy_v3')&&isscalar(declared));
        assert(isequal(sort(properties(declared)),sort(expected)));
        policy=declared;settings=struct();
        for k=1:numel(expected),settings.(expected{k})=declared.(expected{k});end
        policyEvidence=struct('complete',true,'source_path','second.report.correction_return_policy', ...
            'configuration',settings,'reason','Explicit complete configured object used during frozen-core parser-defect recovery; no inferred defaults.');
    end
    context=NumericalRunContext_v3('physical-secant-continuation-regression-20261106',240);
    map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
        HybridSimulator_v3(struct('MaxStep',.001,'RelTol',1e-11,'AbsTol',1e-13)),policy, ...
        struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64));
    problem=PeriodicOrbitResidual_v3(map,b.initial_state);
    family=EnergyFamilyResidual_v3(problem,b.initial_state,b.initial_mode,b.parameter,struct('Symmetry','left-right'));
    E=QuadrupedEnergy_v3.evaluate(b.initial_state,b.initial_mode,b.parameter);
    Ea=QuadrupedEnergy_v3.evaluate(a.initial_state,a.initial_mode,a.parameter);
    u=family.packState(b.initial_state);chord=[u-family.packState(a.initial_state);E-Ea];
    scale=max(1,abs([u;E]));ds=min(5e-4,norm(chord./scale));assert(ds>0);
    solver=RootSolver_v3(struct('Algorithm','newton','UseBroyden',true,'MaxWallSeconds',230, ...
        'MaxIterations',20,'MaxFunctionEvaluations',1000,'OptimalityTolerance',1e-14, ...
        'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
    engine=PseudoArclengthContinuation_v3(struct('PredictorMode','secant','InitialTangent',chord, ...
        'ActiveParameterIndex',11,'Scale',scale,'StepSize',ds,'MaximumStepSize',ds, ...
        'MinimumStepSize',min(1e-6,ds/100),'MaxPoints',2,'MaxWallSeconds',230,'RootSolver',solver, ...
        'ServiceOptions',struct('RunContext',context,'TraceFailure',false)));
    branch=engine.run(family,u,[b.parameter;E],b.initial_mode);
    passed=branch.count==2&&branch.independently_admitted;
    if passed
        for k=1:branch.count
            ti=branch.points(k).tangentInfo;
            passed=passed&&ti.use_for_predictor&&~ti.reliable&&~ti.derivative_certificate_claimed;
        end
        passed=passed&&branch.points(2).solverInfo.adjacency.passed;
    end
    raw=struct('source',{{firstFile,secondFile}},'passed',passed,'PAL_branch',branch, ...
        'policy_restoration',policyEvidence, ...
        'scope','Admitted numerical B continuation using actual input chord; no derivative/Floquet/attachment certificate.', ...
        'shared_recovery_context',context.snapshot());
    report=CompactContinuationEvidence_v3(raw);
    root=fileparts(fileparts(mfilename('fullpath')));file=fullfile(root,'Tests_v3','Evidence','PhysicalSecantContinuationRegression_20261106.mat');
    temporary=[file,'.tmp.mat'];save(temporary,'report','-v7.3');movefile(temporary,file,'f');
    fprintf('PHYSICAL_SECANT_CONTINUATION %s\n',jsonencode(struct('passed',passed,'count',branch.count, ...
        'termination',branch.terminationReason,'actual_map_attempts',context.MapAttempts,'evidence',file)));
    assert(passed,'PhysicalSecantContinuationRegression_v3:Failed','Physical secant continuation did not complete; partial admission and failure evidence retained.');
end
