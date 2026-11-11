function state=CompareBoundingToPKFamily_v3(options)
%COMPAREBOUNDINGTOPKFAMILY_V3 Fresh energy-matched local PK family samples.
% Shared PSS is the only admission service. Matching conserved energy does
% not prove global nearest-family distance, attachment, or a bifurcation.
if nargin<1,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
campaign=fullfile(root,'Research_v3','PKBounding','Campaign_20261106');
o=struct('SourceFiles',{{}},'ParentSourceFile',fullfile(campaign, ...
 'PK_current_long_energy_matched_recovery_recovery_attempt_00026.mat'), ...
 'OutputFolder',fullfile(root,'Research_v3','PKBounding','Matched_PK_20261106'), ...
 'RunContext',[],'MaxWallSeconds',900,'MaxPointWallSeconds',240, ...
 'MaxPoints',Inf,'Resume',true,'RecoveryReason','','MaximumScaledParentStep',.12, ...
 'PredictorMethod','nearest-current-core','CoreSourceFile',fullfile(root,'Research_v3','C1', ...
 'Compact_Exports_20261030','PK15h_20261104_FinalCurrentWorkingCoreSet01','C1_PK_Component_0001_WorkingCore29.mat'), ...
 'ExpectedCoreSHA','f76a21ac424bab9d60bdda484c5ac217dcc4769ba7c3659acf33df5f785728db');
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'CompareBoundingToPK:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
validateattributes(o.MaxWallSeconds,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.MaxPointWallSeconds,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.MaximumScaledParentStep,{'numeric'},{'scalar','positive','finite'});
assert(ismember(o.PredictorMethod,{'nearest-current-core','kinetic-pivot'}),'CompareBoundingToPK:Predictor','Unknown registered predictor method.');
assert(isscalar(o.MaxPoints)&&o.MaxPoints>0&&(isinf(o.MaxPoints)||o.MaxPoints==floor(o.MaxPoints)), ...
 'CompareBoundingToPK:MaxPoints','Use a positive integer point count or Inf.');
assert(startsWith(canonical(o.OutputFolder),[canonical(root),filesep]),'CompareBoundingToPK:Scope','Keep all output under v3.');
if isempty(o.SourceFiles),o.SourceFiles=discover(root);end
assert(iscell(o.SourceFiles)&&~isempty(o.SourceFiles),'CompareBoundingToPK:Sources','Supply admitted B files, or first admit the registered shrinking targets.');
inputSources=cellfun(@identity,o.SourceFiles(:).','UniformOutput',false);initialParent=identity(o.ParentSourceFile);
epoch=methodEpoch();context=o.RunContext;
if isempty(context),context=NumericalRunContext_v3(['PK-energy-match-',char(java.util.UUID.randomUUID())],o.MaxWallSeconds);end
assert(isa(context,'NumericalRunContext_v3'),'CompareBoundingToPK:Context','Inherit one native run context.');context.check();
checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');
if isfile(checkpoint)
 assert(o.Resume,'CompareBoundingToPK:Existing','Resume the existing folder or choose an independent output folder.');
 z=load(checkpoint,'state');state=z.state;
 assert(isequaln(state.configuration.initial_parent,initialParent),'CompareBoundingToPK:ParentChanged','Initial PK source identity is immutable.');
 assert(state.configuration.maximum_scaled_parent_step==o.MaximumScaledParentStep,'CompareBoundingToPK:MetricChanged','The parent locality bound is immutable.');
 for k=1:numel(state.sources),verify(state.sources{k});end;verify(state.configuration.initial_parent);verify(state.last_parent);
 if isfield(state,'auxiliary_source_registrations'),for k=1:numel(state.auxiliary_source_registrations),verify(state.auxiliary_source_registrations{k});end,end
 if ~isequaln(epoch,state.invocations{end}.method_epoch)
  assert(~isempty(o.RecoveryReason),'CompareBoundingToPK:EpochChanged','Record a reason before resuming with changed methods.');
 end
 state.resume_count=state.resume_count+1;
else
 parent=loadPoint(initialParent);assert(strcmp(parent.report.classification.validated_gait_type,'PK'),'CompareBoundingToPK:Parent','An admitted PK control is required.');
 state=struct('schema','local-energy-matched-PK-family-comparison-v1', ...
  'configuration',struct('root',canonical(root),'initial_parent',initialParent, ...
  'physical_parameter',principal(),'frozen_full_state_scale',max(1,abs(parent.orbit.initial_state(:))), ...
  'maximum_scaled_parent_step',o.MaximumScaledParentStep, ...
  'matching_rule','Fixed actual daughter energy on the tracked positive long PK family; no global nearest-family claim.', ...
  'solver_profile','Shared PSS newton, FD1e-6, FunctionTolerance1e-11, ResidualAcceptance1e-10, StepTolerance1e-13, unchanged physical gates.'), ...
  'sources',{{}},'queue',{{}},'records',{{}},'frontiers',{{}},'invocations',{{}}, ...
  'inflight',[],'next_attempt',1,'resume_count',0,'last_parent',initialParent,'status','initialized');
end
if strcmp(o.PredictorMethod,'nearest-current-core')
 coreIdentity=identity(o.CoreSourceFile);
 assert(strcmp(coreIdentity.sha256,o.ExpectedCoreSHA),'CompareBoundingToPK:CoreSHA','Authoritative current-core identity changed.');
 if ~isfield(state,'auxiliary_source_registrations'),state.auxiliary_source_registrations={};end
 if ~any(cellfun(@(r)isequaln(r,coreIdentity),state.auxiliary_source_registrations)),state.auxiliary_source_registrations{end+1}=coreIdentity;end
end
for k=1:numel(inputSources)
 source=inputSources{k};verify(source);matches=find(cellfun(@(r)strcmp(r.path,source.path),state.sources));
 if ~isempty(matches)
  assert(isscalar(matches)&&isequaln(state.sources{matches},source),'CompareBoundingToPK:SourceChanged','A registered B artifact changed.');
 else
  state.sources{end+1}=source;state.queue{end+1}=numel(state.sources);
 end
end
invocation=struct('utc',utc(),'method_epoch',{epoch},'context_identity',context.Identity, ...
 'operational_max_wall_seconds',o.MaxWallSeconds,'max_points',o.MaxPoints,'recovery_reason',o.RecoveryReason,'predictor_method',o.PredictorMethod);
state.invocations{end+1}=invocation;
if ~isempty(state.inflight)
 pending=state.inflight;
 if isfile(pending.result_file)
  z=load(pending.result_file,'record');assert(isequaln(z.record.bounding_source,state.sources{pending.source_index}));
  state=commit(state,z.record);
 else
  state.queue=[{pending.source_index},state.queue];
 end
 state.inflight=[];
end
if ~isfolder(o.OutputFolder),mkdir(o.OutputFolder);end
if strcmp(state.status,'unresolved_parent_or_common_chart_frontier')&&isempty(o.RecoveryReason)
 state.invocations{end}.end_utc=utc();store();return
end
state.status='running_scientifically_incomplete';completed=0;store();
while ~isempty(state.queue)&&completed<o.MaxPoints
 try
  context.check();
 catch err
  state.status='resource_interruption_resumable';state.last_exception=exception(err);break
 end
 index=state.queue{1};state.queue(1)=[];attempt=state.next_attempt;state.next_attempt=attempt+1;
 file=fullfile(o.OutputFolder,sprintf('match_%04d_attempt_%04d.mat',index,attempt));
 assert(~isfile(file),'CompareBoundingToPK:Overwrite','Per-point results are immutable.');
 state.inflight=struct('source_index',index,'result_file',file);store();
 fprintf('[PK family match] START source=%d attempt=%d\n',index,attempt);
 record=struct('source_index',index,'result_file',file,'bounding_source',state.sources{index}, ...
  'previous_parent_source',state.last_parent,'accepted',false,'comparison_qualified',false, ...
  'status','started','method_epoch',{epoch},'utc',utc(),'resource_interruption',false);
 orbit=[];report=struct();fine={};
 try
  daughter=loadPoint(record.bounding_source);parent=loadPoint(state.last_parent);
  assert(strcmp(daughter.report.classification.validated_gait_type,'B'),'CompareBoundingToPK:Daughter','A shared-admitted B point is required.');
  E=QuadrupedEnergy_v3.evaluate(daughter.orbit.initial_state,daughter.orbit.initial_mode,daughter.orbit.parameter);
  record.bounding_energy=E;record.bounding_signed_amplitude=odd(daughter.orbit.initial_state);record.bounding_signed_amplitude=record.bounding_signed_amplitude(3);
  [policy,policyEvidence]=policyOf(parent.report);record.parent_policy_evidence=policyEvidence;
  predictorOrbit=parent.orbit;
  if strcmp(o.PredictorMethod,'nearest-current-core')
   [predictorOrbit,coreReport,corePoint,selection]=corePredictor(E,o);
   [policy,policyEvidence]=policyOf(coreReport);record.predictor_policy_evidence=policyEvidence;
   record.current_core_predictor=selection;record.current_core_point=corePoint;
  end
  seed=struct('state',predictorOrbit.initial_state,'mode',predictorOrbit.initial_mode,'parameter',principal(), ...
   'return_policy',policy,'occurrence',policy.BLTouchdownsPerReturn, ...
   'provenance',struct('kind','tracked-fixed-energy-PK-family-sample','parent_source',state.last_parent,'bounding_source',record.bounding_source,'target_actual_energy',E));
  oldEnergy=QuadrupedEnergy_v3.evaluate(seed.state,seed.mode,seed.parameter);
  if strcmp(o.PredictorMethod,'kinetic-pivot')
   radicand=seed.state(2)^2+2*(E-oldEnergy);
   assert(seed.state(2)>0&&radicand>0,'CompareBoundingToPK:KineticChart','A different predictor chart is required when the positive kinetic-energy pivot is lost.');
   seed.state(2)=sqrt(radicand);seed.state=QuadrupedPhysicalChart_v3.retract(seed.state,seed.mode,seed.parameter);
   record.predictor_rule='Positive kinetic pivot shift; retained explicitly as the failed-profile reproducer.';
  else
   record.predictor_rule='Unchanged public-reader current long-core positive-vx seed nearest stored native energy; H-E mismatch remains inside the coupled fixed-energy PSS equations.';
  end
  record.predictor_energy_error=QuadrupedEnergy_v3.evaluate(seed.state,seed.mode,seed.parameter)-E;
  record.original_parent_state=parent.orbit.initial_state;record.predictor_state=seed.state;
  settings=service(E,context,o);
  if isfield(parent.report,'active_coordinate_indices')
   settings.CoordinateScale=state.configuration.frozen_full_state_scale(parent.report.active_coordinate_indices);
  end
  [orbit,report]=PeriodicSolutionSolver_v3(seed,settings);
  record.accepted=report.accepted;record.status=report.status;
  if record.accepted
   assert(numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates)));
   assert(strcmp(report.classification.validated_gait_type,'PK'),'CompareBoundingToPK:ParentIdentity','Corrected orbit must remain PK.');
   actual=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);
   record.parent_actual_energy=actual;record.energy_error=actual-E;record.energy_match_passed=abs(actual-E)<=1e-8;
   delta=orbit.initial_state(:)-parent.orbit.initial_state(:);delta(1)=0;
   record.scaled_parent_step=norm(delta./state.configuration.frozen_full_state_scale);
   record.local_parent_adjacency_passed=record.scaled_parent_step<=o.MaximumScaledParentStep;
   fine=fineReplays(orbit,report,context);record.fine_replays_passed=all(cellfun(@(r)r.passed,fine));
   record.comparison=compare(daughter.orbit,daughter.report,orbit,report,state.configuration.frozen_full_state_scale);
   record.comparison_qualified=record.energy_match_passed&&record.local_parent_adjacency_passed&& ...
       record.fine_replays_passed&&record.comparison.common_chart_verified;
   if ~record.comparison_qualified,record.status='admitted_parent_comparison_or_locality_frontier';end
  else
   record.failure=struct('stage',report.failure_stage,'primary',report.primary_failure,'replay',report.replay_failure);
  end
 catch err
  record.status='exception';record.failure=exception(err);
  record.resource_interruption=contains(err.identifier,'Deadline')||expired(context);
 end
 record.method_epoch_unchanged=isequaln(epoch,methodEpoch());
 record.comparison_qualified=record.comparison_qualified&&record.method_epoch_unchanged;
 record.resource_interruption=record.resource_interruption||expired(context)||contains(lower(record.status),'budget');
 wrapper=struct('points',struct('orbit',orbit,'report',report));[small,storage]=CompactResearchBranch_v3(wrapper);
 orbit=small.points.orbit;report=small.points.report;record.storage_policy=storage;
 atomicResult(file,orbit,report,record,fine);state=commit(state,record);state.inflight=[];completed=completed+1;store();
 fprintf('[PK family match] END accepted=%d comparison=%d status=%s\n',record.accepted,record.comparison_qualified,record.status);
 if record.resource_interruption,state.status='resource_interruption_resumable';break;end
 if ~record.comparison_qualified,state.status='unresolved_parent_or_common_chart_frontier';break;end
end
if strcmp(state.status,'running_scientifically_incomplete')
 if isempty(state.queue),state.status='registered_local_family_samples_completed_attachment_unresolved';
 else,state.status='action_interruption_resumable';end
end
state.scientific_attachment_completed=false;state.global_nearest_family_claimed=false;
state.invocations{end}.end_utc=utc();store();
 function store(),state.last_run_context=context.snapshot();atomicState(checkpoint,state);end
end

function files=discover(root)
file=fullfile(root,'Research_v3','PKBounding','Campaign_20261106','Shrinking_B_20261106','checkpoint.mat');files={};
if ~isfile(file),file=fullfile(root,'Research_v3','PKBounding','Shrinking_B_20261106','checkpoint.mat');end
if ~isfile(file),return;end
z=load(file,'state');targets=[.60 .55 .50 .10 .05 .025 .0125];
for target=targets
 for k=numel(z.state.records):-1:1
  r=z.state.records{k};if r.accepted&&isfield(r,'actual_amplitude')&&abs(r.actual_amplitude-target)<=1e-8
   files{end+1}=r.result_file;break;end %#ok<AGROW>
 end
end
end
function [orbit,report,point,selection]=corePredictor(E,o)
source=identity(o.CoreSourceFile);assert(strcmp(source.sha256,o.ExpectedCoreSHA),'CompareBoundingToPK:CoreSHA','The current core changed.');
z=load(source.path,'solution_core29');c=z.solution_core29;
assert(strcmp(c.schema,'C1-self-contained-solution-core29-v1')&&isequal(size(c.solution_matrix),[29,621])&& ...
 all(isfinite(c.solution_matrix),'all')&&isequal(size(c.native_energy),[1,621])&&all(isfinite(c.native_energy)), ...
 'CompareBoundingToPK:CoreInventory','Require the immutable current long component inventory.');
positive=find(c.solution_matrix(2,:)>0);[~,relative]=min(abs(c.native_energy(positive)-E));index=positive(relative);
[orbit,report,point]=LoadC1WorkingSolutionCore29_v3(source.path,index,o.ExpectedCoreSHA);
assert(isequal(orbit.parameter(:),principal()));
selection=struct('source',source,'index',index,'stored_native_energy',c.native_energy(index), ...
 'target_actual_energy',E,'stored_energy_mismatch',c.native_energy(index)-E, ...
 'rule','Nearest stored native energy among positive initial-vx current long-component records; seed unchanged before coupled correction.', ...
 'qualification_inherited',false,'physical_edge_inferred_from_E_or_M',false, ...
 'scope','Hash-bound public reconstruction is only a numerical predictor; typed P/E/M membership establishes no global physical attachment.');
end
function options=service(E,context,o)
snapshot=context.snapshot();remaining=max(.001,context.MaxWallSeconds-snapshot.elapsed_seconds);
options=struct('Symmetry','pronk','Energy',E,'FamilyConstraint','fixed-energy','RunContext',context, ...
 'MaxWallSeconds',min(o.MaxPointWallSeconds,remaining),'TraceFailure',true, ...
 'Integration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.001,'EventValueTolerance',1e-10, ...
 'EventTimeTolerance',1e-12,'SimultaneousTimeTolerance',1e-10,'ArmingTolerance',1e-9), ...
 'ReplayIntegration',struct('RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.0005, ...
 'EventValueTolerance',1e-11,'EventTimeTolerance',1e-13,'SimultaneousTimeTolerance',1e-11), ...
 'SolverOptions',struct('Algorithm','newton','FunctionTolerance',1e-11,'ResidualAcceptanceTolerance',1e-10, ...
 'StepTolerance',1e-13,'OptimalityTolerance',1e-14,'MaxIterations',30,'MaxFunctionEvaluations',2000, ...
 'InitialTrustRadius',.03,'MaximumTrustRadius',.08,'UseBroyden',true, ...
 'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-6))));
end
function fine=fineReplays(orbit,report,context)
[policy,~]=policyOf(report);steps=[.0005 .00025];fine=cell(1,2);
for k=1:2
 try
 context.check();settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',steps(k), ...
  'EventValueTolerance',1e-11,'EventTimeTolerance',1e-13,'SimultaneousTimeTolerance',1e-11);
 map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy, ...
  struct('RunContext',context,'MaxReturnTime',30,'MaxSectionCrossings',64));
 [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);delta=next-orbit.initial_state;delta(1)=0;
 source=struct('trajectory',info.trajectory,'period',info.period,'parameter',orbit.parameter,'event_history',info.event_history);
 data=HybridCycleData_v3.unpack(source);energies=zeros(numel(data.time),1);
 for row=1:numel(energies)
  if mod(row,256)==0,context.check();end
  energies(row)=QuadrupedEnergy_v3.evaluate(data.state(row,:),data.mode(row,:),orbit.parameter);
 end
 variation=max(abs(energies-energies(1)));viability=ContactViabilityAudit_v3(source);
 fine{k}=struct('MaxStep',steps(k),'effective_options',map.Simulator.Options,'full_residual',delta, ...
  'full_norm',norm(delta,inf),'mode_closed',isequal(info.final_mode,orbit.initial_mode), ...
  'admissible',info.admissible,'event_history',info.event_history,'physical_margins',info.minimum_physical_margins, ...
  'sampled_energy_variation',variation,'energy_sample_scope','All recorded trajectory rows, including zero-duration reset rows.', ...
  'contact_viability',viability,'period',info.period, ...
  'passed',norm(delta,inf)<=1e-8&&isequal(info.final_mode,orbit.initial_mode)&&info.admissible&&variation<=1e-8&&viability.necessary_viability_passed);
 catch err
  fine{k}=struct('MaxStep',steps(k),'passed',false,'failure',exception(err));
  for remaining=k+1:2,fine{remaining}=struct('MaxStep',steps(remaining),'passed',false,'status','not_attempted_after_replay_failure');end
  break
 end
end
end
function result=compare(B,Br,PK,Pr,scale)
result=struct('common_chart_verified',false,'global_nearest_family_claimed',false, ...
 'attachment_claimed',false,'scope','Local fixed-actual-energy matched positive PK family sample; neither a global nearest point nor attachment proof.');
if ~isequal(B.initial_mode,PK.initial_mode),result.chart_frontier='Different physical modes require explicit common-section transport.';return;end
[pb,eb]=policyOf(Br);[pp,ep]=policyOf(Pr);
if pb.BLTouchdownsPerReturn~=pp.BLTouchdownsPerReturn,result.chart_frontier='Return multiplicity differs; preserve primitive mark and rechart.';return;end
xB=B.initial_state(:);xP=PK.initial_state(:);chart=QuadrupedPhysicalChart_v3.create(xP,PK.initial_mode,PK.parameter);
s=QuadrupedSchema_v3.shared();indices=setdiff(chart.independent_indices, ...
 [s.Leg.AngleIndices([2 4]),s.Leg.RateIndices([2 4])],'stable');
delta=xB-xP;delta(1)=0;c=odd(delta);length=norm(c);unit=nan(4,1);perAngle=unit;
if length>0,unit=c/length;end;if abs(c(3))>1e-12,perAngle=c/c(3);end
[vB,phaseB]=FlightApexObservable_v3(B);[vP,phaseP]=FlightApexObservable_v3(PK);
result.common_chart_verified=true;result.chart_mode=PK.initial_mode;result.common_left_right_indices=indices;
result.full13_difference=delta(2:14);result.frozen_full_state_scale=scale;
result.scaled_full_state_L2=norm(delta./scale);result.scaled_full_state_Linf=norm(delta./scale,inf);
result.left_right_coordinate_difference=delta(indices);result.scaled_left_right_distance=norm(delta(indices)./scale(indices));
result.odd_sector=c;result.odd_sector_unit_vector=unit;result.odd_sector_per_signed_angle=perAngle;
result.odd_sector_definition='[phi;dphi;mean(alpha_hind)-mean(alpha_fore);mean(rate_hind)-mean(rate_fore)]';
result.parent_tangent_scope='This kinematic contrast annihilates synchronized zero-pitch PK family motion; no dynamical invariant complement is asserted.';
result.bounding_policy=eb;result.parent_policy=ep;
result.bounding_flight_apex_velocity=vB;result.parent_flight_apex_velocity=vP;
result.bounding_flight_phase=phaseB;result.parent_flight_phase=phaseP;
end
function c=odd(x),c=[x(5);x(6);(x(7)+x(9)-x(11)-x(13))/2;(x(8)+x(10)-x(12)-x(14))/2];end
function result=loadPoint(id)
verify(id);result=load(id.path,'orbit','report');
assert(isfield(result,'orbit')&&~isempty(result.orbit)&&isfield(result,'report')&&result.report.accepted, ...
 'CompareBoundingToPK:Admission','The source must retain actual shared-service admission.');
assert(numel(fieldnames(result.report.acceptance_gates))==9&&all(structfun(@logical,result.report.acceptance_gates)));
assert(isequal(result.orbit.parameter(:),principal()),'CompareBoundingToPK:Parameter','Exact principal physical parameters required.');
end
function [policy,evidence]=policyOf(report)
[policy,evidence]=RecordedReturnPolicy_v3(report);
if ~evidence.complete
 policy=report.correction_return_policy;assert(isa(policy,'BLMarkedApexReturnPolicy_v3'));
 evidence=struct('complete',true,'source_class',class(policy),'settings',struct());
 for name=properties(policy).',evidence.settings.(name{1})=policy.(name{1});end
end
assert(isa(policy,'BLMarkedApexReturnPolicy_v3')&&policy.RequireModeClosure,'CompareBoundingToPK:Policy','Require complete strict BL-marked return policy.');
end
function state=commit(state,record)
if any(cellfun(@(r)strcmp(r.result_file,record.result_file),state.records)),return;end
record.result_identity=identity(record.result_file);state.records{end+1}=record;
if record.accepted&&isfield(record,'energy_match_passed')&&record.energy_match_passed&& ...
 isfield(record,'local_parent_adjacency_passed')&&record.local_parent_adjacency_passed&&record.method_epoch_unchanged
 state.last_parent=record.result_identity;
end
if record.comparison_qualified
 state.frontiers=state.frontiers(~cellfun(@(r)r.source_index==record.source_index,state.frontiers));
 return
elseif record.resource_interruption
 state.queue=[{record.source_index},state.queue];
else
 state.frontiers{end+1}=record;state.queue=[{record.source_index},state.queue];
end
end
function atomicResult(file,orbit,report,record,fine)
stage=[tempname(fileparts(file)),'.mat'];save(stage,'orbit','report','record','fine','-v7.3');[ok,msg]=movefile(stage,file);assert(ok,'CompareBoundingToPK:Atomic','%s',msg);
end
function atomicState(file,state)
stage=[tempname(fileparts(file)),'.mat'];save(stage,'state','-v7.3');[ok,msg]=movefile(stage,file,'f');assert(ok,'CompareBoundingToPK:Atomic','%s',msg);
end
function epoch=methodEpoch()
names={'CompareBoundingToPKFamily_v3','PeriodicSolutionSolver_v3','RootSolver_v3','ValidSidedFiniteDifferenceJacobian_v3', ...
 'EnergyFamilyResidual_v3','RecordedReturnPolicy_v3','PoincareMap_v3','HybridSimulator_v3','EventDetector_v3', ...
 'NumericalRunContext_v3','ContinuousDynamics_v3','GuardFunctions_v3','ResetMap_v3','ModeTransition_v3', ...
 'LoadC1WorkingSolutionCore29_v3','C1ScientificDigest_v3', ...
 'QuadrupedEnergy_v3','QuadrupedPhysicalChart_v3','ContactViabilityAudit_v3','FlightApexObservable_v3','CompactResearchBranch_v3'};
epoch=cell(size(names));for k=1:numel(names),epoch{k}=struct('name',names{k},'sha256',RoundSHA256_v3(which(names{k})));end
end
function id=identity(file),id=struct('path',canonical(file),'sha256',RoundSHA256_v3(file));end
function verify(id),assert(strcmp(RoundSHA256_v3(id.path),id.sha256),'CompareBoundingToPK:SourceChanged','Immutable source changed: %s.',id.path);end
function path=canonical(path),path=char(java.io.File(char(path)).getCanonicalPath());end
function p=principal(),p=[10;10;20;20;1;1;0;0;2;.5];end
function out=exception(err),out=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function yes=expired(context),s=context.snapshot();yes=s.elapsed_seconds>=context.MaxWallSeconds;end
function value=utc(),value=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));end
