function state=AcquireBoundingAmplitude_v3(options)
%ACQUIREBOUNDINGAMPLITUDE_V3 Continue admitted B predictors to signed selectors.
% Every new physical point is accepted only by PeriodicSolutionSolver_v3 via
% PhysicalContinuationCorrection_v3. A secant is a numerical predictor, not
% derivative evidence. Amplitude sampling supplies no PK attachment theorem.
if nargin<1,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
campaign=fullfile(root,'Research_v3','PKBounding','Campaign_20261106');
o=struct('SourceFiles',{{fullfile(campaign,'B_reflected_attempt_00006.mat'), ...
 fullfile(campaign,'B_reflected_amp_minus_attempt_00010.mat')}}, ...
 'OutputFolder',fullfile(root,'Research_v3','PKBounding','Shrinking_B_20261106'), ...
 'Targets',[.60 .55 .50 .45 .40 .35 .30 .25 .20 .15 .10 .075 .05 .025 .0125], ...
 'MaxWallSeconds',900,'MaxPointWallSeconds',240,'MaxAttempts',Inf,'MaxIterations',30,'RunContext',[], ...
 'Resume',true,'RecoveryReason','','MaximumRecoveryDepth',6,'MinimumAmplitudeStep',1e-4, ...
 'StartFromAdmittedBase',false,'PrepareOnly',false, ...
 'RegisteredScale',[],'RegisteredScaleSource',[], ...
 'AcquisitionIntegration',struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001));
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'AcquireBoundingAmplitude_v3:Option','Unknown option %s.',key{1});
 o.(key{1})=options.(key{1});
end
validateattributes(o.Targets,{'numeric'},{'row','real','finite','nonempty'});
assert(all(o.Targets~=0)&&all(sign(o.Targets)==sign(o.Targets(1)))&& ...
 (all(diff(o.Targets)<0)||all(diff(o.Targets)>0)), ...
 'AcquireBoundingAmplitude_v3:Targets','Register strictly monotone targets on one nonzero signed-amplitude side.');
validateattributes(o.MaxWallSeconds,{'numeric'},{'scalar','finite','positive'});
validateattributes(o.MaxPointWallSeconds,{'numeric'},{'scalar','finite','positive'});
validateattributes(o.MaxAttempts,{'numeric'},{'scalar','positive'});
validateattributes(o.MaxIterations,{'numeric'},{'scalar','integer','positive','finite'});
assert(isinf(o.MaxAttempts)||o.MaxAttempts==floor(o.MaxAttempts),'AcquireBoundingAmplitude_v3:MaxAttempts','Use an integer attempt count or Inf.');
validateattributes(o.MaximumRecoveryDepth,{'numeric'},{'scalar','integer','nonnegative'});
validateattributes(o.MinimumAmplitudeStep,{'numeric'},{'scalar','finite','positive'});
validateattributes(o.StartFromAdmittedBase,{'logical'},{'scalar'});
validateattributes(o.PrepareOnly,{'logical'},{'scalar'});
if ~isempty(o.RegisteredScale)
 validateattributes(o.RegisteredScale,{'numeric'},{'vector','real','finite','positive'});
 o.RegisteredScale=o.RegisteredScale(:);
end
validateScaleSource(o.RegisteredScale,o.RegisteredScaleSource);
assert(iscell(o.SourceFiles)&&numel(o.SourceFiles)==2,'AcquireBoundingAmplitude_v3:Sources','Supply two ordered admitted source files.');
o.SourceFiles=o.SourceFiles(:).';
assert(startsWith(canonical(o.OutputFolder),[canonical(root),filesep]), ...
 'AcquireBoundingAmplitude_v3:Scope','Output must stay under SLIP_Quadruped_v3.');
context=o.RunContext;
if isempty(context),context=NumericalRunContext_v3(['B-amplitude-',char(java.util.UUID.randomUUID())],o.MaxWallSeconds);
else,assert(isa(context,'NumericalRunContext_v3')&&isscalar(context),'AcquireBoundingAmplitude_v3:Context','Expected one shared native context.');end
context.check();
if ~o.PrepareOnly&&~isfolder(o.OutputFolder),mkdir(o.OutputFolder);end
checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');
sources=cellfun(@identity,o.SourceFiles,'UniformOutput',false);
epoch=methodEpoch();
if isfile(checkpoint)
 assert(o.Resume,'AcquireBoundingAmplitude_v3:Existing','Resume the existing ledger or choose another output folder.');
 saved=load(checkpoint,'state');state=saved.state;
 assert(isequaln(state.configuration.source_pair,sources),'AcquireBoundingAmplitude_v3:SourceChanged','Initial source identities are immutable.');
 assert(isequaln(state.configuration.targets,o.Targets),'AcquireBoundingAmplitude_v3:TargetChanged','Registered targets cannot be silently changed on resume.');
 assert(strcmp(state.configuration.root,canonical(root)),'AcquireBoundingAmplitude_v3:Owner','Checkpoint belongs to another tree.');
 assert(state.configuration.maximum_recovery_depth==o.MaximumRecoveryDepth&& ...
    state.configuration.minimum_amplitude_step==o.MinimumAmplitudeStep, ...
    'AcquireBoundingAmplitude_v3:RecoveryContract','Registered recovery/selector limits cannot silently change on resume.');
 if ~isempty(o.RegisteredScale)
  assert(isequaln(o.RegisteredScale,state.configuration.metric_scale), ...
   'AcquireBoundingAmplitude_v3:MetricChanged','A resumed phase cannot replace its registered metric.');
 end
 if ~isempty(o.RegisteredScaleSource)
  assert(isfield(state.configuration,'metric_source')&&isequaln(state.configuration.metric_source,o.RegisteredScaleSource), ...
   'AcquireBoundingAmplitude_v3:MetricSourceChanged','A resumed phase cannot replace its metric source.');
 end
 if isfield(state.configuration,'metric_source')
  validateScaleSource(state.configuration.metric_scale,state.configuration.metric_source);
 end
 if ~isequaln(state.invocations{end}.method_epoch,epoch)
  assert(~isempty(o.RecoveryReason),'AcquireBoundingAmplitude_v3:EpochChanged','Record a recovery reason for a changed numerical method epoch.');
 end
 state.resume_count=state.resume_count+1;
else
 state=initialize(root,o,sources,context);
end
invocation=struct('start_utc',utc(),'context_identity',context.Identity,'method_epoch',{epoch}, ...
 'operational_max_wall_seconds',o.MaxWallSeconds,'max_attempts',o.MaxAttempts, ...
 'per_point_max_wall_seconds',o.MaxPointWallSeconds, ...
 'max_iterations',o.MaxIterations, ...
 'start_from_admitted_base',o.StartFromAdmittedBase, ...
 'recovery_reason',o.RecoveryReason,'acquisition_integration',o.AcquisitionIntegration, ...
 'allocation_scope','Operational invocation limit; not a physical endpoint or scientific completion.');
state.invocations{end+1}=invocation;invocationIndex=numel(state.invocations);
blockedFrontier=strcmp(state.status,'unresolved_amplitude_chart_frontier')&&isempty(o.RecoveryReason);
state.status='running_scientifically_incomplete';
if ~isempty(state.inflight)
 pending=state.inflight;
 if isfile(pending.result_file)
  recovered=load(pending.result_file,'record');
  assert(strcmp(recovered.record.attempt_id,pending.attempt_id)&& ...
    isequaln(recovered.record.source_pair,pending.source_pair)&&isequaln(recovered.record.job,pending.job), ...
    'AcquireBoundingAmplitude_v3:InFlight','In-flight result belongs to another attempt/source/selector.');
  state=commit(state,recovered.record,o);
  state.interruptions{end+1}=struct('utc',utc(),'kind','committed-atomic-result-after-interruption','attempt_id',pending.attempt_id);
 else
  state.queue=[{pending.job},state.queue];
  state.interruptions{end+1}=struct('utc',utc(),'kind','interrupted-attempt-requeued','attempt_id',pending.attempt_id);
 end
 state.inflight=[];
end
blockedFrontier=blockedFrontier||(strcmp(state.status,'unresolved_amplitude_chart_frontier')&&isempty(o.RecoveryReason));
if o.PrepareOnly
 state.prepared_job=[];
 if ~isempty(state.queue)
  [~,frame,record]=correct(state,state.queue{1},o,context,'prepare-only','',true);
  state.prepared_job=struct('frame',frame,'record',record);
 end
 state.status='prepared_amplitude_correction_no_maps';state.actual_maps_executed=0;state.files_written=false;return
end
store();attempts=0;
defaultIntegration=struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001);
if ~isequaln(o.AcquisitionIntegration,defaultIntegration)
 assert(~isempty(o.RecoveryReason),'AcquireBoundingAmplitude_v3:ProfileReason','Record a reason for a different acquisition profile.');
 profileFile=fullfile(o.OutputFolder,sprintf('profile_control_invocation_%03d.mat',invocationIndex));
 qualification=ValidateAcquisitionProfile_v3(state.pair{2}.path,o.AcquisitionIntegration, ...
  struct('RunContext',context,'OutputFile',profileFile,'MaxPointWallSeconds',o.MaxPointWallSeconds));
 state.invocations{invocationIndex}.profile_control=identity(profileFile);
 state.invocations{invocationIndex}.profile_control_passed=qualification.passed;store();
end
if blockedFrontier
 state.status='unresolved_amplitude_chart_frontier';state.invocations{invocationIndex}.end_utc=utc();
 store();writeStatus(state,o.OutputFolder);return
end
while ~isempty(state.queue)&&attempts<o.MaxAttempts
 try
  context.check();
 catch err
  state.status='resource_interruption_resumable';state.last_failure=exception(err);break
 end
 job=state.queue{1};state.queue(1)=[];
 attemptId=sprintf('attempt_%06d',state.next_attempt);state.next_attempt=state.next_attempt+1;
 resultFile=fullfile(o.OutputFolder,[attemptId,'.mat']);
 assert(~isfile(resultFile),'AcquireBoundingAmplitude_v3:Overwrite','An immutable attempt result already exists.');
 state.inflight=struct('attempt_id',attemptId,'job',job,'source_pair',{state.pair},'result_file',resultFile);
 store();before=context.snapshot();
 fprintf('[B amplitude] START %s target=%.12g depth=%d\n',attemptId,job.target,job.recovery_depth);
 try
  [orbit,report,record]=correct(state,job,o,context,attemptId,resultFile);
 catch err
  orbit=[];report=struct();record=struct('attempt_id',attemptId,'job',job, ...
   'accepted',false,'status','exception','failure',exception(err),'result_file',resultFile, ...
   'source_pair',{state.pair},'base_amplitude',state.last_amplitude, ...
   'resource_interruption',isBudget(err)||expired(context));
 end
 record.invocation_index=invocationIndex;record.utc=utc();record.method_epoch=epoch;
 record.method_epoch_unchanged=isequaln(epoch,methodEpoch());
 if record.accepted&&~record.method_epoch_unchanged,record.status='admitted_during_changed_source_epoch_requires_fresh_replay';end
 after=context.snapshot();record.actual_map_attempts=after.map_attempts-before.map_attempts;
 record.shared_context_snapshot=after;
 wrapper=struct('points',struct('orbit',orbit,'report',report));
 [retained,storageAudit]=CompactResearchBranch_v3(wrapper);
 orbit=retained.points.orbit;report=retained.points.report;record.storage_policy=storageAudit;
 assertContextFree(record,0);assertContextFree(report,0);assertContextFree(orbit,0);
 atomicResult(resultFile,orbit,report,record);
 state=commit(state,record,o);state.inflight=[];
 attempts=attempts+1;store();
 fprintf('[B amplitude] END %s accepted=%d status=%s maps=%d\n',attemptId,record.accepted,record.status,record.actual_map_attempts);
 if record.resource_interruption,state.status='resource_interruption_resumable';break;end
 if strcmp(state.status,'unresolved_amplitude_chart_frontier'),break;end
end
state.amplitude_targets_completed=all(state.achieved);
state.scientific_attachment_completed=false;state.scientific_target_completed=false;
if state.amplitude_targets_completed,state.status='registered_amplitude_samples_completed_attachment_unresolved';
elseif strcmp(state.status,'running_scientifically_incomplete'),state.status='action_interruption_resumable';end
state.invocations{invocationIndex}.end_utc=utc();store();writeStatus(state,o.OutputFolder);
 function store()
  state.last_run_context=context.snapshot();
  atomicState(checkpoint,state);
 end
end

function state=initialize(root,o,sources,context)
a=loadPoint(sources{1});b=loadPoint(sources{2});p=principal();
context.check();
assert(isequal(a.orbit.parameter(:),p)&&isequal(b.orbit.parameter(:),p), ...
 'AcquireBoundingAmplitude_v3:PrincipalParameter','The physical parameter vector must equal the registered principal target.');
assert(isequal(a.orbit.initial_mode,b.orbit.initial_mode),'AcquireBoundingAmplitude_v3:Mode','The secant pair requires an explicit same-mode overlap.');
[policyA,evidenceA]=policyOf(a.report);[policyB,evidenceB]=policyOf(b.report);
assert(isequaln(policySettings(policyA),policySettings(policyB)),'AcquireBoundingAmplitude_v3:Policy','Source policies differ; an explicit section transition is required.');
family=familyAt(a.orbit,policyA,context,o.AcquisitionIntegration);
ua=family.packState(a.orbit.initial_state);ub=family.packState(b.orbit.initial_state);
Ea=energy(a.orbit);Eb=energy(b.orbit);scale=max(1,abs([ua;Ea]));
if ~isempty(o.RegisteredScale)
 assert(numel(o.RegisteredScale)==numel(scale),'AcquireBoundingAmplitude_v3:ScaleDimension', ...
  'The inherited metric must have one scale per independent [u;E] coordinate.');
 scale=o.RegisteredScale;
end
Aa=amplitude(a.orbit);Ab=amplitude(b.orbit);
direction=sign(Ab-Aa);side=sign(Aa);
assert(abs(Ab-Aa)>1e-10&&side~=0&&sign(Ab)==side&&all(sign(o.Targets)==side)&& ...
 direction*(o.Targets(1)-Ab)>0&&all(direction*diff(o.Targets)>0), ...
 'AcquireBoundingAmplitude_v3:Orientation','The ordered admitted source pair and targets must continue monotonically on the same nonzero signed-amplitude side.');
[va,phaseA]=FlightApexObservable_v3(a.orbit);[vb,phaseB]=FlightApexObservable_v3(b.orbit);
assert(phaseA.resolved&&phaseB.resolved&&va>=-1e-8&&vb>=-1e-8, ...
 'AcquireBoundingAmplitude_v3:ForwardDomain','Resolve the nonnegative reference-flight apex velocity before starting this chain.');
queue=cell(1,numel(o.Targets));
for k=1:numel(queue),queue{k}=struct('target',o.Targets(k),'registered_level',k,'recovery_depth',0,'kind','registered-target','recovery_reason','');end
state=struct('schema','native-bounding-amplitude-acquisition-v1','status','initialized', ...
 'configuration',struct('root',canonical(root),'source_pair',{sources},'targets',o.Targets, ...
 'physical_parameter',p,'symmetry','left-right','coordinate_indices',family.CoordinateIndices, ...
 'metric_scale',scale,'metric_definition','norm((w_next-w_base)./registered_scale,2), w=[u;E]', ...
 'predictor_radius',.08,'base_radius',.12,'selector_tolerance',1e-8, ...
 'selector_definition','alpha_BL-alpha_FL at the declared native section; not a flight-posture suffix', ...
 'forward_velocity_observable','FlightApexObservable_v3 reference flight; signed velocity at its recorded maximum-height phase', ...
 'forward_velocity_boundary_tolerance',1e-8,'source_reference_flight_velocities',[va,vb], ...
 'source_reference_flight_phase_matches',{{phaseA,phaseB}}, ...
 'maximum_recovery_depth',o.MaximumRecoveryDepth,'minimum_amplitude_step',o.MinimumAmplitudeStep, ...
 'source_policy_evidence',{{evidenceA,evidenceB}},'source_coordinate_pair',[ua,ub], ...
 'source_energy_pair',[Ea,Eb],'source_amplitude_pair',[Aa,Ab], ...
 'signed_amplitude_side',side,'signed_amplitude_direction',direction), ...
 'pair',{sources},'queue',{queue},'achieved',false(size(o.Targets)), ...
 'records',{{}},'frontiers',{{}},'interruptions',{{}},'invocations',{{}}, ...
 'inflight',[],'next_attempt',1,'resume_count',0,'last_amplitude',Ab, ...
 'scientific_attachment_completed',false,'scientific_target_completed',false, ...
 'component_identity',['local-principal-bilateral-source-pair-',sources{1}.sha256(1:12),'-',sources{2}.sha256(1:12)], ...
 'component_scope','Adjacent admitted samples from the recorded principal B source pair; global component identity and PK ancestry remain unresolved.');
if ~isempty(o.RegisteredScale)
 state.configuration.metric_registration='Explicit immutable caller metric; default initial-state metric was not substituted.';
 if ~isempty(o.RegisteredScaleSource),state.configuration.metric_source=o.RegisteredScaleSource;end
end
end

function validateScaleSource(scale,source)
if isempty(source),return;end
assert(~isempty(scale)&&isstruct(source)&&isscalar(source)&&all(isfield(source,{'path','sha256'})), ...
 'AcquireBoundingAmplitude_v3:ScaleSource','An inherited metric needs its explicit vector and immutable checkpoint identity.');
assert(isfile(source.path)&&strcmp(RoundSHA256_v3(source.path),source.sha256), ...
 'AcquireBoundingAmplitude_v3:ScaleSourceChanged','The inherited metric checkpoint changed.');
saved=load(source.path,'state');
assert(isfield(saved,'state')&&isfield(saved.state,'configuration')&& ...
 isfield(saved.state.configuration,'metric_scale')&&isequaln(saved.state.configuration.metric_scale(:),scale(:)), ...
 'AcquireBoundingAmplitude_v3:ScaleSourceMismatch','The supplied scale does not equal the source checkpoint metric.');
end

function [orbit,report,record]=correct(state,job,o,context,attemptId,resultFile,prepareOnly)
if nargin<7,prepareOnly=false;end
first=loadPoint(state.pair{1});second=loadPoint(state.pair{2});base=second.orbit;
p=principal();assert(isequal(first.orbit.parameter(:),p)&&isequal(base.parameter(:),p));
assert(isequal(first.orbit.initial_mode,base.initial_mode),'AcquireBoundingAmplitude_v3:ModeBoundary','A new mode needs a separately justified chart transition.');
[policy,policyEvidence]=policyOf(second.report);family=familyAt(base,policy,context,o.AcquisitionIntegration);
assert(isequal(family.CoordinateIndices,state.configuration.coordinate_indices),'AcquireBoundingAmplitude_v3:ChartBoundary','Independent coordinates changed; rephase/rechart explicitly.');
wa=[family.packState(first.orbit.initial_state);energy(first.orbit)];
wb=[family.packState(base.initial_state);energy(base)];
Aa=amplitude(first.orbit);Ab=amplitude(base);denominator=Ab-Aa;
assert(abs(denominator)>1e-10,'AcquireBoundingAmplitude_v3:AmplitudeFold','The amplitude secant lost a regular selector; use arclength in a neighboring chart.');
predictor=wb+(job.target-Ab)/denominator*(wb-wa);secantPredictor=predictor;
predictorKind='two-admitted-point-secant';progressRefusal='';retainedProgress=[];retainedKind='';
if isfield(job,'progress_source')
 progressId=job.progress_source;
 assert(strcmp(RoundSHA256_v3(progressId.path),progressId.sha256),'AcquireBoundingAmplitude_v3:ProgressChanged','Retained correction progress changed.');
 progress=load(progressId.path,'report','record');[candidate,candidateKind]=progressCandidate(progress.report);
 if isequaln(progress.record.source_pair,state.pair)&&numel(candidate)==numel(wb)&&all(isfinite(candidate(:))) ...
    &&progress.record.job.target==job.target&&norm((candidate(:)-wb)./state.configuration.metric_scale)<=state.configuration.base_radius
  predictor=candidate(:);predictorKind=candidateKind;retainedProgress=candidate(:);retainedKind=candidateKind;
 else
  progressRefusal='Retained progress failed source/target/dimension/base-neighborhood checks; no progress was inherited.';
 end
end
scale=state.configuration.metric_scale;
rootStart=predictor;rootStartKind=predictorKind;
if o.StartFromAdmittedBase
 predictor=secantPredictor;predictorKind='two-admitted-point-secant';
 rootStart=wb;rootStartKind='admitted-base-with-original-secant-locality';
 if ~isempty(retainedProgress)&&norm((retainedProgress-secantPredictor)./scale)>.08
  retainedProgress=[];retainedKind='';progressRefusal='Retained progress lies outside the ORIGINAL secant predictor neighborhood; it is not reused.';
 end
end
normal=zeros(size(wb));normal(family.CoordinateIndices==7)=1;normal(family.CoordinateIndices==11)=-1;
constraint=struct('reference',zeros(size(wb)),'normal',normal,'target',job.target);
locality=struct('predictor',predictor,'base',wb,'scale',scale,'predictor_radius',.08,'base_radius',.12);
progressFrameChecked=false;progressFrameVerified=false;
if o.StartFromAdmittedBase&&~isempty(retainedProgress)
 progressFrameChecked=true;
 if retainedFrameMatches(progress,state,secantPredictor,locality,constraint,[p;wb(end)],base.initial_mode)
  rootStart=retainedProgress;rootStartKind=['verified-retained-',retainedKind];progressFrameVerified=true;
 else
  retainedProgress=[];retainedKind='';progressRefusal='Retained progress failed its original selector/locality/parameter/mode/method provenance checks; admitted base is used.';
 end
end
record=struct('attempt_id',attemptId,'job',job,'source_pair',{state.pair},'result_file',resultFile, ...
 'accepted',false,'status','prepared','base_amplitude',Ab,'requested_amplitude',job.target, ...
 'predictor',predictor,'original_secant_predictor',secantPredictor,'predictor_kind',predictorKind, ...
 'root_start_coordinates',rootStart,'root_start_kind',rootStartKind,'start_from_admitted_base',o.StartFromAdmittedBase, ...
 'verified_retained_progress_coordinates',retainedProgress,'verified_retained_progress_kind',retainedKind, ...
 'retained_progress_original_frame_checked',progressFrameChecked,'retained_progress_original_frame_verified',progressFrameVerified, ...
 'progress_seed_refusal',progressRefusal,'base_coordinates',wb,'registered_scale',scale, ...
 'constraint',constraint,'locality',locality,'policy_evidence',policyEvidence, ...
 'energy_pivot_state_index',family.CoordinateIndices(family.EnergyPivot), ...
 'derivative_certificate_claimed',false,'paper_qualified',false, ...
 'attachment_evidence','unassessed; signed section amplitude alone does not identify a PK attachment', ...
 'legacy_family_identity','BG/BE correspondence unresolved','resource_interruption',false);
orbit=[];report=struct();
if any(~isfinite(predictor))||norm((predictor-wb)./scale)>.12
 record.status='predictor_outside_registered_neighborhood';return
end
if o.StartFromAdmittedBase
 assert(norm((rootStart-locality.predictor)./scale)<=locality.predictor_radius&& ...
  norm((rootStart-locality.base)./scale)<=locality.base_radius, ...
  'AcquireBoundingAmplitude_v3:BaseOutsideOriginalLocality','Admitted-base start leaves the ORIGINAL secant predictor neighborhood.');
end
context.check();budget=context.snapshot();remaining=max(.001,context.MaxWallSeconds-budget.elapsed_seconds);
solver=RootSolver_v3(struct('Algorithm','newton','UseBroyden',true,'OptimalityTolerance',1e-14,'StepTolerance',1e-13, ...
 'FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10,'MaxIterations',o.MaxIterations, ...
 'MaxFunctionEvaluations',2000,'MaxWallSeconds',min(o.MaxPointWallSeconds,remaining), ...
 'RunContext',context,'StateScale',scale,'InitialTrustRadius',.03,'MaximumTrustRadius',.08, ...
 'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
if prepareOnly
 report=struct('root_start_coordinates',rootStart,'constraint',constraint,'locality',locality, ...
  'solver_configuration',struct('constructed',true,'state_scale',solver.StateScale, ...
   'maximum_iterations',solver.MaxIterations,'function_tolerance',solver.FunctionTolerance, ...
   'residual_acceptance_tolerance',solver.ResidualAcceptanceTolerance,'inherited_context_unchanged',solver.RunContext==context));
 record.status='prepared-no-maps';return
end
service=struct('RunContext',context,'TraceFailure',false,'Symmetry','left-right', ...
 'ReplayIntegration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005));
[coordinates,info]=PhysicalContinuationCorrection_v3(family,rootStart,[p;wb(end)],base.initial_mode,solver,11,constraint,service,locality);
report=info.periodic_solution_report;orbit=info.orbit;
record.status=report.status;record.final_coordinates=coordinates;
[record.resumable_progress_coordinates,record.resumable_progress_kind]=progressCandidate(report);
record.resource_interruption=contains(lower(report.status),'budget')||expired(context);
record.accepted=report.accepted;
if record.accepted
 assert(isequal(orbit.parameter(:),p));
 assert(numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates)));
 actual=[family.packState(orbit.initial_state);energy(orbit)];
 record.actual_amplitude=amplitude(orbit);record.selector_residual=record.actual_amplitude-job.target;
 record.scaled_adjacency_distance=norm((actual-wb)./scale);
 record.scaled_predictor_correction=norm((actual-predictor)./scale);
 assert(abs(record.selector_residual)<=1e-8&&record.scaled_adjacency_distance<=.12&&record.scaled_predictor_correction<=.08, ...
  'AcquireBoundingAmplitude_v3:Locality','Shared-admitted root failed the registered selector/adjacency contract.');
 record.full_closure=report.full_closure;record.full_closure_residual=report.full_closure_residual;
 record.native_label=char(report.classification.validated_gait_type);
 record.posture_label=char(report.classification.canonical_point_label);
 record.primitive_flight_count=report.classification.primitive_flight_count;
 record.per_flight_postures=report.classification.all_per_flight_postures;
 record.energy=actual(end);record.period=orbit.period;record.section_velocity=orbit.initial_state(2);
 speed=OrbitSpeed_v3(orbit);record.mean_signed_velocity=speed.mean_signed_velocity;
 [record.matched_flight_apex_velocity,record.phase_match]=FlightApexObservable_v3(orbit);
 record.forward_domain_eligible=record.phase_match.resolved&&record.matched_flight_apex_velocity>=-1e-8;
 record.physical_margins=orbit.minimum_physical_margins;
 classification=report.classification;initial=classification.initial_state_pattern;cycle=classification.cycle_synchronization;
 record.bilateral_family_audit=struct('initial_hind_pair_synchronized',initial.hind_pair_synchronized, ...
  'initial_fore_pair_synchronized',initial.fore_pair_synchronized, ...
  'cycle_hind_pair_synchronized',cycle.hind_pair_synchronized,'cycle_fore_pair_synchronized',cycle.fore_pair_synchronized, ...
  'hind_raw_angle_error',cycle.hind_pair_asymmetry,'fore_raw_angle_error',cycle.fore_pair_asymmetry, ...
  'hind_raw_rate_error',cycle.hind_pair_rate_asymmetry,'fore_raw_rate_error',cycle.fore_pair_rate_asymmetry, ...
  'hind_mode_mismatch',cycle.hind_pair_mode_mismatch,'fore_mode_mismatch',cycle.fore_pair_mode_mismatch, ...
  'sample_count',cycle.sample_count,'scope',cycle.numerical_scope);
 record.bilateral_family_eligible=initial.hind_pair_synchronized&&initial.fore_pair_synchronized&& ...
  cycle.hind_pair_synchronized&&cycle.fore_pair_synchronized;
 record.bounding_family_eligible=record.bilateral_family_eligible; % Compatibility alias; the label is not an admission gate.
 record.naming_qualification=struct('native_label',record.native_label,'canonical_point_label',record.posture_label, ...
  'canonical_label_qualified',classification.canonical_label_qualified,'status',classification.status, ...
  'reason',classification.reason,'flight_count_certain',classification.flight_count_certain, ...
  'scope','Naming/flight/posture changes remain separate from bilateral physical-family continuation.');
 if ~record.bilateral_family_eligible,record.status='admitted_outside_bilateral_family_frontier';end
 if ~record.forward_domain_eligible,record.status='admitted_forward_zero_bracket_requires_localization';end
else
 record.failure=firstFailure(report);
end
end

function yes=retainedFrameMatches(progress,state,secant,locality,constraint,reference,mode)
yes=false;record=progress.record;report=progress.report;
if ~isfield(record,'original_secant_predictor')||~isfield(record,'predictor')|| ...
 ~isfield(record,'invocation_index')||~isfield(record,'method_epoch')||~isfield(report,'provenance')||~isfield(report,'seed'),return;end
index=record.invocation_index;
if ~isscalar(index)||index~=floor(index)||index<1||index>numel(state.invocations),return;end
if ~isequaln(record.method_epoch,state.invocations{index}.method_epoch)|| ...
 ~isequaln(record.original_secant_predictor,secant)||~isequal(logical(report.seed.mode(:)),logical(mode(:))),return;end
frame=report.provenance;
if ~all(isfield(frame,{'origin','active_parameter_index','reference_parameter','constraint','locality'})),return;end
saved=frame.locality;
if ~all(isfield(saved,{'predictor','base','scale','predictor_radius','base_radius'})),return;end
yes=strcmp(frame.origin,'shared-production-continuation')&&frame.active_parameter_index==11&& ...
 isequaln(frame.reference_parameter,reference)&&isequaln(frame.constraint,constraint)&& ...
 isequaln(saved.predictor,record.predictor)&&isequaln(saved.base,locality.base)&&isequaln(saved.scale,locality.scale)&& ...
 saved.predictor_radius==locality.predictor_radius&&saved.base_radius==locality.base_radius;
end

function state=commit(state,record,o)
if any(cellfun(@(x)strcmp(x.attempt_id,record.attempt_id),state.records)),return;end
record.result_identity=identity(record.result_file);state.records{end+1}=record;
job=record.job;
if record.accepted&&field(record,'bilateral_family_eligible',field(record,'bounding_family_eligible',false))&&field(record,'method_epoch_unchanged',false)&&field(record,'forward_domain_eligible',false)
 state.pair={state.pair{2},record.result_identity};state.last_amplitude=record.actual_amplitude;
 if abs(record.actual_amplitude-state.configuration.targets(job.registered_level))<=1e-8,state.achieved(job.registered_level)=true;end
 return
end
if record.resource_interruption
 retry=job;retry.recovery_reason='Resume the interrupted target with the same physical model/selector and retained finite unadmitted progress.';
 if ~isempty(field(record,'resumable_progress_coordinates',[])),retry.progress_source=record.result_identity;end
 state.queue=[{retry},state.queue];return
end
gap=record.base_amplitude-job.target;
if ~record.accepted&&job.recovery_depth<o.MaximumRecoveryDepth&&abs(gap)/2>=o.MinimumAmplitudeStep
 midpoint=job;midpoint.target=job.target+gap/2;midpoint.recovery_depth=job.recovery_depth+1;
 midpoint.kind='registered-midpoint-recovery';midpoint.recovery_reason=['Smaller signed selector after ',record.status,'; original registered target retained.'];
 if isfield(midpoint,'progress_source'),midpoint=rmfield(midpoint,'progress_source');end
 retry=job;retry.recovery_depth=job.recovery_depth+1;retry.recovery_reason='Retry original target after a separately admitted midpoint updates the secant.';
 if isfield(retry,'progress_source'),retry=rmfield(retry,'progress_source');end
 state.queue=[{midpoint,retry},state.queue];
else
 state.queue=[{job},state.queue];state.frontiers{end+1}=struct('job',job,'last_attempt',record.result_identity, ...
  'scope','Unresolved numerical/selector chart frontier, not a terminal component or nonexistence certificate.');
 state.status='unresolved_amplitude_chart_frontier';
end
end

function result=loadPoint(source)
assert(strcmp(RoundSHA256_v3(source.path),source.sha256),'AcquireBoundingAmplitude_v3:PointChanged','An admitted source point changed.');
result=load(source.path,'orbit','report');assert(isfield(result,'orbit')&&~isempty(result.orbit)&&result.report.accepted, ...
 'AcquireBoundingAmplitude_v3:Admission','A saved source must include an actually accepted shared-service orbit/report.');
assert(numel(fieldnames(result.report.acceptance_gates))==9&&all(structfun(@logical,result.report.acceptance_gates)));
end
function family=familyAt(orbit,policy,context,integration)
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
 HybridSimulator_v3(integration),policy, ...
 struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64,'MaxCycleEvents',1000));
base=PeriodicOrbitResidual_v3(map,orbit.initial_state);
family=EnergyFamilyResidual_v3(base,orbit.initial_state,orbit.initial_mode,orbit.parameter,struct('Symmetry','left-right'));
end
function [policy,evidence]=policyOf(report)
[policy,evidence]=RecordedReturnPolicy_v3(report);if evidence.complete,return;end
declared=field(report,'correction_return_policy',[]);
assert(isa(declared,'BLMarkedApexReturnPolicy_v3')&&isscalar(declared), ...
 'AcquireBoundingAmplitude_v3:Policy','No complete actual configured policy object is available.');
required={'Name';'BLTouchdownsPerReturn';'RequireModeClosure';'LookaheadMaxTime';'LookaheadMaxEvents';'TimeTolerance'};
assert(isequal(sort(properties(declared)),sort(required)));
policy=declared;evidence=struct('complete',true,'source_path','report.correction_return_policy', ...
 'configuration',policySettings(declared),'reason','Explicit complete actual policy object; no policy name/default inferred.');
end
function settings=policySettings(policy)
settings=struct('source_class',class(policy));keys=properties(policy);
for k=1:numel(keys),settings.(keys{k})=policy.(keys{k});end
end
function p=principal(),p=[10;10;20;20;1;1;0;0;2;.5];end
function E=energy(orbit),E=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);end
function A=amplitude(orbit),A=orbit.initial_state(7)-orbit.initial_state(11);end
function out=identity(file)
assert(isfile(file),'AcquireBoundingAmplitude_v3:MissingFile','Missing source %s.',file);
d=dir(file);out=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);
end
function epoch=methodEpoch()
names={'AcquireBoundingAmplitude_v3','PhysicalContinuationCorrection_v3','ContinuationAdmissionResidual_v3', ...
 'PeriodicSolutionSolver_v3','RootSolver_v3','EnergyFamilyResidual_v3','ValidSidedFiniteDifferenceJacobian_v3', ...
 'PoincareMap_v3','HybridSimulator_v3','EventDetector_v3','Quadrupedal_Dynamics_v3','CompactResearchBranch_v3','ValidateAcquisitionProfile_v3'};
epoch=cell(size(names));for k=1:numel(names),epoch{k}=identity(which(names{k}));end
end
function yes=expired(context),s=context.snapshot();yes=s.elapsed_seconds>=s.max_wall_seconds;end
function yes=isBudget(err)
yes=contains(err.identifier,'Budget')||contains(err.identifier,'Deadline');
for k=1:numel(err.cause),yes=yes||isBudget(err.cause{k});end
end
function value=firstFailure(report)
value=struct('identifier','','message',report.status);
for key={'primary_failure','replay_failure','finalization_failure'}
 candidate=field(report,key{1},struct());if isfield(candidate,'message')&&~isempty(candidate.message),value=candidate;return;end
end
end
function [coordinates,kind]=progressCandidate(report)
coordinates=[];kind='';solver=field(report,'solver',struct());
for key={'lastAcceptedIterate','lastFiniteEvaluatedBase'}
 row=field(solver,key{1},struct());candidate=field(row,'coordinates',[]);
 if ~isempty(candidate)&&all(isfinite(candidate(:)))&&field(row,'valid',false)
  coordinates=candidate(:);
  kind=['retained-',key{1},'-physical-admission-not-established'];return
 end
end
end
function out=exception(err),out=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function value=field(s,key,fallback),value=fallback;if isstruct(s)&&isfield(s,key),value=s.(key);end,end
function path=canonical(path),path=char(java.io.File(path).getCanonicalPath());end
function value=utc(),value=char(datetime('now','TimeZone','UTC'));end
function atomicState(file,state)
stage=[file,'.stage_',char(java.util.UUID.randomUUID()),'.mat'];clean=onCleanup(@()remove(stage));
save(stage,'state','-v7.3');readback=load(stage,'state');
assert(isequaln(readback.state.configuration,state.configuration)&&readback.state.next_attempt==state.next_attempt);
movefile(stage,file,'f');
end
function atomicResult(file,orbit,report,record)
stage=[file,'.stage_',char(java.util.UUID.randomUUID()),'.mat'];clean=onCleanup(@()remove(stage));
save(stage,'orbit','report','record','-v7.3');readback=load(stage,'report','record');
assert(strcmp(readback.record.attempt_id,record.attempt_id)&&readback.record.accepted==record.accepted);
if record.accepted,assert(isequaln(readback.report.full_closure_residual,report.full_closure_residual)&&all(structfun(@logical,readback.report.acceptance_gates)));end
assertContextFree(readback,0);movefile(stage,file,'f');
end
function remove(file),if isfile(file),delete(file);end,end
function assertContextFree(value,depth)
assert(depth<80,'AcquireBoundingAmplitude_v3:EvidenceDepth','Unexpected cyclic evidence graph.');
assert(~isa(value,'NumericalRunContext_v3'),'AcquireBoundingAmplitude_v3:LiveContext','Do not persist a live run context.');
if isstruct(value)
 keys=fieldnames(value);for j=1:numel(value),for k=1:numel(keys),assertContextFree(value(j).(keys{k}),depth+1);end,end
elseif iscell(value)
 for j=1:numel(value),assertContextFree(value{j},depth+1);end
elseif isa(value,'function_handle')
 detail=functions(value);if isfield(detail,'workspace'),assertContextFree(detail.workspace,depth+1);end
elseif isobject(value)&&~isstring(value)&&~isdatetime(value)&&~isduration(value)&&~iscategorical(value)
 keys=properties(value);for j=1:numel(value),for k=1:numel(keys),assertContextFree(value(j).(keys{k}),depth+1);end,end
end
end
function writeStatus(state,folder)
file=fullfile(folder,'status.md');fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid));
fprintf(fid,'# Native bounding amplitude acquisition\n\nStatus: **%s**. Resume count: %d.\n\n',state.status,state.resume_count);
fprintf(fid,'The signed selector is alpha_BL-alpha_FL at the declared native section. These samples establish neither PK attachment nor legacy BG/BE identity, and they are not paper-qualified fine-replay candidates.\n\n');
fprintf(fid,'| Registered amplitude | Sample acquired |\n|---:|:---:|\n');
for k=1:numel(state.configuration.targets),fprintf(fid,'| %.8g | %d |\n',state.configuration.targets(k),state.achieved(k));end
fprintf(fid,'\nLast admitted signed amplitude: %.17g. Pending targets/recoveries: %d. Unresolved frontiers: %d.\n',state.last_amplitude,numel(state.queue),numel(state.frontiers));
fprintf(fid,'Scientific attachment completed: false. Scientific target completed: false.\n');
end
