function [fine,replayed]=PeriodicOrbitFineReplay_v3(orbit,report,context,options)
%PERIODICORBITFINEREPLAY_V3 Plain native replay of a shared-admitted orbit.
% The raw returned trajectory is atomically sealed before geometry, energy,
% classifier or caller audit work. A failed extra check returns passed=false
% with that raw identity. This routine never admits a new periodic solution.
o=struct('MaxStep',.0005,'RawOutputFile','','PronkGuardAudit',false, ...
 'ExpectedPrimitiveFlightCount',[],'SourceIdentity',struct(),'SignedMeanTarget',[], ...
 'SpeedTolerance',1e-8,'AdditionalAudit',[],'MaxReturnTime',30,'MaxSectionCrossings',64,'MaxCycleEvents',1000);
if nargin<4,options=struct();end
assert(isstruct(options)&&isscalar(options));
for key=fieldnames(options).',assert(isfield(o,key{1}),'PeriodicFine:Option','Unknown option.');o.(key{1})=options.(key{1});end
assert(isa(context,'NumericalRunContext_v3'));context.check();before=context.snapshot();
assert(isa(orbit,'HybridOrbit_v3')&&report.accepted&&numel(fieldnames(report.acceptance_gates))==9 ...
 &&all(structfun(@logical,report.acceptance_gates)),'PeriodicFine:Source','Require actual shared nine-gate admission.');
assert(ismember(o.MaxStep,[.0005 .00025]),'PeriodicFine:Profile','Select one of the two distinct canonical plain fine profiles.');
assert(islogical(o.PronkGuardAudit)&&isscalar(o.PronkGuardAudit));
assert(isempty(o.AdditionalAudit)||isa(o.AdditionalAudit,'function_handle'));
assert((ischar(o.RawOutputFile)&&isrow(o.RawOutputFile))||(isstring(o.RawOutputFile)&&isscalar(o.RawOutputFile)));rawFile=char(o.RawOutputFile);
assert(~isempty(rawFile)&&~isfile(rawFile)&&isfolder(fileparts(rawFile)), ...
 'PeriodicFine:RawFile','Supply a fresh raw-result MAT path in an existing caller-owned folder.');
assert(isstruct(o.SourceIdentity)&&isscalar(o.SourceIdentity));
if ~isempty(fieldnames(o.SourceIdentity))
 assert(isequal(sort(fieldnames(o.SourceIdentity)),{'path';'sha256'}));verify(o.SourceIdentity);
end
[policy,policyEvidence]=RecordedReturnPolicy_v3(report);assert(policyEvidence.complete,'PeriodicFine:Policy','A complete actual return policy is required.');
primitive=o.ExpectedPrimitiveFlightCount;if isempty(primitive),primitive=report.classification.primitive_flight_count;end
validateattributes(primitive,{'numeric'},{'scalar','real','finite','integer','positive'});
validateattributes(o.SpeedTolerance,{'numeric'},{'scalar','real','finite','positive','<=',1e-8});
primarySpeed=OrbitSpeed_v3(orbit,report.primitive.primitive_period);target=o.SignedMeanTarget;
if isempty(target),target=primarySpeed.mean_signed_velocity;end
validateattributes(target,{'numeric'},{'scalar','real','finite'});
word=char(orbit.section_relative_event_signature);assert(~isempty(word),'PeriodicFine:Word','Materialize the actual source word.');
settings=struct('RelTol',1e-13,'AbsTol',1e-15,'MaxStep',o.MaxStep, ...
 'EventValueTolerance',1e-11,'EventTimeTolerance',1e-13,'SimultaneousTimeTolerance',1e-11);
fine=struct('schema','shared-admitted-periodic-orbit-plain-fine-replay-v1','MaxStep',o.MaxStep, ...
 'configured_options',settings,'effective_options',struct(),'source_identity',o.SourceIdentity,'source_initial_state',orbit.initial_state, ...
 'source_initial_mode',orbit.initial_mode,'source_parameter',orbit.parameter,'source_period',orbit.period, ...
 'policy',policyEvidence.configuration,'expected_primitive_flight_count',primitive, ...
 'passed',false,'raw_replay_result_returned',false,'raw_replay_source',struct(), ...
 'failure',struct(),'owner_before',before,'physical_cycle_admission_performed',false, ...
 'work_scope','Actual Poincare entries are recorded by the inherited context, including lookahead. Native smooth-ODE/RHS counts are not instrumented by this replay wrapper.');
replayed=[];
try
 limits=struct('MaxReturnTime',o.MaxReturnTime,'MaxSectionCrossings',o.MaxSectionCrossings,'MaxCycleEvents',o.MaxCycleEvents);
 map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(settings),policy, ...
  struct('RunContext',context,'MaxReturnTime',o.MaxReturnTime,'MaxSectionCrossings',o.MaxSectionCrossings,'MaxCycleEvents',o.MaxCycleEvents));
 fine.effective_options=map.Simulator.Options;fine.return_limits=limits;
 prepared=struct('source_identity',o.SourceIdentity,'initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode, ...
  'parameter',orbit.parameter,'period',orbit.period,'configured_options',settings,'effective_options',map.Simulator.Options, ...
  'return_limits',limits,'complete_policy',policyEvidence.configuration, ...
  'raw_result_file',rawFile,'owner_before',before,'physical_cycle_admission_performed',false);
 pre=[rawFile,'.prepared.mat'];atomic(pre,struct('prepared',prepared));fine.prepared_source=identity(pre);
 [next,info]=map.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);
 raw=struct('schema','plain-native-fine-return-before-post-audits-v1','initial_state',orbit.initial_state, ...
  'initial_mode',orbit.initial_mode,'parameter',orbit.parameter,'next_state',next,'period',info.period, ...
  'stride_displacement',info.stride_displacement,'trajectory',info.trajectory,'event_history',info.event_history, ...
  'final_mode',info.final_mode,'native_admissible',info.admissible,'section_relative_event_signature',info.section_relative_event_signature, ...
  'return_multiplicity',info.return_multiplicity,'return_policy',info.return_policy,'return_policy_name',info.return_policy_name, ...
  'map_context_identity',info.run_context_identity,'configured_options',settings,'effective_options',map.Simulator.Options, ...
  'return_limits',limits,'source_identity',o.SourceIdentity, ...
  'owner',context.snapshot(),'physical_cycle_admission_performed',false);
 atomic(rawFile,struct('raw',raw));fine.raw_replay_result_returned=true;fine.raw_replay_source=identity(rawFile);
 replayed=HybridOrbit_v3(struct('initial_state',orbit.initial_state,'initial_mode',orbit.initial_mode,'parameter',orbit.parameter, ...
  'period',info.period,'stride_displacement',info.stride_displacement,'trajectory',info.trajectory,'event_history',info.event_history, ...
  'return_multiplicity',info.return_multiplicity,'return_policy',info.return_policy,'return_policy_name',info.return_policy_name, ...
  'section_relative_event_signature',info.section_relative_event_signature,'cyclic_event_signature',info.cyclic_event_signature));
 schema=QuadrupedSchema_v3.shared();r=next-orbit.initial_state;r(schema.TranslationIndex)=0;
 data=HybridCycleData_v3.unpack(replayed);H=zeros(size(data.time));
 for k=1:numel(H),if mod(k,256)==0,context.check();end;H(k)=QuadrupedEnergy_v3.evaluate(data.state(k,:),data.mode(k,:),orbit.parameter);end
 viability=ContactViabilityAudit_v3(replayed);gait=GaitIdentification_v3(replayed);
 periodDifference=abs(info.period-orbit.period);energyVariation=max(abs(H-H(1)));
 signed=info.stride_displacement(schema.TranslationIndex)/info.period;
 fine.full_residual=r;fine.full_norm=norm(r,inf);fine.mode_closed=isequal(info.final_mode,orbit.initial_mode);
 fine.period=info.period;fine.period_difference=periodDifference;fine.event_word_stable=strcmp(char(info.section_relative_event_signature),word);
 fine.event_history=info.event_history;fine.energy_variation=energyVariation;fine.contact_viability=viability;fine.gait=gait;
 fine.horizontal_displacement=info.stride_displacement(schema.TranslationIndex);fine.mean_signed_velocity=signed;
 fine.signed_target=target;fine.signed_speed_error=signed-target;fine.primary_mean_difference=signed-primarySpeed.mean_signed_velocity;
 fine.map_context_identity=info.run_context_identity;
 fine.return_multiplicity=info.return_multiplicity;
 gates=struct('full_closure',fine.full_norm<=min(1e-8,report.acceptance.FullClosureTolerance), ...
  'native_admissible',info.admissible,'mode_closed',fine.mode_closed,'event_word_stable',fine.event_word_stable, ...
  'period_agreement',periodDifference<=1e-8,'energy_agreement',energyVariation<=min(1e-8,report.acceptance.EnergyTolerance), ...
  'contact_viability',viability.necessary_viability_passed,'primitive_flight_count',gait.flight_count_certain&&gait.primitive_flight_count==primitive, ...
  'signed_mean_agreement',abs(signed-target)<=o.SpeedTolerance);
 fine.gates=gates;
 if o.PronkGuardAudit
  fine.guard_features=PronkCircularSwingAudit_v3(replayed,struct('RunContext',context));
  fine.first_guard=PronkForwardFirstGuard_v3(replayed,fine.guard_features,context);
  gates.continuous_pronk_circular_guard=fine.guard_features.qualified;
  gates.first_eligible_guard=fine.first_guard.first_guard_matches_production_word;
  fine.gates=gates;
 end
 if ~isempty(o.AdditionalAudit)
  fine.additional_audit=o.AdditionalAudit(replayed,context);
  assertPlain(fine.additional_audit);
  assert(isstruct(fine.additional_audit)&&isscalar(fine.additional_audit)&&isfield(fine.additional_audit,'passed') ...
   &&islogical(fine.additional_audit.passed)&&isscalar(fine.additional_audit.passed),'PeriodicFine:AdditionalAudit','Caller audit must return a scalar struct with logical passed.');
  gates.caller_additional_audit=fine.additional_audit.passed;
 end
 context.check();fine.gates=gates;fine.passed=all(structfun(@logical,gates));
 if ~isempty(fieldnames(o.SourceIdentity)),verify(o.SourceIdentity);end
catch err
 fine.failure=exception(err);fine.passed=false;
end
fine.owner_after=context.snapshot();fine.run_context=fine.owner_after;
fine.actual_Poincare_entries=fine.owner_after.map_attempts-before.map_attempts;
fine.scope='Independent plain native fine-return diagnostics of a shared-admitted source. Raw returned scientific data is sealed before any post-return audit. No root/admission, inverse reset, fixed schedule, physical endpoint or coverage theorem is introduced.';
end
function atomic(file,data),assert(~isfile(file));folder=fileparts(file);temp=[tempname(folder),'.mat'];save(temp,'-struct','data','-v7.3');movefile(temp,file);end
function id=identity(file),id=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file));end
function verify(id),assert(strcmp(RoundSHA256_v3(id.path),id.sha256),'PeriodicFine:SourceHash','Immutable source changed.');end
function e=exception(err),e=struct('identifier',err.identifier,'message',err.message,'stack',err.stack,'causes',{cellfun(@exception,err.cause,'UniformOutput',false)});end
function assertPlain(value)
if isstruct(value)
 for j=1:numel(value),for key=fieldnames(value).',assertPlain(value(j).(key{1}));end,end
elseif iscell(value)
 for j=1:numel(value),assertPlain(value{j});end
else
 assert(isnumeric(value)||islogical(value)||ischar(value)||isstring(value),'PeriodicFine:AdditionalAuditFacts', ...
  'Caller audit facts must be plain numeric/logical/text/containers; opaque runtime objects and callbacks require a separate contract.');
end
end
