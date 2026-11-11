function state=AcquireOppositeBoundingSide_v3(options)
%ACQUIREOPPOSITEBOUNDINGSIDE_V3 Unverified odd-sector predictors, shared admission.
% A sign change of the projected B-PK difference is NOT asserted to be a
% system symmetry. All new roots use PeriodicSolutionSolver_v3; fine replays
% are independent. The input PK match is local, not a nearest-family proof.
if nargin<1,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
defaultIntegration=struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001);
o=struct('BoundingSourceFile','','ParentSourceFile','','Targets',[-.05 -.025 -.0125], ...
 'OutputFolder',fullfile(root,'Research_v3','PKBounding','Opposite_B_20261106'), ...
 'RunContext',[],'MaxWallSeconds',900,'MaxPointWallSeconds',240,'MaxAttempts',Inf,'MaxIterations',30, ...
 'Resume',true,'RecoveryReason','','RecoverFrontiers',false,'PrepareOnly',false,'AcquisitionIntegration',defaultIntegration);
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'AcquireOppositeBoundingSide_v3:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
validateattributes(o.Targets,{'numeric'},{'row','real','finite','nonempty'});
assert(all(o.Targets<0)&&all(diff(o.Targets)>0),'AcquireOppositeBoundingSide_v3:Targets','Register negative targets decreasing in absolute amplitude.');
validateattributes(o.MaxWallSeconds,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.MaxPointWallSeconds,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.MaxAttempts,{'numeric'},{'scalar','positive'});
validateattributes(o.MaxIterations,{'numeric'},{'scalar','integer','positive','finite'});
validateattributes(o.RecoverFrontiers,{'logical'},{'scalar'});
validateattributes(o.PrepareOnly,{'logical'},{'scalar'});
if o.RecoverFrontiers,assert(~isempty(o.RecoveryReason),'AcquireOppositeBoundingSide_v3:RecoveryReason','Explicit frontier recovery requires a recorded changed-method/predictor reason.');end
assert(startsWith(canonical(o.OutputFolder),[canonical(root),filesep]),'AcquireOppositeBoundingSide_v3:Scope','Output must remain under v3.');
assert(~o.PrepareOnly||isfile(fullfile(o.OutputFolder,'checkpoint.mat')), ...
 'AcquireOppositeBoundingSide_v3:PrepareOnly','Preparing retained jobs requires an existing immutable source registration.');
assert(isfile(o.ParentSourceFile),'AcquireOppositeBoundingSide_v3:Parent','An independently admitted matched-energy PK file is required.');
parentInput=load(o.ParentSourceFile,'orbit','report','record');
if isempty(o.BoundingSourceFile)
 assert(isfield(parentInput,'record')&&isfield(parentInput.record,'bounding_source'),'AcquireOppositeBoundingSide_v3:BoundingSource','Specify B or use a recorded comparison result.');
 source=parentInput.record.bounding_source;o.BoundingSourceFile=source.path;
 assert(strcmp(RoundSHA256_v3(source.path),source.sha256),'AcquireOppositeBoundingSide_v3:BoundingSourceChanged','Comparison B source changed.');
end
sources={identity(o.BoundingSourceFile),identity(o.ParentSourceFile)};
context=o.RunContext;if isempty(context),context=NumericalRunContext_v3(['opposite-B-',char(java.util.UUID.randomUUID())],o.MaxWallSeconds);end
assert(isa(context,'NumericalRunContext_v3')&&isscalar(context),'AcquireOppositeBoundingSide_v3:Context','Expected one shared owner.');context.check();
if ~isfolder(o.OutputFolder),mkdir(o.OutputFolder);end
checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');epoch=methodEpoch();
if isfile(checkpoint)
 assert(o.Resume,'AcquireOppositeBoundingSide_v3:Existing','Resume the retained ledger.');loaded=load(checkpoint,'state');state=loaded.state;
 assert(isequaln(state.configuration.sources,sources)&&isequaln(state.configuration.targets,o.Targets), ...
  'AcquireOppositeBoundingSide_v3:RegistrationChanged','Source identities and targets are immutable.');
 assert(strcmp(state.configuration.root,canonical(root)),'AcquireOppositeBoundingSide_v3:Owner','Checkpoint belongs to another model tree.');
 if isfield(state,'profile_control'),assert(strcmp(RoundSHA256_v3(state.profile_control.path),state.profile_control.sha256), ...
   'AcquireOppositeBoundingSide_v3:ProfileControlChanged','Registered profile control changed.');end
 assert(isequaln(state.configuration.acquisition_integration,o.AcquisitionIntegration),'AcquireOppositeBoundingSide_v3:ProfileChanged','Registered acquisition profile changed.');
 if ~isequaln(state.invocations{end}.method_epoch,epoch),assert(~isempty(o.RecoveryReason),'AcquireOppositeBoundingSide_v3:Epoch','A changed method requires a recorded recovery reason.');end
 state.resume_count=state.resume_count+1;
else
 profileIdentity=[];
 if ~isequaln(o.AcquisitionIntegration,defaultIntegration)
  assert(~isempty(o.RecoveryReason),'AcquireOppositeBoundingSide_v3:ProfileReason','Record a reason for a changed acquisition profile.');
  profileFile=fullfile(o.OutputFolder,['profile_control_',char(java.util.UUID.randomUUID()),'.mat']);
  ValidateAcquisitionProfile_v3(sources{1}.path,o.AcquisitionIntegration, ...
   struct('RunContext',context,'OutputFile',profileFile,'MaxPointWallSeconds',o.MaxPointWallSeconds));
  profileIdentity=identity(profileFile);
 end
 b=loadPoint(sources{1});pk=loadPoint(sources{2});p=principal();
 assert(isequal(b.orbit.parameter(:),p)&&isequal(pk.orbit.parameter(:),p),'AcquireOppositeBoundingSide_v3:Parameter','Exact principal physical parameters are required.');
 Eb=energy(b.orbit);Ep=energy(pk.orbit);assert(abs(Eb-Ep)<=1e-8,'AcquireOppositeBoundingSide_v3:EnergyMatch','Inputs must be independently matched at the same energy.');
 assert(amplitude(b.orbit)>1e-8&&pk.report.classification.cycle_synchronization.all_four_synchronized&& ...
  b.report.classification.cycle_synchronization.hind_pair_synchronized&&b.report.classification.cycle_synchronization.fore_pair_synchronized, ...
  'AcquireOppositeBoundingSide_v3:Sources','Require positive signed B and synchronized PK.');
 [b,transportB]=strictBLSource(b,'left-right',o,context,'B');
 [pk,transportPK]=strictBLSource(pk,'pronk',o,context,'PK');
 assert(isequal(b.orbit.initial_mode,pk.orbit.initial_mode)&&~any(pk.orbit.initial_mode), ...
  'AcquireOppositeBoundingSide_v3:FlightChartFrontier','The parent-mean/rate predictor needs a common flight chart; constrained stance rates need a separate chart construction.');
 [policyB,~]=policyOf(b.report);[policyPK,~]=policyOf(pk.report);
 assert(isequaln(policySettings(policyB),policySettings(policyPK)),'AcquireOppositeBoundingSide_v3:MarkFrontier','Different BL return occurrences require a separately justified comparison.');
 assert(abs(energy(b.orbit)-energy(pk.orbit))<=1e-8,'AcquireOppositeBoundingSide_v3:TransportEnergy','Transported source energies no longer match.');
 family=familyAt(pk.orbit,policyPK,context,o.AcquisitionIntegration);u=family.packState(pk.orbit.initial_state);E=energy(pk.orbit);
 Cb=odd(b.orbit.initial_state);Cp=odd(pk.orbit.initial_state);difference=Cb-Cp;
 assert(abs(difference(3))>1e-8,'AcquireOppositeBoundingSide_v3:Direction','The source odd sector has no regular signed-angle selector.');
 jobs=cell(1,numel(o.Targets));for k=1:numel(jobs),jobs{k}=struct('kind','acquire','target',o.Targets(k),'level',k);end
 state=struct('schema','native-opposite-bounding-acquisition-v1','status','initialized', ...
  'configuration',struct('root',canonical(root),'sources',{sources},'targets',o.Targets,'physical_parameter',p, ...
   'parent_state',pk.orbit.initial_state,'parent_mode',pk.orbit.initial_mode,'parent_energy',E, ...
   'bounding_state',b.orbit.initial_state,'coordinate_indices',family.CoordinateIndices, ...
   'registered_scale',max(1,abs([u;E])),'parent_means',means(pk.orbit.initial_state), ...
   'source_B_odd_sector',Cb,'source_PK_odd_sector',Cp,'initial_projected_difference',difference, ...
   'transport_B',transportB,'transport_PK',transportPK,'policy_settings',policySettings(policyPK), ...
   'acquisition_integration',o.AcquisitionIntegration,'predictor_radius',.08,'base_radius',.12, ...
   'predictor_scope','Projection and sign change are unverified predictors, not system symmetry, attachment, or invertible phase transport.'), ...
  'parent_source',sourceSummary(pk),'bounding_source',sourceSummary(b),'queue',{jobs},'achieved',false(size(o.Targets)), ...
  'records',{{}},'frontiers',{{}},'invocations',{{}},'inflight',[],'next_attempt',1,'resume_count',0, ...
  'latest_negative',[],'scientific_attachment_completed',false,'scientific_target_completed',false);
 if ~isempty(profileIdentity),state.profile_control=profileIdentity;end
end
state.invocations{end+1}=struct('start_utc',utc(),'method_epoch',{epoch},'context_identity',context.Identity, ...
 'operational_max_wall_seconds',o.MaxWallSeconds,'max_point_wall_seconds',o.MaxPointWallSeconds,'max_attempts',o.MaxAttempts, ...
 'max_iterations',o.MaxIterations, ...
 'acquisition_integration',o.AcquisitionIntegration,'recovery_reason',o.RecoveryReason,'recover_frontiers',o.RecoverFrontiers);
if ~isempty(state.inflight)
 pending=state.inflight;
 if isfile(pending.final_file)
  z=load(pending.final_file,'record');state=commit(state,z.record,identity(pending.final_file));
 elseif isfile(pending.admission_file)
  z=load(pending.admission_file,'record');job=pending.job;
  if z.record.accepted,job.kind='fine-only';job.admission_source=identity(pending.admission_file);
  elseif hasRetainedProgress(z.report)
   job.progress_source=identity(pending.admission_file);
   if ~isfield(state,'retained_admission_progress'),state.retained_admission_progress={};end
   state.retained_admission_progress{end+1}=job.progress_source;
  end
  state.queue=[{job},state.queue];
 else
  state.queue=[{pending.job},state.queue];
 end
 state.inflight=[];
end
if o.RecoverFrontiers
 if ~isfield(state,'recovery_journal'),state.recovery_journal={};end
 added=[];skipped=[];sourcesRequeued={};
 for k=1:numel(state.frontiers)
  frontier=state.frontiers{k};job=frontier.job;
  pending=any(cellfun(@(queued)queued.level==job.level,state.queue));
  if state.achieved(job.level)||pending
   skipped(end+1)=job.level; %#ok<AGROW>
  else
   job.recovery_reason=o.RecoveryReason;job.recovery_frontier=frontier.result;
   state.queue{end+1}=job;added(end+1)=job.level;sourcesRequeued{end+1}=frontier.result; %#ok<AGROW>
  end
 end
 state.recovery_journal{end+1}=struct('utc',utc(),'reason',o.RecoveryReason, ...
  'requeued_levels',added,'skipped_existing_or_completed_levels',skipped,'frontier_sources',{sourcesRequeued}, ...
  'scope','Archived failures remain immutable; at most one pending job per registered level.');
end
for k=1:numel(state.queue),state.queue{k}=attachRecordedProgress(state,state.queue{k});end
if o.PrepareOnly
 state.prepared_jobs=cell(size(state.queue));
 for k=1:numel(state.queue)
  job=state.queue{k};
  if strcmp(job.kind,'fine-only')
   state.prepared_jobs{k}=struct('job',job,'kind','fine-only','actual_maps_executed',0);
  else
   [~,frame,predictor]=correct(state,job,o,context,[],true);
   state.prepared_jobs{k}=struct('job',job,'frame',frame,'predictor',predictor,'actual_maps_executed',0);
  end
 end
 state.status='prepared_opposite_recovery_no_maps';state.actual_maps_executed=0;state.files_written=false;return
end
state.status='running_scientifically_incomplete';attempts=0;store();
if ~isequaln(o.AcquisitionIntegration,defaultIntegration)&&~isfield(state,'profile_control')
 assert(~isempty(o.RecoveryReason),'AcquireOppositeBoundingSide_v3:ProfileReason','Record a reason for a changed acquisition profile.');
 profileFile=fullfile(o.OutputFolder,['profile_control_',char(java.util.UUID.randomUUID()),'.mat']);
 ValidateAcquisitionProfile_v3(sources{1}.path,o.AcquisitionIntegration, ...
  struct('RunContext',context,'OutputFile',profileFile,'MaxPointWallSeconds',o.MaxPointWallSeconds));
 state.profile_control=identity(profileFile);store();
end
while ~isempty(state.queue)&&attempts<o.MaxAttempts
 try
  context.check();
 catch err
  state.status='resource_interruption_resumable';state.last_failure=exception(err);break
 end
 job=state.queue{1};state.queue(1)=[];number=state.next_attempt;state.next_attempt=number+1;
 admissionFile=fullfile(o.OutputFolder,sprintf('opposite_%04d_admission.mat',number));
 finalFile=fullfile(o.OutputFolder,sprintf('opposite_%04d_final.mat',number));
 state.inflight=struct('job',job,'admission_file',admissionFile,'final_file',finalFile);store();
 fprintf('[Opposite B] START target=%.12g kind=%s\n',job.target,job.kind);
 orbit=[];report=struct();record=struct('job',job,'accepted',false,'paper_qualified',false,'resource_interruption',false, ...
  'status','prepared','sources',{sources},'method_epoch',{epoch},'symmetry_claimed',false,'attachment_claimed',false);
 try
  if strcmp(job.kind,'fine-only')
   z=loadPoint(job.admission_source);orbit=z.orbit;report=z.report;loaded=load(job.admission_source.path,'record');record=loaded.record;record.job=job;
   if ~isequaln(record.method_epoch,epoch)
    prior=orbit;[orbit,report,predictor]=correct(state,job,o,context,prior);
    record.previous_admission_source=job.admission_source;record.predictor=predictor;record.method_epoch=epoch;
    record.accepted=report.accepted;record.paper_qualified=false;record.status=report.status;
    record.resource_interruption=contains(lower(report.status),'budget')||expired(context);
    atomicResult(admissionFile,orbit,report,record);
   end
  else
   [orbit,report,predictor]=correct(state,job,o,context);record.predictor=predictor;
   record.accepted=report.accepted;record.status=report.status;record.primary_failure=firstFailure(report);
   record.resource_interruption=contains(lower(report.status),'budget')||expired(context);
   atomicResult(admissionFile,orbit,report,record);
  end
  if record.accepted
   fine=plainFine(orbit,report,context);report.opposite_fine_replays=fine;
   record.fine_replays_passed=all(cellfun(@(f)f.passed,fine));record.paper_qualified=record.fine_replays_passed;
   record.actual_amplitude=amplitude(orbit);record.full_closure=report.full_closure;record.full_closure_residual=report.full_closure_residual;
   record.native_label=char(report.classification.validated_gait_type);record.canonical_label=char(report.classification.canonical_point_label);
   record.naming_qualified=report.classification.canonical_label_qualified;record.primitive_flight_count=report.classification.primitive_flight_count;
   record.per_flight_postures=report.classification.all_per_flight_postures;record.energy=energy(orbit);record.period=orbit.period;
   record.section_velocity=orbit.initial_state(2);speed=OrbitSpeed_v3(orbit);record.mean_signed_velocity=speed.mean_signed_velocity;
   record.physical_margins=orbit.minimum_physical_margins;
   record.odd_sector=odd(orbit.initial_state)-odd(state.configuration.parent_state);
   record.distance_to_input_PK=norm((orbit.initial_state(2:end)-state.configuration.parent_state(2:end)),inf);
   record.comparison_scope='Distance to the input matched PK point only; a new energy-matched family comparison is required after correction changes E.';
   record.bilateral_family_eligible=report.classification.cycle_synchronization.hind_pair_synchronized&&report.classification.cycle_synchronization.fore_pair_synchronized;
   [record.matched_flight_apex_velocity,record.phase_match]=FlightApexObservable_v3(orbit);
   record.forward_domain_eligible=record.phase_match.resolved&&isfinite(record.matched_flight_apex_velocity)&&record.matched_flight_apex_velocity>=-1e-8;
   record.paper_qualified=record.paper_qualified&&record.bilateral_family_eligible&&record.forward_domain_eligible;
   if ~record.fine_replays_passed,record.status='fine_replay_frontier';else,record.status='admitted_opposite_candidate_fine_passed';end
  end
 catch err
  record.failure=exception(err);record.resource_interruption=isBudget(err)||expired(context);
  if record.resource_interruption,record.status='resource_interruption_resumable';else,record.status='unresolved_opposite_predictor_frontier';end
 end
 record.run_context=context.snapshot();record.method_epoch_unchanged=isequaln(epoch,methodEpoch());
 record.resource_interruption=record.resource_interruption||expired(context);
 if record.resource_interruption,record.status='resource_interruption_resumable';end
 atomicResult(finalFile,orbit,report,record);state=commit(state,record,identity(finalFile));state.inflight=[];
 attempts=attempts+1;store();fprintf('[Opposite B] END accepted=%d fine=%d status=%s\n',record.accepted,record.paper_qualified,record.status);
 if record.resource_interruption,state.status='resource_interruption_resumable';break;end
end
state.registered_samples_completed=all(state.achieved);state.scientific_target_completed=false;state.scientific_attachment_completed=false;
if state.registered_samples_completed,state.status='opposite_samples_completed_attachment_unresolved';
elseif strcmp(state.status,'running_scientifically_incomplete'),state.status='incomplete_opposite_frontiers_retained';end
state.invocations{end}.end_utc=utc();store();
 function store()
  state.last_run_context=context.snapshot();temporary=[checkpoint,'.tmp.mat'];save(temporary,'state','-v7.3');movefile(temporary,checkpoint,'f');
 end
end

function [orbit,report,predictor]=correct(state,job,o,context,replayOrbit,prepareOnly)
if nargin<5,replayOrbit=[];end
if nargin<6,prepareOnly=false;end
pk=state.parent_source.orbit;p=principal();[policy,~]=policyOf(state.parent_source.report);family=familyAt(pk,policy,context,o.AcquisitionIntegration);
if isempty(replayOrbit)&&isfield(job,'progress_source')
 [w,reference,constraint,locality,predictor]=retainedProgress(state,job,family);
else
x=state.configuration.parent_state;C=state.configuration.initial_projected_difference;directionSource='positive B minus matched PK';
if ~isempty(state.latest_negative)
 z=loadPoint(state.latest_negative);C=odd(z.orbit.initial_state)-odd(x);directionSource='admitted opposite candidate minus input PK';
end
Cp=odd(x);factor=(job.target-Cp(3))/C(3);newC=Cp+factor*C;m=state.configuration.parent_means;
x(5)=newC(1);x(6)=newC(2);x([7 9])=m(1)+newC(3)/2;x([11 13])=m(1)-newC(3)/2;
x([8 10])=m(2)+newC(4)/2;x([12 14])=m(2)-newC(4)/2;
E=state.configuration.parent_energy;x(3)=E-.5*(x(2)^2+p(9)*x(6)^2);x(4)=0;x(1)=0;
projectedState=x;
if ~isempty(replayOrbit)
 assert(isequal(replayOrbit.parameter(:),p)&&isequal(replayOrbit.initial_mode,pk.initial_mode));
 x=replayOrbit.initial_state;E=energy(replayOrbit);directionSource='Previously admitted opposite root used only as a fresh-service replay seed after a method change.';
end
u=family.packState(x);w=[u;E];base=[family.packState(pk.initial_state);energy(pk)];scale=state.configuration.registered_scale;
predictor=struct('state',x,'coordinates',w,'odd_sector',odd(x),'projected_difference',C,'factor',factor, ...
 'direction_source',directionSource,'original_projected_state',projectedState,'parent_means',m,'parent_velocity',pk.initial_state(2),'energy_identity_error',QuadrupedEnergy_v3.evaluate(x,pk.initial_mode,p)-E, ...
 'scope','Unverified projected predictor; sign change is not asserted to be a system symmetry.');
assert(all(isfinite(w))&&norm((w-base)./scale)<=.12,'AcquireOppositeBoundingSide_v3:Locality','Projected opposite predictor leaves the registered parent neighborhood.');
normal=zeros(size(w));normal(family.CoordinateIndices==7)=1;normal(family.CoordinateIndices==11)=-1;
constraint=struct('reference',zeros(size(w)),'normal',normal,'target',job.target);
locality=struct('predictor',w,'base',base,'scale',scale,'predictor_radius',.08,'base_radius',.12);
reference=[p;E];
end
s=context.snapshot();solver=RootSolver_v3(struct('Algorithm','newton','UseBroyden',true,'OptimalityTolerance',1e-14, ...
 'StepTolerance',1e-13,'FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10,'MaxIterations',o.MaxIterations, ...
 'MaxFunctionEvaluations',2000,'MaxWallSeconds',max(.001,min(o.MaxPointWallSeconds,context.MaxWallSeconds-s.elapsed_seconds)), ...
 'RunContext',context,'StateScale',locality.scale,'InitialTrustRadius',.03,'MaximumTrustRadius',.08, ...
 'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
if prepareOnly
 solverConfiguration=struct('constructed',true,'state_scale',solver.StateScale,'maximum_iterations',solver.MaxIterations, ...
  'function_tolerance',solver.FunctionTolerance,'residual_acceptance_tolerance',solver.ResidualAcceptanceTolerance, ...
  'jacobian_class',class(solver.Jacobian),'inherited_context_unchanged',solver.RunContext==context);
 orbit=[];report=struct('coordinates',w,'state',family.fullState(w(1:end-1)), ...
  'reference_parameter',reference,'coordinate_indices',family.CoordinateIndices, ...
  'energy_pivot_state_index',family.CoordinateIndices(family.EnergyPivot), ...
  'constraint',constraint,'locality',locality,'maximum_iterations',o.MaxIterations,'solver_configuration',solverConfiguration);return
end
[~,info]=PhysicalContinuationCorrection_v3(family,w,reference,pk.initial_mode,solver,11,constraint,service(o,context,'left-right',[]),locality);
orbit=info.orbit;report=info.periodic_solution_report;
if report.accepted
 assert(numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates)));
 assert(abs(amplitude(orbit)-job.target)<=1e-8&&isequal(orbit.parameter(:),p));
end
end
function job=attachRecordedProgress(state,job)
if strcmp(job.kind,'fine-only')||isfield(job,'progress_source'),return;end
for k=numel(state.records):-1:1
 record=state.records{k};
 if record.accepted||record.job.level~=job.level||record.job.target~=job.target||~isfield(record,'result_identity'),continue;end
 id=record.result_identity;verifyIdentity(id);z=load(id.path,'report');
 if hasRetainedProgress(z.report),job.progress_source=id;return;end
end
end
function yes=hasRetainedProgress(report)
yes=false;if ~isfield(report,'solver'),return;end
for key={'lastAcceptedIterate','bestAdmissibleCandidate'}
 if ~isfield(report.solver,key{1}),continue;end
 point=report.solver.(key{1});
 yes=yes||(isfield(point,'coordinates')&&isfield(point,'valid')&&point.valid&& ...
  isfield(point,'residual_norm')&&isfinite(point.residual_norm)&&~isempty(point.coordinates)&&all(isfinite(point.coordinates(:))));
end
end
function [w,reference,constraint,locality,predictor]=retainedProgress(state,job,family)
id=job.progress_source;verifyIdentity(id);z=load(id.path,'record','report');record=z.record;report=z.report;
registered=any(cellfun(@(item)isfield(item,'result_identity')&&isequaln(item.result_identity,id),state.records));
if isfield(state,'retained_admission_progress'),registered=registered||any(cellfun(@(item)isequaln(item,id),state.retained_admission_progress));end
assert(registered,'AcquireOppositeBoundingSide_v3:ProgressRegistration','Retained progress is not an immutable prior result registered in this ledger.');
assert(~record.accepted&&record.job.level==job.level&&record.job.target==job.target&& ...
 isequaln(record.sources,state.configuration.sources), ...
 'AcquireOppositeBoundingSide_v3:ProgressSource','Retained progress belongs to a different target or immutable source pair.');
assert(isfield(record,'method_epoch')&&any(cellfun(@(invocation)isequaln(invocation.method_epoch,record.method_epoch),state.invocations)), ...
 'AcquireOppositeBoundingSide_v3:ProgressEpoch','The saved source method epoch is absent from this registered ledger.');
assert(isfield(record,'predictor')&&isfield(report,'provenance'), ...
 'AcquireOppositeBoundingSide_v3:ProgressFrame','Original predictor and shared-service frame are required.');
predictor=record.predictor;original=predictor.coordinates(:);p=principal();pk=state.parent_source.orbit;
base=[family.packState(pk.initial_state);energy(pk)];scale=state.configuration.registered_scale;
assert(numel(original)==numel(base)&&all(isfinite(original))&&numel(predictor.state)==14&& ...
 isequaln(family.packState(predictor.state),original(1:end-1)), ...
 'AcquireOppositeBoundingSide_v3:ProgressDimension','Saved predictor does not match this independent-coordinate chart.');
normal=zeros(size(base));normal(family.CoordinateIndices==7)=1;normal(family.CoordinateIndices==11)=-1;
constraint=struct('reference',zeros(size(base)),'normal',normal,'target',job.target);
locality=struct('predictor',original,'base',base,'scale',scale,'predictor_radius',.08,'base_radius',.12);
provenance=report.provenance;reference=provenance.reference_parameter;
assert(strcmp(provenance.origin,'shared-production-continuation')&&provenance.active_parameter_index==11&& ...
 isequaln(provenance.constraint,constraint)&&isequaln(provenance.locality,locality)&& ...
 numel(reference)==11&&isequal(reference(1:10),p)&&all(isfinite(reference)), ...
 'AcquireOppositeBoundingSide_v3:ProgressFrame','The original selector, base, scale, predictor center or physical parameters changed.');
assert(isequal(logical(report.seed.mode(:)),logical(pk.initial_mode(:)))&&isequal(report.seed.parameter(:),p));
[policy,evidence]=RecordedReturnPolicy_v3(report);
assert(evidence.complete&&isequaln(policySettings(policy),state.configuration.policy_settings), ...
 'AcquireOppositeBoundingSide_v3:ProgressPolicy','The saved progress uses a different return-policy chart.');
w=[];best=Inf;kind='';
for key={'lastAcceptedIterate','bestAdmissibleCandidate'}
 if ~isfield(report.solver,key{1}),continue;end
 point=report.solver.(key{1});
 if ~isfield(point,'valid')||~point.valid||~isfield(point,'coordinates')||~isfield(point,'residual_norm'),continue;end
 candidate=point.coordinates(:);
 if numel(candidate)~=numel(base)||any(~isfinite(candidate))||~isfinite(point.residual_norm),continue;end
 if isfield(point,'derivative_probe')&&point.derivative_probe,continue;end
 assert(isequal(logical(point.mode(:)),logical(pk.initial_mode(:))), ...
  'AcquireOppositeBoundingSide_v3:ProgressMode','A retained iterate changed mode charts.');
 if point.residual_norm<best&&norm((candidate-base)./scale)<=.12&&norm((candidate-original)./scale)<=.08
  w=candidate;best=point.residual_norm;kind=key{1};
 end
end
assert(~isempty(w),'AcquireOppositeBoundingSide_v3:ProgressCandidate','No finite valid recorded iterate remains inside both ORIGINAL locality bounds.');
system=Quadrupedal_Dynamics_v3();physical=system.admissibilityReport(family.fullState(w(1:end-1)),pk.initial_mode,p);
assert(physical.global_validity,'AcquireOppositeBoundingSide_v3:ProgressGeometry','Retained progress is not admissible in this fixed mode chart.');
predictor.starting_coordinates=w;predictor.starting_state=family.fullState(w(1:end-1));
predictor.retained_progress=struct('source',id,'source_method_epoch',{record.method_epoch},'kind',kind, ...
 'recorded_residual_norm',best,'independently_admitted',false,'original_constraint',constraint,'original_locality',locality, ...
 'scaled_anchor_distance',norm((w-base)./scale),'scaled_original_predictor_distance',norm((w-original)./scale), ...
 'physical',physical,'scope','Original predictor coordinates remain unchanged; only the starting iterate changes and a new numerical Jacobian is acquired.');
end
function verifyIdentity(id)
assert(isequaln(identity(id.path),id),'AcquireOppositeBoundingSide_v3:ProgressChanged','Immutable retained progress changed.');
end
function state=commit(state,record,resultId)
if any(cellfun(@(item)isfield(item,'result_identity')&&strcmp(item.result_identity.path,resultId.path),state.records)),return;end
record.result_identity=resultId;state.records{end+1}=record;
if record.accepted&&record.paper_qualified&&record.method_epoch_unchanged&&record.bilateral_family_eligible
 state.achieved(record.job.level)=true;state.latest_negative=resultId;
elseif record.resource_interruption
 job=record.job;
 if record.accepted,job.kind='fine-only';job.admission_source=resultId;
 else,z=load(resultId.path,'report');if hasRetainedProgress(z.report),job.progress_source=resultId;end,end
 state.queue=[{job},state.queue];
else
 state.frontiers{end+1}=struct('job',record.job,'result',resultId,'scope','Unresolved acquisition or verification, never a physical endpoint.');
end
end
function [point,transport]=strictBLSource(point,symmetry,o,context,name)
[policy,~]=policyOf(point.report);transport=struct('used',false,'source_policy',policySettings(policy),'invertible_rephase_claimed',false);
if isa(policy,'BLMarkedApexReturnPolicy_v3'),return;end
file=fullfile(o.OutputFolder,['transport_',name,'.mat']);
if isfile(file)
 saved=load(file,'orbit','report','record');
 assert(saved.report.accepted&&isequaln(saved.record.source_identity,point.source_identity), ...
  'AcquireOppositeBoundingSide_v3:TransportSource','Retained phase transport does not bind this input.');
 transport=saved.record;transport.result_identity=identity(file);
 point=struct('orbit',saved.orbit,'report',saved.report,'source_identity',identity(file));return
end
original=point.orbit;x=original.initial_state;q=original.initial_mode;p=original.parameter;history={};time=0;
policy=BLMarkedApexReturnPolicy_v3();
for k=1:16
 context.check();target=mapAt(policy,context,o.AcquisitionIntegration);valid=false;
 try
  [~,audit]=target.evaluate(x,q,p);valid=true;
 catch err
  if ~strcmp(err.identifier,'BLMarkedApexReturnPolicy_v3:OutsideChart'),rethrow(err);end
 end
 if valid
  seed=struct('state',x,'mode',q,'parameter',p,'return_policy',policy,'occurrence',1);
  [orbit,report]=PeriodicSolutionSolver_v3(seed,service(o,context,symmetry,energy(original)));
  assert(report.accepted,'AcquireOppositeBoundingSide_v3:TransportAdmission','Transported source failed fresh independent admission.');
  assert(norm(orbit.initial_state-x,inf)<=1e-7&&abs(orbit.period-original.period)<=1e-7&&isequal(orbit.initial_mode,q), ...
   'AcquireOppositeBoundingSide_v3:TransportLocality','Correction left the actual source phase/period neighborhood.');
  transport=struct('used',true,'method','Actual forward apex maps then fresh strict-BL shared admission', ...
   'time_shift',time,'history',{history},'initial_mark',audit.section_chart,'invertible_rephase_claimed',false, ...
   'source_identity',point.source_identity,'correction_distance',norm(orbit.initial_state-x,inf));
  atomicResult(file,orbit,report,transport);transport.result_identity=identity(file);
  point=struct('orbit',orbit,'report',report,'source_identity',identity(file));return
 end
 forward=mapAt(FirstReturnPolicy_v3(),context,o.AcquisitionIntegration);
 [x,step]=forward.evaluate(x,q,p);q=step.final_mode;time=time+step.period;x(1)=0;
 history{end+1}=struct('period',step.period,'final_mode',q,'stride_displacement',step.stride_displacement,'event_history',step.event_history); %#ok<AGROW>
end
error('AcquireOppositeBoundingSide_v3:PhaseFrontier','No strict BL mark within registered16apex forward searches; physical termination is not established.');
end
function fine=plainFine(orbit,report,context)
fine=repmat({struct('passed',false,'not_attempted',true)},1,2);steps=[.0005 .00025];[policy,~]=policyOf(report);
for k=1:2
 try
 context.check();settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',steps(k));map=mapAt(policy,context,settings);
 [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);r=next-orbit.initial_state;r(1)=0;
 replay=HybridOrbit_v3(struct('initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode,'parameter',orbit.parameter, ...
  'period',info.period,'stride_displacement',info.stride_displacement,'trajectory',info.trajectory,'event_history',info.event_history));
 data=HybridCycleData_v3.unpack(replay);H=zeros(numel(data.time),1);
 for row=1:numel(H),context.check();H(row)=QuadrupedEnergy_v3.evaluate(data.state(row,:).',data.mode(row,:).',orbit.parameter);end
 variation=max(abs(H-H(1)));viability=ContactViabilityAudit_v3(replay);modeClosed=isequal(logical(info.final_mode(:)),logical(orbit.initial_mode(:)));
 fine{k}=struct('MaxStep',steps(k),'effective_options',map.Simulator.Options,'full_residual',r,'full_norm',norm(r,inf), ...
  'mode_closed',modeClosed,'energy_variation',variation,'contact_viability',viability,'event_history',info.event_history, ...
  'physical_margins',info.minimum_physical_margins,'passed',norm(r,inf)<=report.acceptance.FullClosureTolerance&&modeClosed&&info.admissible&& ...
    variation<=report.acceptance.EnergyTolerance&&viability.necessary_viability_passed);
 catch err
  fine{k}=struct('passed',false,'failure',exception(err),'resource_interruption',isBudget(err)||expired(context));
  return
 end
end
end
function options=service(o,context,symmetry,E)
options=struct('RunContext',context,'TraceFailure',false,'Symmetry',symmetry,'Energy',E, ...
 'Integration',o.AcquisitionIntegration,'ReplayIntegration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005), ...
 'MaxWallSeconds',o.MaxPointWallSeconds,'SolverOptions',struct('Algorithm','newton','UseBroyden',true, ...
  'StepTolerance',1e-13,'OptimalityTolerance',1e-14,'FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10, ...
  'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
end
function family=familyAt(orbit,policy,context,settings)
base=PeriodicOrbitResidual_v3(mapAt(policy,context,settings),orbit.initial_state);
family=EnergyFamilyResidual_v3(base,orbit.initial_state,orbit.initial_mode,orbit.parameter,struct('Symmetry','left-right'));
end
function map=mapAt(policy,context,settings)
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy, ...
 struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64,'MaxCycleEvents',1000));
end
function point=loadPoint(source)
assert(strcmp(RoundSHA256_v3(source.path),source.sha256),'AcquireOppositeBoundingSide_v3:SourceChanged','Immutable source changed.');
point=load(source.path,'orbit','report');assert(~isempty(point.orbit)&&point.report.accepted&&all(structfun(@logical,point.report.acceptance_gates)));
point.source_identity=source;
end
function out=sourceSummary(point)
orbit=point.orbit;
out=struct('orbit',struct('initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode, ...
 'parameter',orbit.parameter,'period',orbit.period), ...
 'report',struct('accepted',true,'options',struct('Residual',[]), ...
 'correction_return_policy',point.report.correction_return_policy,'acceptance_gates',point.report.acceptance_gates));
end
function [policy,evidence]=policyOf(report)
[policy,evidence]=RecordedReturnPolicy_v3(report);if evidence.complete,return;end
policy=report.correction_return_policy;assert(isa(policy,'BLMarkedApexReturnPolicy_v3')&&isscalar(policy), ...
 'AcquireOppositeBoundingSide_v3:Policy','A complete actual policy object is required.');
required={'Name';'BLTouchdownsPerReturn';'RequireModeClosure';'LookaheadMaxTime';'LookaheadMaxEvents';'TimeTolerance'};
assert(isequal(sort(properties(policy)),sort(required)));evidence=struct('complete',true,'source_path','correction_return_policy','configuration',policySettings(policy));
end
function C=odd(x),C=[x(5);x(6);mean(x([7 9]))-mean(x([11 13]));mean(x([8 10]))-mean(x([12 14]))];end
function m=means(x),m=[mean(x([7 9 11 13]));mean(x([8 10 12 14]))];end
function A=amplitude(orbit),A=mean(orbit.initial_state([7 9]))-mean(orbit.initial_state([11 13]));end
function E=energy(orbit),E=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);end
function p=principal(),p=[10;10;20;20;1;1;0;0;2;.5];end
function settings=policySettings(policy)
settings=struct('class',class(policy));for key=properties(policy).',settings.(key{1})=policy.(key{1});end
end
function epoch=methodEpoch()
names={'AcquireOppositeBoundingSide_v3','PhysicalContinuationCorrection_v3','ContinuationAdmissionResidual_v3','PeriodicSolutionSolver_v3', ...
 'RootSolver_v3','EnergyFamilyResidual_v3','PoincareMap_v3','HybridSimulator_v3','EventDetector_v3','Quadrupedal_Dynamics_v3', ...
 'ValidSidedFiniteDifferenceJacobian_v3','RecordedReturnPolicy_v3','BLMarkedApexReturnPolicy_v3','FirstReturnPolicy_v3', ...
 'ContinuousDynamics_v3','GuardFunctions_v3','ResetMap_v3','ModeTransition_v3','QuadrupedEnergy_v3','CompactResearchBranch_v3','ValidateAcquisitionProfile_v3'};
epoch=cellfun(@(name)identity(which(name)),names,'UniformOutput',false);
end
function atomicResult(file,orbit,report,record)
assert(~isfile(file),'AcquireOppositeBoundingSide_v3:Overwrite','Attempt files are immutable.');
wrapper=struct('points',struct('orbit',orbit,'report',report));[retained,audit]=CompactResearchBranch_v3(wrapper);
orbit=retained.points.orbit;report=retained.points.report;record.storage_audit=audit;
temporary=[file,'.tmp.mat'];save(temporary,'orbit','report','record','-v7.3');movefile(temporary,file,'f');
end
function result=identity(file)
assert(isfile(file),'AcquireOppositeBoundingSide_v3:MissingFile','Missing source file.');d=dir(file);result=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);
end
function x=firstFailure(report)
x=struct();for key={'primary_failure','replay_failure','finalization_failure'},if isfield(report,key{1})&&~isempty(fieldnames(report.(key{1}))),x=report.(key{1});return;end,end
end
function yes=expired(context),s=context.snapshot();yes=s.elapsed_seconds>=s.max_wall_seconds;end
function yes=isBudget(err),yes=contains(err.identifier,'Budget')||contains(err.identifier,'Deadline');for k=1:numel(err.cause),yes=yes||isBudget(err.cause{k});end,end
function out=exception(err),out=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function x=canonical(x),x=char(java.io.File(x).getCanonicalPath());end
function x=utc(),x=char(datetime('now','TimeZone','UTC'));end
