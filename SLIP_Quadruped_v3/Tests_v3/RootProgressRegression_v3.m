function result=RootProgressRegression_v3()
%ROOTPROGRESSREGRESSION_V3 An exception must not erase accepted progress.
fixture=InjectedProgressJacobian_v3();
solver=RootSolver_v3('Algorithm','fsolve','Jacobian',fixture, ...
    'ProvideJacobianToFsolve',true,'FunctionTolerance',1e-12);
[u,result]=solver.solve(@residual,1,[],[]);
assert(~result.converged);
assert(strcmp(result.fallbackSource,'last-accepted-iterate'));
assert(isequal(u,result.lastAcceptedIterate.coordinates));
assert(abs(u-1)>.1,'Accepted progress was replaced by the original seed.');
assert(isequal(result.originalSeedFallback,1));
assert(result.lastFiniteEvaluatedBase.residual_norm<result.lastAcceptedIterate.residual_norm, ...
    'Fixture must distinguish an evaluated better base from the accepted optimizer iterate.');
assert(result.bestAdmissibleCandidate.residual_norm<=result.lastFiniteEvaluatedBase.residual_norm);
assert(result.lastFailedProbe.derivative_probe);
assert(result.lastFailedProbe.coordinates>40);
assert(~result.lastFailedProbe.valid);
assert(~result.jacobianReliable,'An interrupted acquisition derivative is not a certificate.');
acquisition=RootSolver_v3('Algorithm','newton','ReuseJacobian',true, ...
    'InitialJacobian',1,'FunctionTolerance',1e-5,'ResidualAcceptanceTolerance',1e-5);
[~,acquired]=acquisition.solve(@(x)x-2,1,[],[]);
assert(acquired.converged&&~acquired.derivativeEvaluated);
assert(~acquired.jacobianReliable,'A supplied acquisition matrix is not a final derivative certificate.');
fprintf('RootProgressRegression_v3: PASS (seed %.9g, accepted %.9g, finite base %.9g)\n', ...
    result.originalSeedFallback,u,result.lastFiniteEvaluatedBase.coordinates);
end

function [f,info]=residual(u,~,~)
if u>40
    error('RootProgressRegression_v3:InjectedJacobianFailure', ...
        'Injected physical-evaluation failure during a derivative probe.');
end
f=u.^2-2;info=struct('valid',true);
end
