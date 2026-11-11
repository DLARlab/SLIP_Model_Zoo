function qualification=ValidateAcquisitionProfile_v3(sourceFile,integration,options)
%VALIDATEACQUISITIONPROFILE_V3 Fresh B control before a registered coarse profile.
% Acquisition settings do not alter any shared gate or fine-replay tolerance.
if nargin<3,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
defaultReplay=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005);
o=struct('RunContext',[],'OutputFile','','MaxPointWallSeconds',240,'ReplayIntegration',defaultReplay);
for key=fieldnames(options).',assert(isfield(o,key{1}),'ValidateAcquisitionProfile_v3:Option','Unknown option.');o.(key{1})=options.(key{1});end
assert(~isempty(o.OutputFile)&&startsWith(canonical(o.OutputFile),[canonical(root),filesep]),'ValidateAcquisitionProfile_v3:Output','An immutable v3 control file is required.');
source=identity(sourceFile);context=o.RunContext;
if isempty(context),context=NumericalRunContext_v3(['profile-control-',char(java.util.UUID.randomUUID())],o.MaxPointWallSeconds);end
assert(isa(context,'NumericalRunContext_v3')&&isscalar(context));context.check();epoch=methodEpoch();
if isfile(o.OutputFile)
 z=load(o.OutputFile,'qualification');qualification=z.qualification;
 recordedReplay=defaultReplay;if isfield(qualification,'replay_integration'),recordedReplay=qualification.replay_integration;end
 assert(qualification.passed&&isequaln(qualification.source,source)&&isequaln(qualification.integration,integration)&& ...
  isequaln(recordedReplay,o.ReplayIntegration)&&isequaln(qualification.method_epoch,epoch), ...
  'ValidateAcquisitionProfile_v3:Existing','Existing control does not qualify these exact sources/settings/methods.');return
end
saved=load(source.path,'orbit','report');base=saved.orbit;
assert(saved.report.accepted&&numel(fieldnames(saved.report.acceptance_gates))==9&&all(structfun(@logical,saved.report.acceptance_gates)));
assert(isequal(base.parameter(:),[10;10;20;20;1;1;0;0;2;.5]));
[policy,evidence]=RecordedReturnPolicy_v3(saved.report);
if ~evidence.complete
 policy=saved.report.correction_return_policy;assert(isa(policy,'BLMarkedApexReturnPolicy_v3')&&isscalar(policy));
 required={'Name';'BLTouchdownsPerReturn';'RequireModeClosure';'LookaheadMaxTime';'LookaheadMaxEvents';'TimeTolerance'};
 assert(isequal(sort(properties(policy)),sort(required)));
 evidence=struct('complete',true,'source_path','Explicit complete actual correction_return_policy object; no inferred defaults.');
end
seed=struct('state',base.initial_state,'mode',base.initial_mode,'parameter',base.parameter,'return_policy',policy, ...
 'occurrence',policy.BLTouchdownsPerReturn);
E=QuadrupedEnergy_v3.evaluate(base.initial_state,base.initial_mode,base.parameter);
s=context.snapshot();remaining=max(.001,context.MaxWallSeconds-s.elapsed_seconds);
opts=struct('RunContext',context,'TraceFailure',false,'Energy',E,'Symmetry','left-right', ...
 'Integration',integration,'ReplayIntegration',o.ReplayIntegration, ...
 'Acceptance',saved.report.acceptance,'MaxWallSeconds',min(o.MaxPointWallSeconds,remaining), ...
 'SolverOptions',struct('Algorithm','newton','UseBroyden',true,'StepTolerance',1e-13,'OptimalityTolerance',1e-14, ...
  'FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10,'MaxIterations',30,'MaxFunctionEvaluations',2000, ...
  'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
[orbit,report]=PeriodicSolutionSolver_v3(seed,opts);fine={};
qualification=struct('schema','acquisition-profile-control-v1','source',source,'integration',integration, ...
 'method_epoch',{epoch},'policy_evidence',evidence,'passed',false,'accepted',report.accepted, ...
 'state_agreement_tolerance',1e-8,'period_agreement_tolerance',1e-8, ...
 'state_difference',Inf,'period_difference',Inf,'fine_passed',false,'resource_interruption',false);
if ~isequaln(o.ReplayIntegration,defaultReplay),qualification.replay_integration=o.ReplayIntegration;end
if report.accepted
 qualification.state_difference=norm(orbit.initial_state-base.initial_state,inf);
 qualification.period_difference=abs(orbit.period-base.period);
 try
  fine=plainFine(orbit,report,policy,context);qualification.fine_passed=all(cellfun(@(x)x.passed,fine));
 catch err
  qualification.failure=struct('identifier',err.identifier,'message',err.message);qualification.resource_interruption=isBudget(err);
 end
 qualification.passed=qualification.state_difference<=1e-8&&qualification.period_difference<=1e-8&&qualification.fine_passed;
end
qualification.run_context=context.snapshot();qualification.source_epoch_unchanged=isequaln(epoch,methodEpoch());
qualification.resource_interruption=qualification.resource_interruption||contains(lower(report.status),'budget')|| ...
 qualification.run_context.elapsed_seconds>=qualification.run_context.max_wall_seconds;
qualification.passed=qualification.passed&&qualification.source_epoch_unchanged;
report.profile_control_fine=fine;wrapper=struct('points',struct('orbit',orbit,'report',report));[retained,storage]=CompactResearchBranch_v3(wrapper);
orbit=retained.points.orbit;report=retained.points.report;qualification.storage_policy=storage;
folder=fileparts(o.OutputFile);if ~isfolder(folder),mkdir(folder);end
temporary=[o.OutputFile,'.tmp.mat'];save(temporary,'qualification','orbit','report','fine','-v7.3');movefile(temporary,o.OutputFile,'f');
fprintf('[Acquisition profile] accepted=%d agreement=%d MaxStep=%.6g\n',qualification.accepted,qualification.passed,integration.MaxStep);
if qualification.resource_interruption,error('ValidateAcquisitionProfile_v3:Deadline','Profile control was interrupted; its immutable evidence is retained and no profile qualification is claimed.');end
assert(qualification.passed,'ValidateAcquisitionProfile_v3:Agreement','Acquisition profile lacks fresh shared-control/state/period/two-fine agreement; evidence retained.');
end
function fine=plainFine(orbit,report,policy,context)
fine=cell(1,2);steps=[.0005 .00025];
for k=1:2
 context.check();settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',steps(k));
 map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy, ...
  struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64));
 [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);r=next-orbit.initial_state;r(1)=0;
 replay=HybridOrbit_v3(struct('initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode,'parameter',orbit.parameter, ...
  'period',info.period,'stride_displacement',info.stride_displacement,'trajectory',info.trajectory,'event_history',info.event_history));
 data=HybridCycleData_v3.unpack(replay);H=zeros(numel(data.time),1);
 for j=1:numel(H),context.check();H(j)=QuadrupedEnergy_v3.evaluate(data.state(j,:).',data.mode(j,:).',orbit.parameter);end
 variation=max(abs(H-H(1)));viability=ContactViabilityAudit_v3(replay);modeClosed=isequal(logical(info.final_mode(:)),logical(orbit.initial_mode(:)));
 fine{k}=struct('MaxStep',steps(k),'effective_options',map.Simulator.Options,'full_residual',r,'full_norm',norm(r,inf), ...
  'mode_closed',modeClosed,'energy_variation',variation,'event_history',info.event_history,'physical_margins',info.minimum_physical_margins, ...
  'contact_viability',viability,'passed',norm(r,inf)<=report.acceptance.FullClosureTolerance&&modeClosed&&info.admissible&& ...
   variation<=report.acceptance.EnergyTolerance&&viability.necessary_viability_passed);
end
end
function epoch=methodEpoch()
names={'ValidateAcquisitionProfile_v3','PeriodicSolutionSolver_v3','PoincareMap_v3','RootSolver_v3','EnergyFamilyResidual_v3', ...
 'HybridSimulator_v3','EventDetector_v3','Quadrupedal_Dynamics_v3','ContinuousDynamics_v3','GuardFunctions_v3','ResetMap_v3','QuadrupedEnergy_v3','ContactViabilityAudit_v3', ...
 'RecordedReturnPolicy_v3','BLMarkedApexReturnPolicy_v3','CompactResearchBranch_v3'};
epoch=cellfun(@(x)identity(which(x)),names,'UniformOutput',false);
end
function out=identity(file),d=dir(file);assert(~isempty(d));out=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function x=canonical(x),x=char(java.io.File(x).getCanonicalPath());end
function yes=isBudget(err),yes=contains(err.identifier,'Budget')||contains(err.identifier,'Deadline');for k=1:numel(err.cause),yes=yes||isBudget(err.cause{k});end,end
