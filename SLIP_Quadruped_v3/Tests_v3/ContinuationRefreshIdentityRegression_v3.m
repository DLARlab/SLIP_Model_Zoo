function report=ContinuationRefreshIdentityRegression_v3()
%CONTINUATIONREFRESHIDENTITYREGRESSION_V3 Refresh cannot rewrite provenance.
    engine=PseudoArclengthContinuation_v3(struct('UsePeriodicSolutionSolver',false, ...
        'AutoScale',false,'MaxPoints',2,'InitialTangent',[-1;-.6]));
    branch=engine.run(@equation,.3,.09,[]);
    fresh=PseudoArclengthContinuation_v3(struct('UsePeriodicSolutionSolver',false,'Scale',2));
    rebuilt=fresh.refreshBranchSummary(branch);
    assert(isequaln(rebuilt.original_identity,branch.original_identity), ...
        'ContinuationRefreshIdentityRegression_v3:SeedIdentity','Refresh rewrote the original seed/source identity.');
    assert(isequaln(rebuilt.configuration,branch.configuration), ...
        'ContinuationRefreshIdentityRegression_v3:Configuration','Refresh rewrote the immutable configuration.');
    assert(isequaln(rebuilt.metric,branch.metric), ...
        'ContinuationRefreshIdentityRegression_v3:Metric','Refresh rewrote the registered scaled metric.');
    assert(isequal(rebuilt.x,branch.x)&&isequal(rebuilt.p,branch.p));
    report=struct('passed',true,'count',rebuilt.count,'original_seed',rebuilt.original_identity.original_seed_coordinates);
    fprintf('ContinuationRefreshIdentityRegression_v3: PASS\n');
end
function [r,info]=equation(u,p,varargin)
    r=u.^2-p(1);info=struct('success',true,'valid',true);
end
