function state=AcquirePKBoundingPredictors_v3(options)
%ACQUIREPKBOUNDINGPREDICTORS_V3 Exploratory short-PK anchored B acquisition.
% Signed selectors are inside the shared square free-energy corrector.
% A template is not a critical direction, symmetry action, or bifurcation.
if nargin<1,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
campaign=fullfile(root,'Research_v3','PKBounding','Campaign_20261106');
o=struct('AnchorFile',fullfile(campaign,'PK_current_short_inward_attempt_00020.mat'), ...
 'Targets',[.05 -.05 .025 -.025 .0125 -.0125],'PitchRatePerAmplitude',.02, ...
 'OutputFolder',fullfile(campaign,'Short_PK_Exploratory_20261106'), ...
 'RunContext',[],'MaxWallSeconds',900,'MaxPointWallSeconds',240,'MaxAttempts',Inf, ...
 'Resume',true,'RecoveryReason','','PrepareOnly',false,'PriorityTargets',[]);
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'AcquirePKBounding:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
validateattributes(o.Targets,{'numeric'},{'row','real','finite','nonempty'});
assert(all(o.Targets~=0)&&numel(unique(o.Targets))==numel(o.Targets),'AcquirePKBounding:Targets','Declare distinct nonzero signed targets.');
if ~isempty(o.PriorityTargets),validateattributes(o.PriorityTargets,{'numeric'},{'row','real','finite'});end
assert(all(ismember(o.PriorityTargets,o.Targets)),'AcquirePKBounding:Priority','Operational priorities must select existing registered targets.');
validateattributes(o.PitchRatePerAmplitude,{'numeric'},{'scalar','real','finite'});
validateattributes(o.MaxWallSeconds,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.MaxPointWallSeconds,{'numeric'},{'scalar','positive','finite'});
assert(isscalar(o.MaxAttempts)&&o.MaxAttempts>0&&(isinf(o.MaxAttempts)||o.MaxAttempts==floor(o.MaxAttempts)));
assert(startsWith(canonical(o.OutputFolder),[canonical(root),filesep]),'AcquirePKBounding:Scope','Keep output under v3.');
anchorId=identity(o.AnchorFile);anchor=loadPoint(anchorId);
assert(strcmp(anchor.report.classification.validated_gait_type,'PK')&&~any(anchor.orbit.initial_mode), ...
 'AcquirePKBounding:Anchor','Require the actual admitted short-PK flight-apex anchor.');
[policy,policyEvidence]=policyOf(anchor.report);E=energy(anchor.orbit);epoch=methodEpoch();
context=o.RunContext;
if isempty(context),context=NumericalRunContext_v3(['short-PK-acquisition-',char(java.util.UUID.randomUUID())],o.MaxWallSeconds);end
assert(isa(context,'NumericalRunContext_v3')&&isscalar(context));context.check();
family=familyAt(anchor.orbit,policy,context);base=[family.packState(anchor.orbit.initial_state);E];scale=max(1,abs(base));
normal=zeros(size(base));normal(family.CoordinateIndices==7)=1;normal(family.CoordinateIndices==11)=-1;
configuration=struct('root',canonical(root),'anchor_source',anchorId,'physical_parameter',principal(), ...
 'targets',o.Targets,'pitch_rate_per_amplitude',o.PitchRatePerAmplitude,'parent_energy',E, ...
 'parent_state',anchor.orbit.initial_state,'parent_mode',anchor.orbit.initial_mode, ...
 'coordinate_indices',family.CoordinateIndices,'base_coordinates',base,'registered_scale',scale, ...
 'predictor_radius',.08,'base_radius',.12,'source_policy_evidence',policyEvidence, ...
 'selector_definition','Signed raw alpha_BL-alpha_FL at the actual source BL-marked downward apex; E is unknown inside the square correction.', ...
 'direction_provenance','Exploratory pitch-rate/angle ratio; default +.02 approximates the reported legacy shared-first positive-rate geometry. No schedule, ancestry, critical multiplier or symmetry is inherited.', ...
 'direction_vector',[0;o.PitchRatePerAmplitude;1;0], ...
 'scope','Independent PK-anchored acquisition; admitted roots alone do not establish parent attachment or requested coverage.');
prepared=cell(1,numel(o.Targets));
for k=1:numel(prepared)
 a=o.Targets(k);x=anchor.orbit.initial_state(:);angleMean=mean(x([7 9 11 13]));rateMean=mean(x([8 10 12 14]));
 x(6)=x(6)+a*o.PitchRatePerAmplitude;x([7 9])=angleMean+a/2;x([11 13])=angleMean-a/2;
 x([8 10 12 14])=rateMean;
 guessEnergy=QuadrupedEnergy_v3.evaluate(x,anchor.orbit.initial_mode,principal());
 radicand=x(2)^2+2*(E-guessEnergy);
 assert(radicand>0&&x(2)>0,'AcquirePKBounding:EnergyPivot','Initial positive kinetic-energy chart is unavailable.');
 x(2)=sqrt(radicand);x=QuadrupedPhysicalChart_v3.retract(x,anchor.orbit.initial_mode,principal());
 w=[family.packState(x);E];admissibility=QuadrupedAdmissibility_v3();physical=admissibility.evaluate(x,anchor.orbit.initial_mode,principal(),'accepted-state');
 prepared{k}=struct('level',k,'target',a,'initial_state',x,'coordinates',w, ...
  'initial_energy_error',QuadrupedEnergy_v3.evaluate(x,anchor.orbit.initial_mode,principal())-E, ...
  'initial_admissibility',physical,'initial_geometry_admissible',physical.global_validity, ...
  'section_arming',GuardInteriorArmingAudit_v3(x,anchor.orbit.initial_mode,principal()), ...
  'initial_scaled_distance',norm((w-base)./scale),'BL_mark_verified',false, ...
  'scope','Initial geometry only; the first native map must verify actual event eligibility, viability and BL marking.');
end
if o.PrepareOnly
 state=struct('schema','prepared-short-PK-signed-acquisition-v1','configuration',configuration, ...
  'prepared_predictors',{prepared},'actual_maps_executed',0,'files_written',false, ...
  'scientific_attachment_completed',false,'method_epoch',{epoch});return
end
if ~isfolder(o.OutputFolder),mkdir(o.OutputFolder);end
checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');
if isfile(checkpoint)
 assert(o.Resume,'AcquirePKBounding:Existing','Resume an existing ledger or choose a new folder.');z=load(checkpoint,'state');state=z.state;
 assert(isequaln(state.configuration,configuration),'AcquirePKBounding:RegistrationChanged','Source, signed targets, template and metric are immutable; use a separate folder for an independent template.');
 if ~isequaln(state.invocations{end}.method_epoch,epoch),assert(~isempty(o.RecoveryReason),'AcquirePKBounding:EpochChanged','Record a reason for changed numerical methods.');end
 state.resume_count=state.resume_count+1;
else
 state=struct('schema','exploratory-short-PK-bounding-acquisition-v1','configuration',configuration, ...
  'prepared_predictors',{prepared},'queue',{num2cell(1:numel(prepared))},'records',{{}},'frontiers',{{}}, ...
  'invocations',{{}},'inflight',[],'next_attempt',1,'resume_count',0,'status','initialized', ...
  'scientific_attachment_completed',false,'scientific_target_completed',false);
end
state.invocations{end+1}=struct('utc',utc(),'method_epoch',{epoch},'context_identity',context.Identity, ...
 'max_wall_seconds',o.MaxWallSeconds,'max_attempts',o.MaxAttempts,'recovery_reason',o.RecoveryReason,'priority_targets',o.PriorityTargets);
if ~isempty(state.inflight)
 job=state.inflight;
 if isfile(job.result_file),z=load(job.result_file,'record');state=commit(state,z.record);
 else,state.queue=[{job.level},state.queue];end
 state.inflight=[];
end
state.status='running_scientifically_incomplete';attempts=0;store();
while ~isempty(state.queue)&&attempts<o.MaxAttempts
 try
  context.check();
 catch err
  state.status='resource_interruption_resumable';state.last_failure=exception(err);break
 end
 for desired=o.PriorityTargets
  hit=find(cellfun(@(level)abs(o.Targets(level)-desired)<=1e-12,state.queue),1);
  if ~isempty(hit),state.queue=[state.queue(hit),state.queue(1:hit-1),state.queue(hit+1:end)];break;end
 end
 level=state.queue{1};state.queue(1)=[];number=state.next_attempt;state.next_attempt=number+1;
 file=fullfile(o.OutputFolder,sprintf('pk_target_%03d_attempt_%04d.mat',level,number));assert(~isfile(file));
 state.inflight=struct('level',level,'result_file',file);store();seed=prepared{level};
 record=struct('level',level,'target',seed.target,'result_file',file,'anchor_source',anchorId, ...
  'accepted',false,'paper_qualified',false,'status','started','method_epoch',{epoch}, ...
  'predictor',seed,'resource_interruption',false,'critical_direction_verified',false, ...
  'attachment_claimed',false,'parameter_target',principal(),'utc',utc());orbit=[];report=struct();fine={};
 fprintf('[Short PK predictor] START target=%+.8g\n',seed.target);
 try
  if ~seed.initial_geometry_admissible,record.status='initial_geometry_predictor_obstruction';
  else
   snapshot=context.snapshot();remaining=max(.001,context.MaxWallSeconds-snapshot.elapsed_seconds);
   solver=RootSolver_v3(struct('Algorithm','newton','FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10, ...
    'StepTolerance',1e-13,'OptimalityTolerance',1e-14,'MaxIterations',30,'MaxFunctionEvaluations',2000, ...
    'MaxWallSeconds',min(o.MaxPointWallSeconds,remaining),'RunContext',context,'StateScale',scale, ...
    'InitialTrustRadius',.03,'MaximumTrustRadius',.08,'UseBroyden',true, ...
    'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
   constraint=struct('reference',zeros(size(base)),'normal',normal,'target',seed.target);
   locality=struct('predictor',seed.coordinates,'base',base,'scale',scale,'predictor_radius',.08,'base_radius',.12);
   service=struct('RunContext',context,'TraceFailure',true,'Symmetry','left-right', ...
    'ReplayIntegration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005));
   [coordinates,info]=PhysicalContinuationCorrection_v3(family,seed.coordinates,[principal();E], ...
    anchor.orbit.initial_mode,solver,11,constraint,service,locality);
   orbit=info.orbit;report=info.periodic_solution_report;record.status=report.status;record.accepted=report.accepted;
   record.final_coordinates=coordinates;
   if record.accepted
    assert(numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates)));
    assert(isequal(orbit.parameter(:),principal()));
    w=[family.packState(orbit.initial_state);energy(orbit)];record.actual_energy=w(end);
    record.actual_signed_amplitude=orbit.initial_state(7)-orbit.initial_state(11);
    record.selector_error=record.actual_signed_amplitude-seed.target;
    record.scaled_anchor_distance=norm((w-base)./scale);record.scaled_predictor_correction=norm((w-seed.coordinates)./scale);
    record.native_label=char(report.classification.validated_gait_type);record.posture_label=char(report.classification.canonical_point_label);
    record.flight_count=report.classification.primitive_flight_count;record.period=orbit.period;
    [record.flight_apex_velocity,record.flight_phase]=FlightApexObservable_v3(orbit);speed=OrbitSpeed_v3(orbit);record.signed_mean_speed=speed.mean_signed_velocity;
    record.full_closure_residual=report.full_closure_residual;record.odd_sector=odd(orbit.initial_state-anchor.orbit.initial_state);
    record.locality_passed=abs(record.selector_error)<=1e-8&&record.scaled_anchor_distance<=.12&&record.scaled_predictor_correction<=.08;
    record.bounding_candidate=strcmp(record.native_label,'B')&&record.locality_passed;
    record.matched_PK_family_required=true;fine=plainFine(orbit,report,context);
    record.fine_replays_passed=all(cellfun(@(f)f.passed,fine));
    record.forward_domain_eligible=record.flight_phase.resolved&&record.flight_apex_velocity>=-1e-8;
    memory=report.execution_memory_closure;
    record.section_memory_sufficient=memory.initial.canonical_enabled_flags_determined&&memory.returned.canonical_enabled_flags_determined;
    record.paper_qualified=record.bounding_candidate&&record.fine_replays_passed&&record.forward_domain_eligible&&record.section_memory_sufficient;
   else
    record.failure=struct('stage',report.failure_stage,'primary',report.primary_failure,'replay',report.replay_failure);
   end
  end
 catch err
  record.status='exception';record.failure=exception(err);record.resource_interruption=isBudget(err)||expired(context);
 end
 record.method_epoch_unchanged=isequaln(epoch,methodEpoch());record.paper_qualified=record.paper_qualified&&record.method_epoch_unchanged;
 record.resource_interruption=record.resource_interruption||expired(context)||contains(lower(record.status),'budget');
 wrapper=struct('points',struct('orbit',orbit,'report',report));[small,storage]=CompactResearchBranch_v3(wrapper);
 orbit=small.points.orbit;report=small.points.report;record.storage_policy=storage;
 atomicResult(file,orbit,report,record,fine);state=commit(state,record);state.inflight=[];attempts=attempts+1;store();
 fprintf('[Short PK predictor] END accepted=%d qualified=%d status=%s\n',record.accepted,record.paper_qualified,record.status);
 if record.resource_interruption,state.status='resource_interruption_resumable';break;end
end
if strcmp(state.status,'running_scientifically_incomplete')
 if isempty(state.queue),state.status='exploratory_signed_targets_attempted_attachment_unresolved';else,state.status='action_interruption_resumable';end
end
state.invocations{end}.end_utc=utc();store();
 function store(),state.last_run_context=context.snapshot();stage=[tempname(o.OutputFolder),'.mat'];save(stage,'state','-v7.3');[ok,msg]=movefile(stage,checkpoint,'f');assert(ok,'%s',msg);end
end
function family=familyAt(orbit,policy,context)
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
 HybridSimulator_v3(struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001)),policy, ...
 struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64));
family=EnergyFamilyResidual_v3(PeriodicOrbitResidual_v3(map,orbit.initial_state), ...
 orbit.initial_state,orbit.initial_mode,orbit.parameter,struct('Symmetry','left-right'));
end
function fine=plainFine(orbit,report,context)
[policy,~]=policyOf(report);steps=[.0005 .00025];fine=cell(1,2);
for k=1:2
 try
  context.check();settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',steps(k));
  map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy, ...
   struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64));
  [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);delta=next-orbit.initial_state;delta(1)=0;
  source=struct('trajectory',info.trajectory,'period',info.period,'parameter',orbit.parameter,'event_history',info.event_history);
  viability=ContactViabilityAudit_v3(source);data=HybridCycleData_v3.unpack(source);energies=zeros(numel(data.time),1);
  for row=1:numel(energies)
   if mod(row,256)==0,context.check();end
   energies(row)=QuadrupedEnergy_v3.evaluate(data.state(row,:),data.mode(row,:),orbit.parameter);
  end
  variation=max(abs(energies-energies(1)));
  fine{k}=struct('MaxStep',steps(k),'effective_options',map.Simulator.Options,'full_residual',delta, ...
   'mode_closed',isequal(info.final_mode,orbit.initial_mode),'admissible',info.admissible, ...
   'event_history',info.event_history,'physical_margins',info.minimum_physical_margins,'contact_viability',viability, ...
   'sampled_energy_variation',variation,'energy_sample_scope','All recorded trajectory rows including zero-duration resets.', ...
   'passed',norm(delta,inf)<=1e-8&&isequal(info.final_mode,orbit.initial_mode)&&info.admissible&&viability.necessary_viability_passed&&variation<=1e-8);
 catch err
  fine{k}=struct('MaxStep',steps(k),'passed',false,'failure',exception(err));
  for j=k+1:2,fine{j}=struct('MaxStep',steps(j),'passed',false,'status','not_attempted_after_failure');end
  break
 end
end
end
function state=commit(state,record)
if any(cellfun(@(r)strcmp(r.result_file,record.result_file),state.records)),return;end
record.result_identity=identity(record.result_file);state.records{end+1}=record;
if record.resource_interruption,state.queue=[{record.level},state.queue];
elseif ~record.paper_qualified,state.frontiers{end+1}=record;end
end
function [policy,evidence]=policyOf(report)
[policy,evidence]=RecordedReturnPolicy_v3(report);
if ~evidence.complete
 policy=report.correction_return_policy;assert(isa(policy,'BLMarkedApexReturnPolicy_v3'));
 evidence=struct('complete',true,'source_class',class(policy),'settings',struct());
 for name=properties(policy).',evidence.settings.(name{1})=policy.(name{1});end
end
assert(isa(policy,'BLMarkedApexReturnPolicy_v3')&&policy.RequireModeClosure);
end
function point=loadPoint(id)
assert(strcmp(RoundSHA256_v3(id.path),id.sha256),'AcquirePKBounding:SourceChanged','Immutable anchor changed.');
point=load(id.path,'orbit','report');assert(~isempty(point.orbit)&&point.report.accepted);
assert(numel(fieldnames(point.report.acceptance_gates))==9&&all(structfun(@logical,point.report.acceptance_gates)));
assert(isequal(point.orbit.parameter(:),principal()));
end
function atomicResult(file,orbit,report,record,fine)
stage=[tempname(fileparts(file)),'.mat'];save(stage,'orbit','report','record','fine','-v7.3');[ok,msg]=movefile(stage,file);assert(ok,'%s',msg);
end
function epoch=methodEpoch()
names={'AcquirePKBoundingPredictors_v3','PhysicalContinuationCorrection_v3','PeriodicSolutionSolver_v3','RootSolver_v3', ...
 'ValidSidedFiniteDifferenceJacobian_v3','EnergyFamilyResidual_v3','RecordedReturnPolicy_v3','PoincareMap_v3', ...
 'HybridSimulator_v3','EventDetector_v3','QuadrupedPhysicalChart_v3','QuadrupedEnergy_v3','ContactViabilityAudit_v3', ...
 'GuardInteriorArmingAudit_v3','FlightApexObservable_v3','NumericalRunContext_v3','CompactResearchBranch_v3'};
epoch=cell(size(names));for k=1:numel(names),epoch{k}=struct('name',names{k},'sha256',RoundSHA256_v3(which(names{k})));end
end
function c=odd(x),c=[x(5);x(6);mean(x([7 9]))-mean(x([11 13]));mean(x([8 10]))-mean(x([12 14]))];end
function E=energy(orbit),E=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);end
function p=principal(),p=[10;10;20;20;1;1;0;0;2;.5];end
function id=identity(file),id=struct('path',canonical(file),'sha256',RoundSHA256_v3(file));end
function path=canonical(path),path=char(java.io.File(char(path)).getCanonicalPath());end
function yes=expired(context),s=context.snapshot();yes=s.elapsed_seconds>=context.MaxWallSeconds;end
function yes=isBudget(err),yes=contains(err.identifier,'Budget')||contains(err.identifier,'Deadline');end
function out=exception(err),out=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function value=utc(),value=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));end
