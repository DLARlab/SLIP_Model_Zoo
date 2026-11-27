function state=RunPKBoundingCampaign_v3(options)
%RUNPKBOUNDINGCAMPAIGN_V3 Resumable MATLAB-native PK/bounding investigation.
% All corrections/admissions use PeriodicSolutionSolver_v3. Atomic action
% checkpoints retain unresolved frontiers; an invocation limit is NOT a
% physical endpoint or scientific completion. See the campaign README.
if nargin<1,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
o=struct('OutputFolder',fullfile(root,'Research_v3','PKBounding','Campaign_20261106'), ...
    'MaxWallSeconds',1800,'MaxActions',Inf,'Resume',true,'ContinuePointsPerAction',5, ...
    'RecoverFrontiers',false,'RecoveryReason','','RefreshLegacy',false,'RetryActionIds',{{}},'PriorityActionIds',{{}}, ...
    'RegisterCurrentPK',false,'RecoveryProfile','','AcquireBoundingAmplitudes',false, ...
    'AmplitudeAcquisitionIntegration',struct(),'CompareBoundingParents',false, ...
    'OppositeBoundingParentFile','','GrowBoundingAmplitudes',false,'OppositeMaxIterations',30, ...
    'AmplitudeStartFromAdmittedBase',false,'AmplitudeMaxIterations',30);
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'PKBoundingCampaign:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
assert(isstruct(o.AmplitudeAcquisitionIntegration)&&isscalar(o.AmplitudeAcquisitionIntegration), ...
 'PKBoundingCampaign:AcquisitionProfile','Use one explicit integration-options structure.');
assert(startsWith(canonical(o.OutputFolder),[canonical(root),filesep]),'PKBoundingCampaign:Scope','Output must stay under v3.');
if ~isfolder(o.OutputFolder),mkdir(o.OutputFolder);end
checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');
if isfile(checkpoint)
 assert(o.Resume,'PKBoundingCampaign:Existing','Resume existing work; choose another folder for an independent campaign.');
 z=load(checkpoint,'state');state=z.state;
 assert(strcmp(state.configuration.root,canonical(root)),'PKBoundingCampaign:Owner','Checkpoint belongs to another model tree.');
 for k=1:numel(state.configuration.sources)
  a=state.configuration.sources{k};assert(strcmp(RoundSHA256_v3(a.path),a.sha256),'PKBoundingCampaign:SourceChanged','Immutable source changed: %s',a.path);
 end
 if ~isempty(state.inflight)
  state.interruptions{end+1}=struct('kind','interrupted-action-requeued','job',state.inflight,'utc',utc());
  state.queue=[{state.inflight},state.queue];state.inflight=[];
 end
 state.resume_count=state.resume_count+1;
 if o.RecoverFrontiers
  assert(~isempty(o.RecoveryReason),'PKBoundingCampaign:Recovery','Record the changed method/recovery reason before retry.');
  state.interruptions{end+1}=struct('kind','explicit-recovery','reason',o.RecoveryReason,'jobs',{state.frontiers},'utc',utc());
  state.queue=[state.frontiers,state.queue];state.frontiers={};
 end
 if o.RefreshLegacy,state.queue=[{struct('kind','legacy-audit','id','legacy_rechecked','source','')},state.queue];end
 for id=o.RetryActionIds
  assert(~isempty(o.RecoveryReason),'PKBoundingCampaign:Recovery','Document a distinct recovery method.');
  hit=find(cellfun(@(r)strcmp(r.id,id{1}),state.records),1,'last');assert(~isempty(hit));
  retry=state.records{hit}.job;retry.id=[retry.id,'_recovery'];
  if ~isempty(o.RecoveryProfile)
   assert(strcmp(o.RecoveryProfile,'tight-forward'),'PKBoundingCampaign:RecoveryProfile','Unknown recovery profile.');
   retry.recovery_profile=o.RecoveryProfile;
   retry.progress_seed_report=state.records{hit}.file;retry.progress_seed_report_sha256=RoundSHA256_v3(retry.progress_seed_report);
   previous=load(V3Path_v3(retry.progress_seed_report),'report');
   assert(~any(previous.report.seed.mode),'PKBoundingCampaign:RecoveryPhase','Forward reflection selection here requires the recorded flight-apex chart.');
   retry.reflect=previous.report.final_candidate(2)<0;
  end
  state.queue=[{retry},state.queue];state.interruptions{end+1}=struct('kind','explicit-successor','source_action',id{1},'reason',o.RecoveryReason,'utc',utc());
  state.frontiers=state.frontiers(~cellfun(@(job)strcmp(job.id,id{1}),state.frontiers));
 end
else
 state=initialize(root,o);
end
if o.RegisterCurrentPK,state=RegisterCurrentPKControls_v3(state,root);end
if o.AcquireBoundingAmplitudes,state=registerAmplitudeAction(state);end
if o.GrowBoundingAmplitudes,state=registerGrowingAction(state);end
if o.CompareBoundingParents&&~any(cellfun(@(job)strcmp(job.id,'B_matched_PK_family'),state.queue))
 state.queue=[{struct('kind','parent-family-comparison','id','B_matched_PK_family','source','')},state.queue];
end
if ~isempty(o.OppositeBoundingParentFile)
 registered=identity(o.OppositeBoundingParentFile);
 if isfield(state,'opposite_acquisition_registration')
  assert(isequaln(state.opposite_acquisition_registration.parent_source,registered), ...
   'PKBoundingCampaign:OppositeSource','The opposite-side source identity is immutable.');
 else
  state.opposite_acquisition_registration=struct('parent_source',registered,'targets',[-.05 -.025 -.0125], ...
   'registered_utc',utc(),'scope','Unverified signed predictors; no symmetry or attachment is inferred.');
 end
 if ~any(cellfun(@(job)strcmp(job.id,'B_opposite_signed_acquisition'),state.queue))
  state.queue=[{struct('kind','opposite-side-acquisition','id','B_opposite_signed_acquisition', ...
   'source',registered.path)},state.queue];
 end
end
if isfield(state,'source_registrations')
 for k=1:numel(state.source_registrations)
  ref=state.source_registrations{k};assert(strcmp(RoundSHA256_v3(ref.path),ref.sha256),'PKBoundingCampaign:SourceChanged','Registered current PK source changed.');
 end
end
epoch=sourceEpoch(root);archive=fullfile(o.OutputFolder,sprintf('source_invocation_%03d.zip',numel(state.invocations)+1));
zip(archive,cellfun(@(x)x.relative_path,epoch,'UniformOutput',false),root);
invocation=struct('start_utc',utc(),'max_wall_seconds',o.MaxWallSeconds,'max_actions',o.MaxActions,'source_epoch',{epoch},'source_archive',identity(archive), ...
 'amplitude_acquisition_integration',o.AmplitudeAcquisitionIntegration, ...
 'amplitude_start_from_admitted_base',o.AmplitudeStartFromAdmittedBase, ...
 'amplitude_max_iterations',o.AmplitudeMaxIterations, ...
 'recovery_reason',o.RecoveryReason, ...
 'authorization','User explicitly authorized native MATLAB research execution; no duration grant was specified.', ...
 'allocation_scope','Operational invocation bounds, not scientific stopping criteria; expired historical grants are not adopted.');
state.invocations{end+1}=invocation;state.status='running_scientifically_incomplete';
ctx=NumericalRunContext_v3(['PKBounding-',char(java.util.UUID.randomUUID())],o.MaxWallSeconds);
actions=0;store();
while ~isempty(state.queue)&&actions<o.MaxActions
 try,ctx.check();catch err,state.status='resource_interruption_resumable';state.last_exception=exception(err);break;end
 for desired=o.PriorityActionIds
  hit=find(cellfun(@(job)strcmp(job.id,desired{1}),state.queue),1);
  if ~isempty(hit),state.queue=[state.queue(hit),state.queue(1:hit-1),state.queue(hit+1:end)];break;end
 end
 job=state.queue{1};state.queue(1)=[];
 if isfield(job,'source')&&isfile(V3Path_v3(job.source))
  sha=RoundSHA256_v3(job.source);
  if isfield(job,'source_sha256'),assert(strcmp(sha,job.source_sha256),'PKBoundingCampaign:SeedChanged','Queued seed bytes changed.');end
  job.source_sha256=sha;
 end
 if isfield(job,'initial_source')&&isfile(V3Path_v3(job.initial_source))
  sha=RoundSHA256_v3(job.initial_source);
  if isfield(job,'initial_source_sha256'),assert(strcmp(sha,job.initial_source_sha256),'PKBoundingCampaign:ChordChanged','Queued secant source bytes changed.');end
  job.initial_source_sha256=sha;
 end
 state.inflight=job;store();
 fprintf('[PKBounding] START %s %s\n',job.kind,job.id);
 try
  [record,followups]=execute(job,state,root,o,ctx);
  record.source_epoch_unchanged=epochUnchanged(epoch);
  for k=1:numel(followups)
   follow=followups{k};if isfield(follow,'source')&&isfile(V3Path_v3(follow.source)),follow.source_sha256=RoundSHA256_v3(follow.source);end
   if isfield(follow,'initial_source')&&isfile(V3Path_v3(follow.initial_source)),follow.initial_source_sha256=RoundSHA256_v3(follow.initial_source);end
   followups{k}=follow;
  end
  state.records{end+1}=record;state.queue=[followups,state.queue];state.inflight=[];
  if o.AcquireBoundingAmplitudes,state=registerAmplitudeAction(state);end
  if strcmp(job.kind,'legacy-audit'),state.legacy=record.audit;end
  if ~record.accepted&&ismember(job.kind,{'control','core-control','amplitude-correction','continuation'})&&~strcmp(record.status,'outside_registered_forward_domain')
   state.frontiers{end+1}=job;
  end
  if ismember(job.kind,{'amplitude-acquisition','opposite-side-acquisition','parent-family-comparison'})&&contains(record.status,'frontier')
   state.frontiers{end+1}=job;
  end
  fprintf('[PKBounding] END %s %s accepted=%d status=%s\n',job.kind,job.id,record.accepted,record.status);
  elapsed=ctx.snapshot();
  if contains(record.status,'budget')||elapsed.elapsed_seconds>=o.MaxWallSeconds
   completed=isfield(record,'action_execution_completed')&&record.action_execution_completed;
   needsRetry=~record.accepted||(isfield(record,'fine_replays_passed')&&~record.fine_replays_passed)|| ...
       (strcmp(job.kind,'continuation')&&record.point_count<=1)||strcmp(job.kind,'amplitude-acquisition');
   if ~completed&&needsRetry&&~any(cellfun(@(queued)strcmp(queued.id,job.id),state.queue)),state.queue=[{job},state.queue];end
   state.status='resource_interruption_resumable';store();break;
  end
 catch err
  state.records{end+1}=struct('id',job.id,'kind',job.kind,'accepted',false,'status','exception', ...
      'exception',exception(err),'job',job,'utc',utc());
  state.frontiers{end+1}=job;state.inflight=[];
  fprintf('[PKBounding] FAILURE %s %s\n',job.id,err.message);
  if contains(err.identifier,'Deadline'),state.queue=[{job},state.queue];state.status='resource_interruption_resumable';store();break;end
 end
 actions=actions+1;store();
end
if strcmp(state.status,'running_scientifically_incomplete')
 if actions>=o.MaxActions&&~isempty(state.queue),state.status='action_interruption_resumable';
 else,state.status='scientifically_incomplete_frontiers_retained';end
end
state.last_run_context=ctx.snapshot();state.invocations{end}.end_utc=utc();store();
writeStatus(state,o.OutputFolder);makeFigures(state,o.OutputFolder);
    function store()
        state.last_run_context=ctx.snapshot();
        stage=[tempname(o.OutputFolder),'.mat'];save(stage,'state','-v7.3');
        [ok,msg]=movefile(stage,checkpoint,'f');assert(ok,'PKBoundingCampaign:Checkpoint','%s',msg);
        writeStatus(state,o.OutputFolder);
    end
end

function state=registerAmplitudeAction(state)
if isfield(state,'amplitude_acquisition_registration'),return;end
for k=1:numel(state.records)
 r=state.records{k};
 if ~isfield(r,'kind')||~strcmp(r.kind,'amplitude-correction')||~r.accepted|| ...
       ~isfield(r,'adjacency_certified')||~r.adjacency_certified||r.job.direction>=0|| ...
       ~isfield(r,'metrics')||~isfinite(r.metrics.matched_flight_apex_velocity)|| ...
       ~isfield(r.metrics.phase_match,'resolved')||~r.metrics.phase_match.resolved|| ...
       r.metrics.matched_flight_apex_velocity < -1e-8||r.metrics.amplitude<=.60
  continue
 end
 inputs={r.job.source,r.file};assert(all(cellfun(@(p)isfile(V3Path_v3(p)),inputs)),'PKBoundingCampaign:AcquisitionSources','The admitted predictor pair must remain available.');
 job=struct('kind','amplitude-acquisition','id','B_shrinking_acquisition','source',inputs{1},'initial_source',inputs{2}, ...
   'targets',[.60 .55 .50 .45 .40 .35 .30 .25 .20 .15 .10 .075 .05 .025 .0125]);
 state.amplitude_acquisition_registration=struct('source_pair',{{identity(inputs{1}),identity(inputs{2})}}, ...
   'targets',job.targets,'registered_utc',utc(),'scope','Decreasing signed-amplitude acquisition; no attachment or coverage inference.');
 state.queue=[{job},state.queue];return
end
end

function state=registerGrowingAction(state)
if isfield(state,'growing_amplitude_acquisition_registration'),return;end
for k=1:numel(state.records)
 r=state.records{k};
 if ~isfield(r,'kind')||~strcmp(r.kind,'amplitude-correction')||~r.accepted|| ...
   ~isfield(r,'adjacency_certified')||~r.adjacency_certified||r.job.direction<=0|| ...
   ~isfield(r,'metrics')||~isfinite(r.metrics.matched_flight_apex_velocity)|| ...
   ~r.metrics.phase_match.resolved||r.metrics.matched_flight_apex_velocity< -1e-8
  continue
 end
 targets=[.70 .75 .80 .85 .90 1 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2];
 inputs={r.job.source,r.file};assert(all(cellfun(@(p)isfile(V3Path_v3(p)),inputs)));
 job=struct('kind','amplitude-acquisition','id','B_growing_acquisition','source',inputs{1}, ...
  'initial_source',inputs{2},'targets',targets,'output_folder_name','Growing_B_20261106');
 state.growing_amplitude_acquisition_registration=struct('source_pair',{{identity(inputs{1}),identity(inputs{2})}}, ...
  'targets',targets,'registered_utc',utc(), ...
  'scope','Connected signed-selector range acquisition; velocity folds require PAL recovery; no target level or endpoint inferred from amplitude.');
 state.queue=[{job},state.queue];return
end
end

function state=initialize(root,o)
b=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits','Strict_Contact_Results','Validated_Generic_Principal_Points','B_Amplitude_06505','C1_B_10_20_2.mat');
pk=V3Path_v3(fullfile(root,'P1_Single_Flight_Phase_Continua','C1_PK_10_20_2.mat'));
legacy=AuditLegacyBounding_v3(fileparts(root));
sources={identity(b),identity(pk),identity(legacy.families.BG.source),identity(legacy.families.BE.source)};
[~,head]=system('git rev-parse HEAD');[~,delta]=system('git diff --name-status 1ad4e1825fcd3bea467b87eaf6810c95b4b29831 HEAD -- SLIP_Quadruped_v3');
config=struct('schema','PK-bounding-native-campaign-v1','root',canonical(root),'start_utc',utc(), ...
 'principal_parameter',[10;10;20;20;1;1;0;0;2;.5],'checkout_head',strtrim(head), ...
 'supplied_baseline','1ad4e1825fcd3bea467b87eaf6810c95b4b29831','committed_delta_since_baseline',delta,'sources',{sources}, ...
 'acceptance',struct('full',1e-8,'energy',1e-8,'family',1e-8,'selector',1e-8,'stance',1e-8,'scaled_root',1e-10), ...
 'coverage',struct('BG',legacy.families.BG.target_apex_velocity_interval,'BE',legacy.families.BE.target_apex_velocity_interval, ...
 'levels',20,'target_apex_velocity_tolerance',1e-6,'sampling_maximum_gap_rule','(legacy maximum-minimum)/19; refine actual corrected level intersections including folds', ...
 'mean_speed_audit','Separate 20-level signed-mean-speed modal audit; never substituted for apex levels.'), ...
 'predicates',struct('forward_observable','Matched reference-flight maximum-height horizontal velocity, signed', ...
 'forward_interior','vx > 1e-8','zero_boundary_bracket_tolerance',1e-8, ...
 'physical','Native unilateral geometry/compression and contact viability; no inherited y<.3 or speed25 scientific endpoint.', ...
 'negative_control','Saved B negative-velocity control is diagnostic; positive reflected control requires fresh admission.'), ...
 'registered_metric','Fixed diagonal scale=max(1,abs(initial [independent physical u;E])); PAL hyperplane, not exact Euclidean sphere', ...
 'primitive_scope','Shared primitive checker, MaxCover8 and exact intermediate-apex recurrence audit; finite numerical evidence');
state=struct('configuration',config,'legacy',legacy,'queue',{{}},'inflight',[], ...
 'records',{{}},'frontiers',{{}},'invocations',{{}},'interruptions',{{}},'resume_count',0,'status','initialized_incomplete');
state.queue={struct('kind','legacy-audit','id','legacy','source',''), ...
 struct('kind','control','id','B_original','source',b,'index',1,'reflect',false,'symmetry','left-right'), ...
 struct('kind','control','id','B_reflected','source',b,'index',1,'reflect',true,'symmetry','left-right')};
z=load(pk,'branch');components=z.branch.components;selected=[];
for k=1:numel(components)
 c=components(k);indices=c.record_indices;
 % At least one fresh control from every retained source component. Spectrum
 % scans remain component-specific; records in one file are not connected.
 index=indices(1);if ismember(index,selected),continue;end;selected(end+1)=index; %#ok<AGROW>
 state.queue{end+1}=struct('kind','control','id',sprintf('PK_component_%03d',k), ...
  'source',pk,'index',index,'reflect',false,'symmetry','pronk','component',k);
end
end

function [r,next]=execute(job,state,root,o,ctx)
next={};r=struct('id',job.id,'kind',job.kind,'utc',utc(),'accepted',false,'status','started','job',job, ...
 'method_epoch',{methodEpoch()});
file=fullfile(o.OutputFolder,sprintf('%s_attempt_%05d.mat',job.id,numel(state.records)+1));
attempt=0;while isfile(file),attempt=attempt+1;file=fullfile(o.OutputFolder,sprintf('%s_attempt_%05d_reentry_%03d.mat',job.id,numel(state.records)+1,attempt));end
if isfield(job,'source')&&isfile(V3Path_v3(job.source)),r.source_identity=identity(job.source);end
switch job.kind
 case 'legacy-audit'
  r.audit=AuditLegacyBounding_v3(fileparts(root));r.status='audited_predictors_only';
 case {'control','core-control'}
  if strcmp(job.kind,'core-control')
   [seed,historical,sourcePoint]=LoadC1WorkingSolutionCore29_v3(job.source,job.index,job.expected_sha256);
   r.current_core_source=sourcePoint;r.historical_admission_not_inherited=true;r.historical_policy=historical.correction_return_policy;
   [actualPolicy,policyEvidence]=RecordedReturnPolicy_v3(historical);
   assert(policyEvidence.complete,'PKBoundingCampaign:CurrentPolicy','A complete actual current-core policy is required.');
   r.source_policy_evidence=policyEvidence;
  else
   a=load(V3Path_v3(job.source),'solutions');seed=a.solutions{job.index};if isstruct(seed),seed=seed.orbit;end
  end
  assert(isequal(seed.parameter(:),state.configuration.principal_parameter),'PKBoundingCampaign:Parameter','Exact principal parameter required.');
  if isfield(job,'progress_seed_report')
   assert(strcmp(RoundSHA256_v3(job.progress_seed_report),job.progress_seed_report_sha256),'PKBoundingCampaign:ProgressSeed','Retained finite progress changed.');
   previous=load(V3Path_v3(job.progress_seed_report),'report');candidate=previous.report.final_candidate;
   assert(isnumeric(candidate)&&numel(candidate)==14&&all(isfinite(candidate)),'PKBoundingCampaign:ProgressSeed','Require a finite stored candidate.');
   r.original_source_state=seed.initial_state;seed.initial_state=candidate;
   r.progress_seed=struct('source',identity(job.progress_seed_report),'state',candidate,'independently_admitted',false, ...
      'scope','Finite unadmitted previous candidate used only as a new predictor; no optimizer-iterate or physical-admission status is invented.');
  end
  if job.reflect
   [x,q,p,reflection]=ForeHindReflection_v3(seed.initial_state,seed.initial_mode,seed.parameter);
   assert(reflection.fixed_parameter);
   [x,q,transport]=selectBLMark(x,q,p,ctx);r.reflection_phase_transport=transport;
   seed=seedStruct(seed,x,q,p);r.reflection=reflection;
  elseif strcmp(job.symmetry,'pronk')&&~contains(string(seed.return_policy_name),'BL-marked')
   original=seed;[x,q,transport]=selectBLMark(seed.initial_state,seed.initial_mode,seed.parameter,ctx);
   r.section_transition=transport;r.original_return_policy=original.return_policy_name;
   seed=seedStruct(original,x,q,original.parameter);seed.return_policy='BL-marked-apex-return';seed.occurrence=1;
  end
  if strcmp(job.kind,'core-control')&&isa(seed,'HybridOrbit_v3')
   native=seed;seed=seedStruct(native,native.initial_state,native.initial_mode,native.parameter);seed.return_policy=actualPolicy;
  end
  if strcmp(job.kind,'core-control')&&isstruct(seed),seed.return_policy=actualPolicy;end
  options=service(job.symmetry,ctx);if isfield(job,'energy')&&~isempty(job.energy),options.Energy=job.energy;end
  if isfield(job,'recovery_profile')
   options.Integration=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005, ...
      'EventValueTolerance',1e-10,'EventTimeTolerance',1e-12,'SimultaneousTimeTolerance',1e-10,'ArmingTolerance',1e-9);
   options.ReplayIntegration=struct('RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.00025, ...
      'EventValueTolerance',1e-11,'EventTimeTolerance',1e-13,'SimultaneousTimeTolerance',1e-11);
   options.SolverOptions.Algorithm='newton';options.SolverOptions.StepTolerance=1e-13;
   options.SolverOptions.FunctionTolerance=1e-13;
   options.SolverOptions.Jacobian=ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-7));
   r.recovery_profile=job.recovery_profile;
   seed.provenance=struct('origin','tight-forward recovery from a finite unadmitted candidate', ...
      'source_core',identity(job.source),'source_index',job.index,'prior_finite_report',identity(job.progress_seed_report), ...
      'original_source_state',r.original_source_state,'new_predictor_state',seed.state,'independent_admission_required',true);
  end
  [orbit,report]=PeriodicSolutionSolver_v3(seed,options);
  r.accepted=report.accepted;r.status=report.status;r.file=file;
  if r.accepted
   r.metrics=metrics(orbit,report);save(file,'orbit','report','r','-v7.3');
   try
    fine=plainFine(orbit,report,ctx);r.fine_replays_passed=all(cellfun(@(v)v.passed,fine));
   catch fineError
    r.fine_replays_passed=false;r.fine_replay_failure=exception(fineError);r.status='accepted_fine_replay_incomplete';fine={};
   end
   r.forward_domain_eligible=r.metrics.matched_flight_apex_velocity>=-1e-8;
   if startsWith(job.id,'B_')&&r.forward_domain_eligible
    for sign=[-1 1]
     next{end+1}=struct('kind','amplitude-correction','id',sprintf('%s_amp_%s',job.id,signName(sign)), ...
      'source',file,'symmetry','left-right','target',orbit.initial_state(7)-orbit.initial_state(11)+sign*.001,'direction',sign,'depth',1); %#ok<AGROW>
    end
   elseif (isfield(job,'component')&&job.component<=3)||(isfield(job,'enqueue_sector')&&job.enqueue_sector)
    next{end+1}=struct('kind','spectrum','id',[job.id,'_spectrum'],'source',file,'symmetry','left-right');
   end
   if isfield(job,'matching_reference_file')&&isfile(V3Path_v3(job.matching_reference_file))
    assert(strcmp(RoundSHA256_v3(job.matching_reference_file),job.matching_reference_sha256),'PKBoundingCampaign:MatchedReference','The registered B reference changed.');
    b=load(V3Path_v3(job.matching_reference_file),'orbit','report');difference=orbit.initial_state-b.orbit.initial_state;difference(1)=0;
    r.energy_matched_comparison=struct('reference',identity(job.matching_reference_file),'nongauge_difference',difference(2:end), ...
        'scaled_state_distance',norm(difference(2:end)./max(1,abs(orbit.initial_state(2:end)))), ...
        'energy_error',r.metrics.energy-QuadrupedEnergy_v3.evaluate(b.orbit.initial_state,b.orbit.initial_mode,b.orbit.parameter), ...
        'mode_agreement',isequal(orbit.initial_mode,b.orbit.initial_mode), ...
        'scope','Specified energy-matched current PK family sample, not a minimum over every PK component or attachment evidence.');
   end
  else,r.failure=firstFailure(report);end
  save(file,'orbit','report','r','-v7.3');
  if exist('fine','var'),save(file,'fine','-append');end
 case 'amplitude-correction'
  a=load(V3Path_v3(job.source),'orbit','report');base=a.orbit;options=service(job.symmetry,ctx);
  [sourceVelocity,sourcePhase]=FlightApexObservable_v3(base);
  if sourceVelocity < -1e-8
   r.status='outside_registered_forward_domain';r.source_point_admitted=a.report.accepted;r.phase_match=sourcePhase;
   r.scope='Reverse-velocity control remains valid; this is no physical endpoint or nonexistence conclusion.';return
  end
  map=makeMap(base,options.Integration,ctx);problem=PeriodicOrbitResidual_v3(map,base.initial_state);
  family=EnergyFamilyResidual_v3(problem,base.initial_state,base.initial_mode,base.parameter,struct('Symmetry',job.symmetry));
  u=family.packState(base.initial_state);E=QuadrupedEnergy_v3.evaluate(base.initial_state,base.initial_mode,base.parameter);
  normal=zeros(numel(u)+1,1);normal(family.CoordinateIndices==7)=1;normal(family.CoordinateIndices==11)=-1;
  reference=[u;E];current=base.initial_state(7)-base.initial_state(11);delta=job.target-current;
  guess=u+delta*normal(1:end-1)/sum(normal.^2);x=family.fullState(guess);
  options.FamilyConstraint='amplitude';options.Constraint=struct('reference',reference,'normal',normal,'target',delta);
  bounded=ConstrainedEnergyResidual_v3(family,[],options.Constraint,[]);
  scale=max(1,abs(reference));if isfield(job,'metric_scale'),scale=job.metric_scale;end
  r.metric_scale=scale;wguess=[guess;E];
  locality=struct('predictor',wguess,'base',reference,'scale',scale, ...
      'predictor_radius',max(.005,5*abs(delta)),'base_radius',max(.01,10*abs(delta)));
  options.Residual=ContinuationAdmissionResidual_v3(bounded,[base.parameter;E],11,[],locality);
  options.Coordinates=wguess;options.AugmentedParameter=[base.parameter;E];
  [orbit,report]=PeriodicSolutionSolver_v3(seedStruct(base,x,base.initial_mode,base.parameter),options);
  r.accepted=report.accepted;r.status=report.status;r.file=file;r.selector_definition='alpha_BL-alpha_FL at the declared section, signed; no ancestry inferred';
  if r.accepted
   displacement=([family.packState(orbit.initial_state);QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter)]-reference)./scale;
   r.scaled_adjacency_distance=norm(displacement);r.metrics=metrics(orbit,report);
   r.adjacency_certified=r.scaled_adjacency_distance<=max(.02,10*abs(delta))&&string(report.classification.validated_gait_type)=="B";
   if r.adjacency_certified
    next{end+1}=struct('kind','continuation','id',[job.id,'_PAL'],'source',file,'symmetry','left-right','direction',job.direction,'initial_source',job.source,'metric_scale',scale);
    if job.direction<0&&abs(job.target)>1e-5
     next{end+1}=struct('kind','amplitude-correction','id',sprintf('amp_%06d_smaller',numel(state.records)+1),'source',file,'symmetry','left-right', ...
      'target',max(1e-6,job.target-min(.01,.001*2^job.depth)),'direction',-1,'depth',job.depth+1,'metric_scale',scale);
    end
   else,r.status='admitted_root_without_local_adjacency';end
  else,r.failure=firstFailure(report);end
  save(file,'orbit','report','r','-v7.3');
 case 'continuation'
  a=load(V3Path_v3(job.source),'orbit','report');base=a.orbit;options=service(job.symmetry,ctx);map=makeMap(base,options.Integration,ctx);
  problem=PeriodicOrbitResidual_v3(map,base.initial_state);
  family=EnergyFamilyResidual_v3(problem,base.initial_state,base.initial_mode,base.parameter,struct('Symmetry',job.symmetry));
  progressFile=fullfile(o.OutputFolder,[job.id,'_progress.mat']);resumePrefix=[];
  previous=load(V3Path_v3(job.initial_source),'orbit');prior=previous.orbit;
  if isfile(progressFile)
   saved=load(progressFile,'progress');assert(strcmp(saved.progress.source_sha256,RoundSHA256_v3(job.source)), ...
      'PKBoundingCampaign:ProgressSource','An interrupted action must retain its immutable source.');
   if ~isempty(saved.progress.branch.points)
    resumePrefix=saved.progress.branch;point=resumePrefix.points(end);base=point.orbit;
    if numel(resumePrefix.points)>1,prior=resumePrefix.points(end-1).orbit;end
    map=makeMap(base,options.Integration,ctx);problem=PeriodicOrbitResidual_v3(map,base.initial_state);
    family=EnergyFamilyResidual_v3(problem,base.initial_state,base.initial_mode,base.parameter,struct('Symmetry',job.symmetry));
   end
  end
  pal=struct('Symmetry',job.symmetry,'StepSize',.001,'MinimumStepSize',1e-6,'MaximumStepSize',.01, ...
   'MaxPoints',o.ContinuePointsPerAction,'InitialDirection',job.direction,'MaxWallSeconds',min(300,remaining(ctx)), ...
   'PredictorMode','secant','ServiceOptions',options,'RootSolver',RootSolver_v3(struct('Algorithm','newton','UseBroyden',true,'OptimalityTolerance',1e-14, ...
      'InitialTrustRadius',.02,'MaximumTrustRadius',.1,'MaxIterations',15,'MaxFunctionEvaluations',1500,'RunContext',ctx, ...
      'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6)))), ...
   'ParentBranchDistanceFunction',@(u,p,q)syncDistance(family.fullState(u),p,q),'ParentDistanceTolerance',1e-7, ...
   'CheckpointFunction',@(branch)savePALProgress(progressFile,branch,job,ctx));
  r.parent_exclusion_scope='Distance to the linear PK synchrony/pitch subspace is a lower bound for collapse prevention; matched PK-family distance and attachment remain unmeasured.';
  pal.Scale=max(1,abs([family.packState(prior.initial_state);QuadrupedEnergy_v3.evaluate(prior.initial_state,prior.initial_mode,prior.parameter)]));
  if isfield(job,'metric_scale'),pal.Scale=job.metric_scale;end
  if ~isempty(resumePrefix)
   if isfield(job,'metric_scale'),assert(isequal(job.metric_scale,resumePrefix.metric.scale),'PKBoundingCampaign:MetricChanged','Resume must preserve its registered metric.');end
   pal.Scale=resumePrefix.metric.scale;
  end
  job.metric_scale=pal.Scale;
  pal.CheckpointFunction=@(branch)savePALProgress(progressFile,branch,job,ctx);
  r.metric_scale=pal.Scale;r.progress_file=progressFile;
  if isequal(prior.initial_mode,base.initial_mode)
   pal.InitialTangent=[family.packState(base.initial_state)-family.packState(prior.initial_state); ...
       QuadrupedEnergy_v3.evaluate(base.initial_state,base.initial_mode,base.parameter)-QuadrupedEnergy_v3.evaluate(prior.initial_state,prior.initial_mode,prior.parameter)];
  end
  [branch,~]=FixedParameterContinuation_v3.run(problem,problem.packState(base.initial_state),base.parameter,base.initial_mode,pal);
  r.accepted=~isempty(branch.points);r.status=branch.status;r.file=file;r.point_count=numel(branch.points);
  velocities=arrayfun(@(point)FlightApexObservable_v3(point.orbit),branch.points);
  r.forward_domain_eligible=velocities>=-1e-8;r.reference_flight_velocities=velocities;
  r.scientific_target_completed=false;r.terminal_boundary=false;
  r.failure_or_stop=branch.terminationReason;save(file,'branch','r','-v7.3');
  if ~isempty(resumePrefix),save(file,'resumePrefix','-append');r.resumed_accepted_prefix=true;end
  if numel(branch.points)>1
   last=branch.points(end);orbit=last.orbit;report=last.solverInfo.periodic_solution_report;
   r.metrics=metrics(orbit,report);save(file,'orbit','report','r','-append');
   if all(r.forward_domain_eligible)
    next{end+1}=struct('kind','continuation','id',sprintf('PAL_%06d_%s',numel(state.records)+1,signName(job.direction)),'source',file,'symmetry',job.symmetry, ...
       'direction',job.direction,'initial_source',job.source,'metric_scale',pal.Scale);
   else
    r.forward_zero_boundary_localization_required=true;
    next{end+1}=struct('kind','recovery-frontier','id',[job.id,'_velocity_zero'],'source',file, ...
       'reason','Localize the signed reference-flight velocity zero using the retained admitted interior/bracketing sequence; no terminal certificate is yet established.');
   end
  else
   if branch.interrupted
    r.status='interrupted_resumable';next={job};
   else
    r.status='unresolved_tangent_or_corrector_frontier';
    next{end+1}=struct('kind','recovery-frontier','id',[job.id,'_chart_recovery'],'source',file,'reason',r.failure_or_stop);
   end
  end
 case 'spectrum'
  a=load(V3Path_v3(job.source),'orbit','report');audit=PKBoundingSectorAudit_v3(a.orbit,a.report,ctx);
  r.status='paired_sector_directional_evidence_only';r.file=file;r.sector_evidence=audit;
  r.action_execution_completed=~audit.resource_interrupted;
  r.scope='Feasible physical paired perturbations; no common C1/C2, full spectrum, matched parent crossing or attachment inferred.';
  save(file,'audit','r','-v7.3');
  next{end+1}=struct('kind','full-spectrum','id',[job.id,'_full'],'source',job.source,'symmetry',job.symmetry);
 case 'full-spectrum'
  a=load(V3Path_v3(job.source),'orbit','report');base=a.orbit;results=cell(2,3);steps=[1e-4 5e-5 2.5e-5];
  for profile=1:2
   settings=struct('RelTol',1e-11/10^(profile-1),'AbsTol',1e-13/10^(profile-1),'MaxStep',.001/2^(profile-1));
   map=makeMap(base,settings,ctx,a.report);
   for k=1:3
    ctx.check();try
     analyzer=FloquetAnalysis_v3(struct('RelativeStep',steps(k),'Differencing','central'));
     results{profile,k}=analyzer.analyze(map,base.initial_state,base.initial_mode,base.parameter);
    catch err,results{profile,k}=struct('reliable',false,'failure',exception(err));end
   end
  end
  r.status='derivative_evidence_only';r.file=file;
  r.reliable_profiles=cellfun(@(z)isfield(z,'reliable')&&z.reliable,results);
  r.scope='Full physical and energy-leaf spectra are retained only where computed; no arbitrary near-unit eigenvalues removed, no bifurcation inferred.';
  save(file,'results','steps','r','-v7.3');
 case 'recovery-frontier'
  r.status='neighboring_mode_section_or_event_chart_repair_required';r.reason=job.reason;
  r.scope='Queued scientific frontier; no terminal obstruction or nonexistence claim.';
 case 'amplitude-acquisition'
  output=fullfile(o.OutputFolder,'Shrinking_B_20261106');
  if isfield(job,'output_folder_name'),output=fullfile(o.OutputFolder,job.output_folder_name);end
  recoveryReason=o.RecoveryReason;
  if isempty(recoveryReason),recoveryReason='Registered continuation of decreasing-amplitude native predictors with the same physical admission contract.';end
  acquisitionOptions=struct('SourceFiles',{{job.source,job.initial_source}}, ...
     'Targets',job.targets,'OutputFolder',output,'RunContext',ctx,'MaxWallSeconds',remaining(ctx), ...
     'MaxPointWallSeconds',remaining(ctx),'RecoveryReason',recoveryReason, ...
     'StartFromAdmittedBase',o.AmplitudeStartFromAdmittedBase,'MaxIterations',o.AmplitudeMaxIterations);
  if ~isempty(fieldnames(o.AmplitudeAcquisitionIntegration))
   acquisitionOptions.AcquisitionIntegration=o.AmplitudeAcquisitionIntegration;
  end
  amplitude_state=AcquireBoundingAmplitude_v3(acquisitionOptions);
  r.accepted=any(cellfun(@(point)point.accepted,amplitude_state.records));
  r.admitted_points_total=sum(cellfun(@(point)point.accepted,amplitude_state.records));
  r.status=amplitude_state.status;r.amplitude_output_folder=output;r.file=file;
  r.amplitude_targets_completed=amplitude_state.amplitude_targets_completed;
  r.scientific_target_completed=false;r.attachment_resolved=false;
  save(file,'amplitude_state','r','-v7.3');
  if ~amplitude_state.amplitude_targets_completed&&~strcmp(amplitude_state.status,'unresolved_amplitude_chart_frontier')
   next={job};
  end
 case 'parent-family-comparison'
  comparison_state=CompareBoundingToPKFamily_v3(struct('OutputFolder',fullfile(o.OutputFolder,'Matched_PK_20261106'), ...
    'RunContext',ctx,'MaxWallSeconds',remaining(ctx),'MaxPointWallSeconds',min(300,remaining(ctx)), ...
    'RecoveryReason',o.RecoveryReason));
  r.accepted=any(cellfun(@(point)point.accepted,comparison_state.records));
  r.status=comparison_state.status;r.file=file;r.attachment_resolved=false;r.scientific_target_completed=false;
  r.phase_output_folder=fullfile(o.OutputFolder,'Matched_PK_20261106');
  save(file,'comparison_state','r','-v7.3');
  if strcmp(comparison_state.status,'resource_interruption_resumable'),next={job};end
 case 'opposite-side-acquisition'
  oppositeOptions=struct('ParentSourceFile',job.source,'OutputFolder',fullfile(o.OutputFolder,'Opposite_B_20261106'), ...
   'RunContext',ctx,'MaxWallSeconds',remaining(ctx),'MaxPointWallSeconds',remaining(ctx), ...
   'RecoveryReason',o.RecoveryReason,'RecoverFrontiers',o.RecoverFrontiers,'MaxIterations',o.OppositeMaxIterations);
  if ~isempty(fieldnames(o.AmplitudeAcquisitionIntegration))
   oppositeOptions.AcquisitionIntegration=o.AmplitudeAcquisitionIntegration;
  end
  opposite_state=AcquireOppositeBoundingSide_v3(oppositeOptions);
  r.accepted=any(cellfun(@(point)point.accepted,opposite_state.records));
  r.status=opposite_state.status;r.file=file;r.attachment_resolved=false;r.scientific_target_completed=false;
  r.registered_samples_completed=opposite_state.registered_samples_completed;
  r.action_execution_completed=opposite_state.registered_samples_completed;
  r.phase_output_folder=fullfile(o.OutputFolder,'Opposite_B_20261106');
  save(file,'opposite_state','r','-v7.3');
  if strcmp(opposite_state.status,'resource_interruption_resumable'),next={job};end
 otherwise,error('PKBoundingCampaign:Kind','Unknown action %s.',job.kind);
end
if isfield(r,'source_identity'),assert(strcmp(r.source_identity.sha256,RoundSHA256_v3(r.source_identity.path)), ...
    'PKBoundingCampaign:SourceChanged','Source bytes changed during the action.');end
end

function options=service(symmetry,ctx)
options=struct('Symmetry',symmetry,'Integration',struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001), ...
 'ReplayIntegration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005), ...
 'MaxWallSeconds',min(240,remaining(ctx)),'TraceFailure',false,'RunContext',ctx, ...
 'SolverOptions',struct('MaxIterations',20,'MaxFunctionEvaluations',2000,'InitialTrustRadius',.02,'MaximumTrustRadius',.1, ...
 'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
end
function map=makeMap(orbit,settings,ctx,admission)
policy=BLMarkedApexReturnPolicy_v3();
if nargin>=4
 [policy,evidence]=RecordedReturnPolicy_v3(admission);
 assert(evidence.complete,'PKBoundingCampaign:Policy','A complete recorded actual return policy is required.');
elseif isstruct(orbit.section_chart)&&isfield(orbit.section_chart,'BL_touchdowns_per_return')
 policy=BLMarkedApexReturnPolicy_v3(struct('BLTouchdownsPerReturn',orbit.section_chart.BL_touchdowns_per_return));
elseif ~contains(string(orbit.return_policy_name),'BL-marked')
 error('PKBoundingCampaign:Policy','Restore a complete actual policy before campaign use.');
end
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy,struct('MaxReturnTime',30,'MaxSectionCrossings',64,'RunContext',ctx));
end
function [x,q,transport]=selectBLMark(x,q,p,ctx)
settings=struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001);
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings), ...
 FirstReturnPolicy_v3(),struct('MaxReturnTime',30,'MaxSectionCrossings',1,'RunContext',ctx));
phase=0;history={};
for k=0:63
 [next,info]=map.evaluate(x,q,p);events=info.event_history;
 td=[];for j=1:numel(events),[leg,kind]=HybridCycleData_v3.eventIdentity(events(j),QuadrupedSchema_v3.shared());if isequal(leg,1)&&kind=="touchdown",td=events(j).time;break;end,end
 history{end+1}=struct('phase',phase,'state',x,'mode',q,'next_return_time',info.return_time,'BL_touchdown_time',td); %#ok<AGROW>
 if ~isempty(td)&&td>1e-10&&td<info.return_time-1e-10
  transport=struct('method','Actual native forward apex maps followed by new strict target BL marking', ...
   'apex_steps',k,'time_shift',phase,'history',{history},'derivative_conjugacy_claimed',false);x(1)=0;return
 end
 phase=phase+info.return_time;x=next;x(1)=0;q=info.final_mode;
end
error('PKBoundingCampaign:ReflectionSection','No target BL-marked apex located within registered 64-crossing scope.');
end
function seed=seedStruct(base,x,q,p)
seed=struct('state',x,'mode',q,'parameter',p,'return_policy',base.return_policy_name,'occurrence',1, ...
 'provenance',struct('origin','campaign predictor from admitted source; requires fresh physical correction','original_state',base.initial_state));
if isstruct(base.section_chart)&&isfield(base.section_chart,'BL_touchdowns_per_return'),seed.occurrence=base.section_chart.BL_touchdowns_per_return;end
end
function fine=plainFine(orbit,report,ctx)
fine=cell(1,2);steps=[.0005 .00025];
for k=1:2
 settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',steps(k));map=makeMap(orbit,settings,ctx,report);
 [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);residual=next-orbit.initial_state;residual(1)=0;
 replayOrbit=HybridOrbit_v3(struct('initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode,'parameter',orbit.parameter, ...
    'period',info.return_time,'stride_displacement',next-orbit.initial_state,'trajectory',info.trajectory,'event_history',info.event_history));
 data=HybridCycleData_v3.unpack(replayOrbit);H=zeros(numel(data.time),1);
 for row=1:numel(H),H(row)=QuadrupedEnergy_v3.evaluate(data.state(row,:).',data.mode(row,:).',orbit.parameter);end
 energyVariation=max(abs(H-H(1)));viability=ContactViabilityAudit_v3(replayOrbit);
 modeClosed=isequal(logical(info.final_mode(:)),logical(orbit.initial_mode(:)));
 fine{k}=struct('MaxStep',steps(k),'effective_options',map.Simulator.Options,'full_residual',residual, ...
  'full_norm',norm(residual,inf),'mode_closed',modeClosed,'energy_variation',energyVariation,'contact_viability',viability, ...
  'map_info',info,'passed',norm(residual,inf)<=report.acceptance.FullClosureTolerance&&modeClosed&&info.admissible&& ...
    energyVariation<=report.acceptance.EnergyTolerance&&viability.necessary_viability_passed);
end
end
function m=metrics(orbit,report)
classification=report.classification;
m=struct('native_label',char(classification.validated_gait_type),'canonical_label',char(classification.canonical_point_label), ...
 'flight_count',classification.primitive_flight_count,'per_flight_postures',classification.all_per_flight_postures, ...
 'energy',QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter),'period',orbit.period, ...
 'section_velocity',orbit.initial_state(2),'mean_signed_velocity',OrbitSpeed_v3(orbit).mean_signed_velocity, ...
 'amplitude',orbit.initial_state(7)-orbit.initial_state(11),'matched_flight_apex_velocity',NaN,'phase_match',struct(), ...
 'full_closure',report.full_closure,'physical_margins',orbit.minimum_physical_margins, ...
 'attachment','unresolved','physical_component_identity','unresolved until adjacent admitted links are retained');
[m.matched_flight_apex_velocity,m.phase_match]=FlightApexObservable_v3(orbit);
end
function d=syncDistance(x,~,~)
if numel(x)~=14,d=Inf;return;end
d=norm([x(7)-x(11);x(8)-x(12);x(5);x(6)]);
end
function out=firstFailure(report)
out=struct('stage',report.failure_stage,'primary',report.primary_failure,'finalization',report.finalization_failure,'replay',report.replay_failure);
end
function value=remaining(ctx)
snapshot=ctx.snapshot();value=max(.001,snapshot.max_wall_seconds-snapshot.elapsed_seconds);
end
function value=identity(file),value=struct('path',canonical(file),'sha256',RoundSHA256_v3(file));end
function value=canonical(file),value=char(java.io.File(char(file)).getCanonicalPath());end
function value=utc(),value=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));end
function value=exception(err),value=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function value=signName(sign),if sign<0,value='minus';else,value='plus';end,end
function out=methodEpoch()
names={'RunPKBoundingCampaign_v3','V3Path_v3','AuditLegacyBounding_v3','ForeHindReflection_v3','PeriodicSolutionSolver_v3','RootSolver_v3','PoincareMap_v3','HybridSimulator_v3','EventDetector_v3','GaitIdentification_v3','EnergyFamilyResidual_v3','PseudoArclengthContinuation_v3'};
out=cell(size(names));for k=1:numel(names),out{k}=struct('name',names{k},'sha256',RoundSHA256_v3(which(names{k})));end
end
function epoch=sourceEpoch(root)
folders={'1_Dynamic_Frameworks','3_Numerical_Continuation','4_Solution_Management'};files={fullfile(root,'RunPKBoundingCampaign_v3.m'),fullfile(root,'PKBoundingSectorAudit_v3.m'),fullfile(root,'RegisterCurrentPKControls_v3.m'),fullfile(root,'AcquireBoundingAmplitude_v3.m'),fullfile(root,'CompareBoundingToPKFamily_v3.m'),fullfile(root,'ValidateAcquisitionProfile_v3.m'),fullfile(root,'AcquireOppositeBoundingSide_v3.m'),fullfile(root,'AcquirePKBoundingPredictors_v3.m')};
for k=1:numel(folders),d=dir(fullfile(root,folders{k},'**','*.m'));files=[files,arrayfun(@(a)fullfile(a.folder,a.name),d,'UniformOutput',false).'];end %#ok<AGROW>
epoch=cell(size(files));for k=1:numel(files),epoch{k}=identity(files{k});epoch{k}.relative_path=erase(files{k},[root,filesep]);end
end
function yes=epochUnchanged(epoch)
yes=true;for k=1:numel(epoch),yes=yes&&strcmp(epoch{k}.sha256,RoundSHA256_v3(epoch{k}.path));end
end
function savePALProgress(file,branch,job,context)
progress=struct('schema','native-PAL-accepted-progress-v1','branch',branch,'job',job, ...
 'source_sha256',RoundSHA256_v3(job.source),'run_context',context.snapshot(),'utc',utc());
stage=[tempname(fileparts(file)),'.mat'];save(stage,'progress','-v7.3');
[ok,msg]=movefile(stage,file,'f');assert(ok,'PKBoundingCampaign:PALCheckpoint','%s',msg);
end
function writeStatus(state,folder)
f=fopen(fullfile(folder,'status.md'),'w');clean=onCleanup(@()fclose(f)); %#ok<NASGU>
fprintf(f,'# PK-to-bounding native campaign\n\nStatus: **%s**. Resume count: %d.\n\n',state.status,state.resume_count);
fprintf(f,'Scientific completion requires both localized attachment evidence and connected target coverage. Neither elapsed execution nor admitted isolated controls establishes either.\n\n');
fprintf(f,'| Historical family | Registered apex velocity target | Connected coverage established | Attachment |\n|---|---|---|---|\n');
for name={'BG','BE'}
 a=state.legacy.families.(name{1});fprintf(f,'| %s | [%.16g, %.16g] | No full interval certified | Unresolved |\n',name{1},a.target_apex_velocity_interval);
end
fprintf(f,'\n| Action | Accepted point(s) | Outcome |\n|---|---|---|\n');
for k=1:numel(state.records),r=state.records{k};fprintf(f,'| %s | %d | %s |\n',r.id,r.accepted,strrep(r.status,'_',' '));end
fprintf(f,'\nPending actions: %d. Failed frontiers retained: %d. No terminal physical endpoint has been certified.\n',numel(state.queue),numel(state.frontiers));
end
function makeFigures(state,folder)
rows={};for k=1:numel(state.records),r=state.records{k};if r.accepted&&isfield(r,'metrics'),rows{end+1}=r.metrics;end,end %#ok<AGROW>
if isempty(rows),return;end
v=cellfun(@(r)r.matched_flight_apex_velocity,rows);E=cellfun(@(r)r.energy,rows);A=cellfun(@(r)r.amplitude,rows);T=cellfun(@(r)r.period,rows);
fig=figure('Visible','off','Color','w');clean=onCleanup(@()close(fig)); %#ok<NASGU>
tiledlayout(2,2);nexttile;scatter(v,E,24,'filled');xlabel('Reference flight apex v_x');ylabel('Energy');
nexttile;scatter(v,A,24,'filled');xlabel('Reference flight apex v_x');ylabel('Section angle difference');
nexttile;scatter(v,T,24,'filled');xlabel('Reference flight apex v_x');ylabel('Primitive period');
nexttile;semilogy(v,cellfun(@(r)r.full_closure,rows),'o');xlabel('Reference flight apex v_x');ylabel('Full nongauge closure');
sgtitle('Fresh admitted samples only; no connecting curves or attachment inferred');
exportgraphics(fig,fullfile(folder,'admitted_samples.png'));savefig(fig,fullfile(folder,'admitted_samples.fig'));
end
