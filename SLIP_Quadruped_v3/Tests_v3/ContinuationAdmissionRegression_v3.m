function report=ContinuationAdmissionRegression_v3(requirePass)
%CONTINUATIONADMISSIONREGRESSION_V3 Public admission, fold and stop contracts.
% Analytic fold tests explicitly select algebraic mode. They are not
% quadruped orbit admissions or dynamical bifurcation certificates.
    if nargin<1,requirePass=true;end
    cases={'physical_defaults',@defaults; ...
        'parameter_callback_cannot_bypass_admission',@parameterCallback; ...
        'PAL_callback_cannot_bypass_admission',@palCallback; ...
        'switch_callback_cannot_bypass_admission',@switchCallback; ...
        'physical_deflation_is_explicitly_rejected',@physicalDeflation; ...
        'period_two_callback_is_explicitly_diagnostic',@periodTwoCallback; ...
        'algebraic_fold_and_hyperplane',@fold; ...
        'secant_fold_has_no_derivative_certificate',@secantFold; ...
        'recovered_rejection_is_not_completion_failure',@recoveredRejection; ...
        'interrupted_resume',@interruptedResume};
    rows=cell(size(cases,1),1);
    for k=1:size(cases,1)
        try,detail=cases{k,2}();rows{k}=struct('name',cases{k,1},'passed',true,'detail',detail);
        catch exception,rows{k}=struct('name',cases{k,1},'passed',false, ...
            'identifier',exception.identifier,'message',exception.message);end
        fprintf('CONTINUATION_ADMISSION_CASE %s\n',jsonencode(rows{k}));
    end
    report=struct('passed',all(cellfun(@(x)x.passed,rows)),'cases',{rows});
    if requirePass,assert(report.passed,'ContinuationAdmissionRegression_v3:Failed','Continuation admission regression failed.');end
end
function detail=defaults()
    n=NumericalContinuation1D_v3();p=PseudoArclengthContinuation_v3();b=BranchSwitching_v3();
    assert(n.UsePeriodicSolutionSolver&&p.UsePeriodicSolutionSolver&&b.UsePeriodicSolutionSolver);
    detail='All public production defaults require shared independent admission.';
end
function detail=parameterCallback()
    n=NumericalContinuation1D_v3();
    mustReject(@()n.run(@equation,1,1,[],1));detail='Generic callback rejected by physical contract.';
end
function detail=palCallback()
    p=PseudoArclengthContinuation_v3(struct('MaxPoints',1));
    mustReject(@()p.run(@equation,1,1,[]));detail='Generic callback rejected by physical contract.';
end
function detail=switchCallback()
    b=BranchSwitching_v3();c=critical();
    mustReject(@()b.switchUnitMultiplier(@equation,c));detail='Generic callback rejected by physical contract.';
end
function detail=periodTwoCallback()
    b=BranchSwitching_v3();c=critical();c.multiplier=-1;
    result=b.switchPeriodDoubling(@(u,p,q)-u,c);
    assert(~result.accepted&&strcmp(result.classification,'switch_rejected'));
    detail=result.message;
end
function detail=physicalDeflation()
    b=BranchSwitching_v3(struct('EnableDeflation',true));
    result=b.switchUnitMultiplier(@equation,critical());
    assert(~result.accepted&&result.parentDeflationRequested&&~result.parentDeflationEnabled);
    assert(contains(lower(result.message),'deflation'));
    detail=result.message;
end
function detail=fold()
    p=engine(22);branch=p.run(@equation,.3,.09,[]);
    assert(branch.count==22,'Fold did not reach requested diagnostic point count.');
    assert(min(branch.x)<-.2&&max(branch.x)>.2,'No traversal through the solution-set fold.');
    assert(max(abs(branch.p-branch.x.^2))<1e-8);
    assert(~branch.success&&~branch.scientific_target_completed&&branch.point_validity);
    assert(~branch.independently_admitted&&strcmp(branch.admission_mode,'algebraic'));
    assert(strcmp(branch.status,'point_limit')&&~branch.terminal_boundary.established);
    for k=2:branch.count
        a=branch.points(k).solverInfo.adjacency;
        assert(a.passed&&abs(a.hyperplane_residual)<=p.HyperplaneTolerance);
        assert(~a.euclidean_radius_claim);
    end
    detail=struct('count',branch.count,'state_range',[min(branch.x),max(branch.x)], ...
        'maximum_residual',max(abs(branch.p-branch.x.^2)),'status',branch.status);
end
function detail=interruptedResume()
    p=engine(20);p.StopFunction=@()true;
    first=p.run(@equation,.3,.09,[]);
    assert(first.interrupted&&~first.success&&first.count==1);
    q=engine(10);last=first.points(end);q.InitialTangent=last.tangent;
    resumed=q.run(@equation,last.x,last.p,last.mode);
    assert(resumed.count==10&&abs(resumed.x(1)-last.x)<1e-10);
    assert(~resumed.success&&resumed.execution_completed);
    detail=struct('checkpoint_count',first.count,'resumed_count',resumed.count);
end
function detail=secantFold()
    p=engine(22);p.PredictorMode='secant';
    p.InitialTangent=[.3;.09]-[.31;.31^2];
    branch=p.run(@equation,.3,.09,[]);
    assert(branch.count==22&&min(branch.x)<-.2&&branch.execution_completed);
    assert(max(abs(branch.p-branch.x.^2))<1e-8&&~branch.scientific_target_completed);
    for k=1:branch.count
        info=branch.points(k).tangentInfo;
        assert(info.use_for_predictor&&~info.reliable&&~info.derivative_certificate_claimed);
        assert(~info.classicalDerivative&&isempty(info.extendedJacobian));
        if k>1,assert(branch.points(k).solverInfo.adjacency.passed);end
    end
    refused=false;
    try,p.tangentRestartData(branch.points(end),@equation);
    catch exception,refused=strcmp(exception.identifier,'PseudoArclengthContinuation_v3:RestartDerivative');end
    assert(refused,'A secant direction was accepted as restart derivative evidence.');
    detail=struct('count',branch.count,'state_range',[min(branch.x),max(branch.x)], ...
        'maximum_residual',max(abs(branch.p-branch.x.^2)),'derivative_certificate_claimed',false);
end
function detail=recoveredRejection()
    p=engine(3);p.StepSize=.2;p.MaximumStepSize=.2;p.MinimumStepSize=1e-8;
    solver=p.RootSolver;solver.Algorithm='newton';solver.MaxIterations=1;
    solver.ResidualAcceptanceTolerance=1e-10;solver.FunctionTolerance=1e-12;p.RootSolver=solver;
    branch=p.run(@equation,.3,.09,[]);
    assert(branch.count==3&&~isempty(branch.failures)&&branch.execution_completed);
    assert(branch.point_validity&&~branch.scientific_target_completed&&~branch.terminal_boundary.established);
    detail=struct('admitted_diagnostic_points',branch.count,'recovered_rejections',numel(branch.failures), ...
        'execution_completed',branch.execution_completed,'scientific_target_completed',branch.scientific_target_completed);
end
function p=engine(count)
    p=PseudoArclengthContinuation_v3(struct('UsePeriodicSolutionSolver',false, ...
        'AutoScale',false,'StepSize',.05,'MaximumStepSize',.05, ...
        'InitialTangent',[-1;-.6],'MaxPoints',count));
end
function c=critical()
    c=struct('state',1,'parameter',1,'mode',[],'rightVector',1,'multiplier',1, ...
        'converged',true,'reliable',true,'topologyCompatible',true, ...
        'hybridChartBoundary',false,'section_event_coincidence',false, ...
        'unresolvedSimultaneousOrdering',false);
end
function [r,info]=equation(u,p,varargin)
    r=u.^2-p(1);info=struct('success',true,'valid',true);
end
function mustReject(callback)
    rejected=false;
    try,callback();catch exception
        rejected=strcmp(exception.identifier,'ContinuationAdmissionResidual_v3:PhysicalContract');
        if ~rejected,rethrow(exception);end
    end
    assert(rejected,'ContinuationAdmissionRegression_v3:Bypass','Callback was accepted without independent physical admission.');
end
