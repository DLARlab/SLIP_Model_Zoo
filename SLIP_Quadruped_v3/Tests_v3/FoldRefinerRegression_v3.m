function results = FoldRefinerRegression_v3()
%FOLDREFINERREGRESSION_V3 Residual folds require exactly one null direction.
% These are algebraic solution-set tests, not physical-orbit admissions.
candidate = struct('converged',true,'reliable',true, ...
    'topologyCompatible',true,'hybridChartBoundary',false, ...
    'section_event_coincidence',false,'unresolvedSimultaneousOrdering',false, ...
    'criticalMultiplier',1);
refiner = BifurcationRefiner_v3('AssumeSmoothCallbacks',true);
results.corankTwo = refiner.refineUnitMultiplier( ...
    @corankTwo,zeros(2,1),0,[],candidate);
results.orthogonalFold = refiner.refineUnitMultiplier( ...
    @orthogonalFold,zeros(2,1),0,[],candidate);
results.unresolvedCurvature = refiner.refineUnitMultiplier( ...
    @unresolvedCurvature,zeros(2,1),0,[],candidate);
results.perturbedFold = refiner.refineUnitMultiplier( ...
    @orthogonalFold,[.02;.003],-.0003,[],candidate);
results.nearCorankTwo = refiner.refineUnitMultiplier( ...
    @corankTwo,[0;1e-5],0,[],candidate);
results.nearbySimpleFold = refiner.refineUnitMultiplier( ...
    @nearbySimpleFold,[0;1e-5],0,[],candidate);
results.parameterCorankTwo = refiner.refineUnitMultiplier( ...
    @parameterCorankTwo,[0;0],1e-5,[],candidate);
fprintf('corank-two classification: %s\n',results.corankTwo.classification);
fprintf('orthogonal-null fold classification: %s\n',results.orthogonalFold.classification);
fprintf('near corank-two classification: %s\n',results.nearCorankTwo.classification);
fprintf('nearby genuine fold classification: %s\n',results.nearbySimpleFold.classification);
fprintf('parameter-localization corank-two classification: %s\n',results.parameterCorankTwo.classification);
assert(~strcmp(results.corankTwo.classification,'fold'), ...
    'FoldRefinerRegression_v3:CorankTwo','A corank-two Jacobian is not a simple fold.');
assert(strcmp(results.orthogonalFold.classification,'fold'), ...
    'FoldRefinerRegression_v3:OrthogonalNulls', ...
    'A solution-set fold may have mutually orthogonal left/right residual null vectors.');
assert(abs(results.orthogonalFold.leftVector'*results.orthogonalFold.rightVector)<1e-10);
assert(all(isfinite(results.orthogonalFold.leftVector)));
assert(~strcmp(results.nearCorankTwo.classification,'fold'), ...
    'FoldRefinerRegression_v3:RootLocalization','Finite residual must contribute to rank uncertainty.');
assert(strcmp(results.nearbySimpleFold.classification,'fold'), ...
    'FoldRefinerRegression_v3:NearbySimpleFold','A genuine nearby fold with a resolved small complement must remain admissible.');
assert(~strcmp(results.parameterCorankTwo.classification,'fold'), ...
    'FoldRefinerRegression_v3:ParameterLocalization','Critical-parameter error must contribute to rank uncertainty.');
assert(results.orthogonalFold.rankEvidence.corankOne);
assert(numel(results.orthogonalFold.nondegeneracy.parameterDerivative.stepSizes)>=3);
assert(numel(results.orthogonalFold.nondegeneracy.secondDirectionalDerivative.stepSizes)>=3);
assert(~strcmp(results.unresolvedCurvature.classification,'fold'), ...
    'One apparently nonzero quadratic stencil cannot establish nondegeneracy.');
assert(~results.unresolvedCurvature.nondegeneracy.secondDirectionalDerivative.reliable);
assert(strcmp(results.perturbedFold.classification,'fold'));
assert(norm(results.perturbedFold.state,inf)<1e-7&&abs(results.perturbedFold.parameter)<1e-7);
fprintf('FoldRefinerRegression_v3: PASS\n');
end

function [f,info] = corankTwo(u,p,~)
f = [u(1)^2-p(1);u(2)^2-p(1)]; info = struct();
end

function [f,info] = orthogonalFold(u,p,~)
f = [u(2);p(1)+u(1)^2]; info = struct();
end

function [f,info] = unresolvedCurvature(u,p,~)
f = [u(2);p(1)+u(1)^2+1e8*u(1)^4]; info = struct();
end

function [f,info] = nearbySimpleFold(u,p,~)
f = [u(1)^2-p(1);u(2)^2-1e-10]; info = struct();
end

function [f,info] = parameterCorankTwo(u,p,~)
f = [1e-4*(u(1)^2-p(1));p(1)*u(2)]; info = struct();
end
