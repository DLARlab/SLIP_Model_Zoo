function [coordinates,rootInfo]=PhysicalContinuationCorrection_v3(base,guess,p,q,solver,index,constraint,options,locality)
%PHYSICALCONTINUATIONCORRECTION_V3 Common physical continuation admission.
% All accepted outputs come from PeriodicSolutionSolver_v3. This adapter
% changes coordinates only; it does not add an independent acceptance path.
    if nargin<8,options=struct();end
    if nargin<9,locality=struct();end
    if isobject(base)&&ismethod(base,'continuationResidual')&&isprop(base,'PhysicalParameter')
        % A custom observable family owns the meaning of its augmented
        % parameter; do not reinterpret an observable as physical p(index).
        delegated=base.continuationResidual(constraint);
        residual=ContinuationAdmissionResidual_v3(delegated,p,index,[],locality);
    else
        residual=ContinuationAdmissionResidual_v3(base,p,index,constraint,locality);
    end
    seedState=residual.fullState(guess,p,q);[~,candidateParameter]=residual.unpack(guess);
    if isprop(base,'PhysicalParameter'),physical=base.PhysicalParameter;
    else,physical=candidateParameter;end
    schema=QuadrupedSchema_v3.shared();physical=schema.validateParameter(physical);
    occurrence=1;policy=base.Map.ReturnPolicy;
    if isa(policy,'BLMarkedApexReturnPolicy_v3'),occurrence=policy.BLTouchdownsPerReturn;end
    if isa(policy,'AnchoredApexReturnPolicy_v3'),occurrence=policy.Configuration.RequiredBLTouchdowns;end
    seed=struct('state',seedState,'mode',q,'parameter',physical, ...
        'return_policy',policy,'occurrence',occurrence, ...
        'provenance',struct('origin','shared-production-continuation', ...
        'original_coordinates',guess(:),'reference_parameter',p(:), ...
        'active_parameter_index',index,'constraint',constraint,'locality',locality));
    names=properties(solver);solverOptions=struct();
    for k=1:numel(names),solverOptions.(names{k})=solver.(names{k});end
    options.Residual=residual;options.Coordinates=guess(:);
    options.AugmentedParameter=p(:);options.SolverOptions=solverOptions;
    options.MaxWallSeconds=solver.MaxWallSeconds;
    if isprop(base,'ClosureTolerance')
        if ~isfield(options,'Acceptance'),options.Acceptance=struct();end
        current=1e-8;
        if isfield(options.Acceptance,'FullClosureTolerance'),current=options.Acceptance.FullClosureTolerance;end
        options.Acceptance.FullClosureTolerance=min([current,base.ClosureTolerance,1e-8]);
    end
    [orbit,report]=PeriodicSolutionSolver_v3(seed,options);
    coordinates=guess(:);if isfield(report,'final_coordinates'),coordinates=report.final_coordinates;end
    rootInfo=report.solver;
    if isempty(fieldnames(rootInfo))
        rootInfo=struct('residual',[],'residualNorm',Inf,'evaluationInfo',struct(), ...
            'message',report.status,'finalJacobian',[],'mode',q, ...
            'functionEvaluationCount',0,'mapEvaluationCount',0);
        if isfield(report.primary_failure,'message'),rootInfo.message=report.primary_failure.message;end
    end
    if ~isfield(rootInfo,'mode'),rootInfo.mode=q;end
    if ~isempty(orbit),rootInfo.mode=orbit.initial_mode;end
    rootInfo.converged=report.accepted;rootInfo.orbit=orbit;
    rootInfo.fullState=report.final_candidate;rootInfo.periodic_solution_report=report;
    rootInfo.independently_admitted=report.accepted;
    rootInfo.periodicAcceptance=struct('accepted',report.accepted, ...
        'full_closure',report.full_closure,'constraint_residual',report.constraint_residual, ...
        'primary_failure',report.primary_failure,'replay_failure',report.replay_failure, ...
        'effective_integration',report.integration,'replay_integration',report.replay_integration);
    if ~report.accepted,rootInfo.message=[rootInfo.message,'; shared physical acceptance not established'];end
end
