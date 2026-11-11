function report=PhysicalContinuationEntryRegression_v3()
%PHYSICALCONTINUATIONENTRYREGRESSION_V3 Fresh B control at public entry points.
% This exercises admission and preserves raw service reports. It establishes
% neither an attached daughter nor branch coverage from the diagnostic B.
    root=fileparts(fileparts(mfilename('fullpath')));
    source=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
        'Strict_Contact_Results','Validated_Generic_Principal_Points', ...
        'B_Amplitude_06505','C1_B_10_20_2.mat');
    loaded=load(source);orbit=loaded.solutions{1}.orbit;
    p=orbit.parameter;q=orbit.initial_mode;x=orbit.initial_state;
    integration=struct('MaxStep',.001,'RelTol',1e-10,'AbsTol',1e-12);
    map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
        HybridSimulator_v3(integration),BLMarkedApexReturnPolicy_v3());
    base=PeriodicOrbitResidual_v3(map,x);
    family=EnergyFamilyResidual_v3(base,x,q,p,struct('Symmetry','left-right'));
    u=family.packState(x);E=QuadrupedEnergy_v3.evaluate(x,q,p);augmented=[p;E];
    numerical=NumericalContinuation1D_v3(struct('ActiveParameterIndex',11));
    parameterBranch=numerical.run(family,u,augmented,q,E);
    assert(parameterBranch.count==1&&parameterBranch.independently_admitted);
    assert(all(structfun(@logical,parameterBranch.points(1).solverInfo.periodic_solution_report.acceptance_gates)));
    pal=PseudoArclengthContinuation_v3(struct('ActiveParameterIndex',11,'MaxPoints',1));
    palBranch=pal.run(family,u,augmented,q);
    assert(palBranch.count==1&&palBranch.independently_admitted);
    assert(all(structfun(@logical,palBranch.points(1).solverInfo.periodic_solution_report.acceptance_gates)));
    assert(~palBranch.success&&palBranch.execution_completed&&~palBranch.scientific_target_completed);
    admitted=parameterBranch.points(1).orbit;
    oldReport=parameterBranch.points(1).solverInfo.periodic_solution_report;
    [nextFamily,pivotTransition]=EnergyPivotTransition_v3(family,admitted,oldReport,3);
    pivotCoordinates=nextFamily.packState(admitted.initial_state);
    pivotBranch=pal.run(nextFamily,pivotCoordinates,augmented,q);
    assert(pivotBranch.independently_admitted&&pivotBranch.count==1);
    nextReport=pivotBranch.points(1).solverInfo.periodic_solution_report;
    assert(all(structfun(@logical,nextReport.acceptance_gates)));
    pivotTransition.fresh_admission_required=false;
    pivotTransition.independently_admitted=true;
    pivotTransition.full_closure_residual=nextReport.full_closure_residual;
    pivotTransition.full_closure=nextReport.full_closure;
    perturbed=u;perturbed(family.CoordinateIndices==2)=perturbed(family.CoordinateIndices==2)+1e-4;
    corrector=numerical;solver=corrector.RootSolver;
    solver.MaxWallSeconds=180;solver.Algorithm='newton';solver.UseBroyden=true;
    corrector.RootSolver=solver;
    perturbedBranch=corrector.run(family,perturbed,augmented,q,E);
    perturbedPassed=perturbedBranch.count==1&&perturbedBranch.independently_admitted;
    perturbedClosure=Inf;initialPerturbedNorm=Inf;
    if perturbedPassed
        corrected=perturbedBranch.points(1).solverInfo.periodic_solution_report;
        perturbedClosure=corrected.full_closure;initialPerturbedNorm=corrected.initial_scaled_norm;
        perturbedPassed=initialPerturbedNorm>1e-6&& ...
            corrected.final_scaled_norm<initialPerturbedNorm/1000&& ...
            all(structfun(@logical,corrected.acceptance_gates));
    end
    report=struct('source',source,'parameter_branch',parameterBranch, ...
        'PAL_branch',palBranch,'pivot_transition',pivotTransition, ...
        'pivot_branch',pivotBranch,'perturbed_branch',perturbedBranch, ...
        'perturbation',perturbed-u,'passed',perturbedPassed, ...
        'scope','Fresh nine-gate B control via public parameter and PAL entries; no attachment/coverage claim.');
    directory=fullfile(root,'Tests_v3','Evidence');if ~isfolder(directory),mkdir(directory);end
    destination=fullfile(directory,'PhysicalContinuationEntryRegression_20261106.mat');
    report=CompactContinuationEvidence_v3(report);
    temporary=[destination,'.tmp.mat'];save(temporary,'report','-v7.3');movefile(temporary,destination,'f');
    if ~perturbedPassed
        report=PerturbedContinuationRecoveryRegression_v3();
        perturbedPassed=report.passed;
        perturbedClosure=report.perturbed_recovery.full_closure;
        initialPerturbedNorm=report.perturbed_recovery.initial_scaled_norm;
    end
    assert(perturbedPassed,'PhysicalContinuationEntryRegression_v3:PerturbedCorrection', ...
        'Meaningful perturbed correction did not pass; full failed-progress evidence was retained.');
    fprintf('PHYSICAL_CONTINUATION_ENTRIES %s\n',jsonencode(struct('passed',true, ...
        'parameter_full_closure',parameterBranch.points(1).solverInfo.periodic_solution_report.full_closure, ...
        'PAL_full_closure',palBranch.points(1).solverInfo.periodic_solution_report.full_closure, ...
        'new_pivot_full_closure',nextReport.full_closure, ...
        'old_pivot',pivotTransition.old_pivot_state_index,'new_pivot',pivotTransition.new_pivot_state_index, ...
        'perturbed_initial_norm',initialPerturbedNorm,'perturbed_full_closure',perturbedClosure, ...
        'evidence',destination)));
end
