function report=PerturbedContinuationRecoveryRegression_v3()
%PERTURBEDCONTINUATIONRECOVERYREGRESSION_V3 Bounded acquisition after refusal.
% A finite valid-sided correction matrix is explicitly uncertified. Only
% fresh shared physical admission accepts the final corrected orbit.
    root=fileparts(fileparts(mfilename('fullpath')));
    file=fullfile(root,'Tests_v3','Evidence','PhysicalContinuationEntryRegression_20261106.mat');
    loaded=load(file);report=loaded.report;
    source=load(report.source);orbit=source.solutions{1}.orbit;
    x=orbit.initial_state;q=orbit.initial_mode;p=orbit.parameter;
    context=NumericalRunContext_v3('perturbed-B-public-entry-recovery-20261106',240);
    map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
        HybridSimulator_v3(struct('MaxStep',.001,'RelTol',1e-10,'AbsTol',1e-12)), ...
        BLMarkedApexReturnPolicy_v3(),struct('RunContext',context));
    base=PeriodicOrbitResidual_v3(map,x);
    family=EnergyFamilyResidual_v3(base,x,q,p,struct('Symmetry','left-right'));
    u=family.packState(x);E=QuadrupedEnergy_v3.evaluate(x,q,p);guess=u;
    guess(family.CoordinateIndices==2)=guess(family.CoordinateIndices==2)+1e-4;
    solver=RootSolver_v3(struct('Algorithm','newton','UseBroyden',true, ...
        'MaxWallSeconds',235,'MaxIterations',30,'MaxFunctionEvaluations',1000, ...
        'OptimalityTolerance',1e-14,'FunctionTolerance',1e-11, ...
        'ResidualAcceptanceTolerance',1e-10, ...
        'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
    engine=NumericalContinuation1D_v3(struct('ActiveParameterIndex',11,'RootSolver',solver, ...
        'ServiceOptions',struct('TraceFailure',false,'RunContext',context)));
    branch=engine.run(family,guess,[p;E],q,E);
    passed=branch.count==1&&branch.independently_admitted;
    summary=struct('passed',passed,'initial_scaled_norm',Inf,'final_scaled_norm',Inf, ...
        'full_closure',Inf,'classical_derivative_certified',false, ...
        'reason_for_successor','Strict hybrid derivative refused a finite Jacobian at the perturbed trial; bounded finite differences used for correction acquisition only.');
    if passed
        acceptance=branch.points(1).solverInfo.periodic_solution_report;
        summary.initial_scaled_norm=acceptance.initial_scaled_norm;
        summary.final_scaled_norm=acceptance.final_scaled_norm;summary.full_closure=acceptance.full_closure;
        passed=summary.initial_scaled_norm>1e-6&&summary.final_scaled_norm<summary.initial_scaled_norm/1000&& ...
            all(structfun(@logical,acceptance.acceptance_gates));
        summary.passed=passed;
    else
        summary.primary_failure=branch.failures(1).solverInfo.periodic_solution_report.primary_failure;
    end
    report.perturbed_recovery_branch=branch;
    report.perturbed_recovery=summary;report.perturbed_initial_attempt_passed=false;
    report.passed=passed;report.shared_recovery_context=context.snapshot();
    report=CompactContinuationEvidence_v3(report);
    temporary=[file,'.tmp.mat'];save(temporary,'report','-v7.3');movefile(temporary,file,'f');
    fprintf('PERTURBED_CONTINUATION_RECOVERY %s\n',jsonencode(summary));
    assert(passed,'PerturbedContinuationRecoveryRegression_v3:Failed', ...
        'Bounded acquisition did not produce a freshly admitted correction; failed-progress evidence retained.');
end
