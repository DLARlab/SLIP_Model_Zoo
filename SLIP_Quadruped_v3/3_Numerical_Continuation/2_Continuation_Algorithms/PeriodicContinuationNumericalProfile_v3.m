function [profile,replayOverrides]=PeriodicContinuationNumericalProfile_v3(profile)
% Explicit optional numerical contract. Empty preserves legacy entry paths.
% PSS accepts seven explicit replay overrides. The other four simulator
% guard settings are inherited from its delegated correction map, so this
% adapter requires their complete replay values to match primary exactly.
% Historical newton settings remain literal; the continuation entry checks
% that both selected algorithms agree with its explicit current method.
replayOverrides=struct();
if isempty(profile),return,end
names={'Integration','ReplayIntegration','SolverOptions','SeedSolverOptions','MetricScale', ...
 'MaximumPredictorFactor','MaximumAdjacentFactor','MaximumHalvings','StrictTolerance', ...
 'AllowedFlightCounts','SeedPeriodAbsoluteTolerance','SeedStrideAbsoluteTolerance','MaximumRootSeconds','MaximumNamedOutputBytes','PointCheckBeforeChart','StopAfterIsolatedAdmission'};
assert(isstruct(profile)&&isscalar(profile)&&isequal(sort(fieldnames(profile)),sort(names(:))), ...
 'PeriodicProfile:Fields','Supply the complete explicit optional numerical contract.');
profileFields={'RelTol','AbsTol','MaxStep','EventValueTolerance','EventTimeTolerance','SimultaneousTimeTolerance', ...
 'DirectionalDerivativeTolerance','DerivativeStep','ArmingTolerance','InteriorBias','MaxZeroTimeEvents'};
for name={'Integration','ReplayIntegration'}
 v=profile.(name{1});assert(isstruct(v)&&isscalar(v)&&isequal(sort(fieldnames(v)),sort(profileFields(:))),'PeriodicProfile:Integration','The registered continuation invariant was refused.');
 for k=1:numel(profileFields)
  value=v.(profileFields{k});assert(isnumeric(value)&&isreal(value)&&isscalar(value)&&isfinite(value)&&value>0,'PeriodicProfile:IntegrationValue','The registered continuation invariant was refused.');
 end
 assert(v.MaxZeroTimeEvents==fix(v.MaxZeroTimeEvents)&&v.RelTol<=1e-11&&v.AbsTol<=1e-13&&v.MaxStep<=.001, ...
  'PeriodicProfile:IntegrationBounds','An explicit strict profile must retain the registered primary tolerance bounds.');
end
assert(profile.ReplayIntegration.RelTol<=profile.Integration.RelTol&&profile.ReplayIntegration.AbsTol<=profile.Integration.AbsTol&& ...
 profile.ReplayIntegration.MaxStep<=profile.Integration.MaxStep,'PeriodicProfile:Replay','The registered continuation invariant was refused.');
inheritedReplayFields={'DirectionalDerivativeTolerance','DerivativeStep','InteriorBias','MaxZeroTimeEvents'};
for k=1:numel(inheritedReplayFields)
 field=inheritedReplayFields{k};
 assert(strcmp(C1ScientificDigest_v3(profile.ReplayIntegration.(field)),C1ScientificDigest_v3(profile.Integration.(field))), ...
  'PeriodicProfile:ReplayAuxiliary','Replay %s must exactly match the delegated primary map; PSS has no independent override for this field.',field);
end
replayFields={'RelTol','AbsTol','MaxStep','EventValueTolerance','EventTimeTolerance','SimultaneousTimeTolerance','ArmingTolerance'};
for k=1:numel(replayFields),field=replayFields{k};replayOverrides.(field)=profile.ReplayIntegration.(field);end
assert(isa(profile.MetricScale,'double')&&isreal(profile.MetricScale)&&iscolumn(profile.MetricScale)&& ...
 all(isfinite(profile.MetricScale))&&all(profile.MetricScale>0),'PeriodicProfile:Metric','The registered continuation invariant was refused.');
validateattributes(profile.MetricScale,{'double'},{'real','column','finite','positive','nonempty'});
assert(numel(profile.MetricScale)>=2,'PeriodicProfile:Metric','The registered continuation invariant was refused.');
for name={'MaximumPredictorFactor','MaximumAdjacentFactor','SeedPeriodAbsoluteTolerance','SeedStrideAbsoluteTolerance','MaximumRootSeconds','StrictTolerance'}
 validateattributes(profile.(name{1}),{'double'},{'real','scalar','finite','positive'});
end
assert(profile.MaximumPredictorFactor<=1.5&&profile.MaximumAdjacentFactor<=2&& ...
 profile.StrictTolerance<=1e-10&&profile.SeedPeriodAbsoluteTolerance<=2e-10&&profile.SeedStrideAbsoluteTolerance<=2e-10&& ...
 profile.MaximumRootSeconds<=900,'PeriodicProfile:Bounds','The registered continuation invariant was refused.');
validateattributes(profile.MaximumHalvings,{'double'},{'real','scalar','finite','integer','nonnegative','<=',2});
assert(profile.MaximumHalvings==2,'PeriodicProfile:FixedHalvings','The existing public FD currently implements exactly 0:2 halvings.');
assert(isa(profile.AllowedFlightCounts,'double')&&isreal(profile.AllowedFlightCounts)&& ...
 all(isfinite(profile.AllowedFlightCounts))&&all(ismember(profile.AllowedFlightCounts,[1 2])),'PeriodicProfile:Counts','The registered continuation invariant was refused.');
validateattributes(profile.AllowedFlightCounts,{'double'},{'real','vector','finite','integer','positive','nonempty'});
assert(numel(unique(profile.AllowedFlightCounts))==numel(profile.AllowedFlightCounts)&& ...
 all(ismember(profile.AllowedFlightCounts,[1 2])),'PeriodicProfile:Counts','The registered continuation invariant was refused.');
assert(islogical(profile.PointCheckBeforeChart)&&isscalar(profile.PointCheckBeforeChart)&& ...
 islogical(profile.StopAfterIsolatedAdmission)&&isscalar(profile.StopAfterIsolatedAdmission),'PeriodicProfile:PointCheck','The registered continuation invariant was refused.');
solverFields={'Algorithm','MaxIterations','MaxFunctionEvaluations','FunctionTolerance','ResidualAcceptanceTolerance', ...
 'StepTolerance','OptimalityTolerance','InitialTrustRadius','MaximumTrustRadius','InitialJacobian','ReuseJacobian', ...
 'UseBroyden','JacobianRefreshInterval','StateScale'};
for name={'SolverOptions','SeedSolverOptions'}
 v=profile.(name{1});assert(isstruct(v)&&isscalar(v)&&isequal(sort(fieldnames(v)),sort(solverFields(:))),'PeriodicProfile:SolverFields','The registered continuation invariant was refused.');
 algorithm=v.Algorithm;
 scalarAlgorithm=(ischar(algorithm)&&isrow(algorithm))||(isstring(algorithm)&&isscalar(algorithm)&&~ismissing(algorithm));
 assert(scalarAlgorithm&&any(strcmp(algorithm,{'newton','root-newton'}))&&isempty(v.InitialJacobian)&&islogical(v.ReuseJacobian)&&isscalar(v.ReuseJacobian)&& ...
  ~v.ReuseJacobian&&islogical(v.UseBroyden)&&isscalar(v.UseBroyden),'PeriodicProfile:SolverMethod','The registered continuation invariant was refused.');
 for field={'MaxIterations','MaxFunctionEvaluations','JacobianRefreshInterval'}
  validateattributes(v.(field{1}),{'double'},{'real','scalar','finite','positive','integer'});
 end
 for field={'FunctionTolerance','ResidualAcceptanceTolerance','StepTolerance','OptimalityTolerance','InitialTrustRadius','MaximumTrustRadius'}
  validateattributes(v.(field{1}),{'double'},{'real','scalar','finite','positive'});
 end
 validateattributes(v.StateScale,{'double'},{'real','column','finite','positive','numel',numel(profile.MetricScale)});
 assert(v.FunctionTolerance<=1e-11&&v.ResidualAcceptanceTolerance<=1e-10&&v.StepTolerance<=1e-13&& ...
  v.InitialTrustRadius<=.03&&v.MaximumTrustRadius<=.08&&v.InitialTrustRadius<=v.MaximumTrustRadius&& ...
  v.MaxIterations<=80&&v.MaxFunctionEvaluations<=6000,'PeriodicProfile:SolverBounds','The registered continuation invariant was refused.');
end
assert(profile.SeedSolverOptions.MaxIterations==1&&~profile.SeedSolverOptions.UseBroyden&& ...
 isequal(profile.SeedSolverOptions.StateScale,ones(size(profile.MetricScale))),'PeriodicProfile:FixedStateSeed','The registered continuation invariant was refused.');
validateattributes(profile.MaximumNamedOutputBytes,{'double'},{'real','scalar','finite','positive','<=',3*1024^3});
C1ScientificDigest_v3(profile); % No callback, context, model or private workspace enters method identity.
end
