function out=CompactPeriodicFailureReport_v3(report)
%COMPACTPERIODICFAILUREREPORT_V3 Bounded causal evidence from a service result.
% Copy status, candidates, actual Root progress and FD availability/cause
% summaries without map/trajectory/iteration workspaces. This projection
% changes no input or admission. An all-NaN J can be a refusal sentinel;
% availability and unattempted columns remain separate literal evidence.
% Array/text/node limits and a finite probe-head cap do not constitute a
% universal aggregate byte bound for arbitrary input structures.
assert(isstruct(report)&&isscalar(report),'PeriodicFailureCore:Report','Supply one actual periodic-service report.');
out=struct();keys={'schema_version','status','accepted','failure_stage', ...
 'primary_failure','replay_failure','finalization_failure','full_closure', ...
 'full_closure_residual','final_candidate','final_coordinates','final_residual', ...
 'final_scaled_norm','final_physical_norm','acceptance_gates','elapsed_seconds', ...
 'constraint_residual','last_finite_state','last_accepted_state', ...
 'delegated_residual_definition','continuation_acquisition'};
for k=1:numel(keys),if isfield(report,keys{k}),out.(keys{k})=bounded(report.(keys{k}));end,end
if isfield(report,'solver')
 root=report.solver;assert(isstruct(root)&&isscalar(root),'PeriodicFailureCore:Root','Root result must be a scalar structure.');selected=struct();
 for key={'status','converged','primaryConverged','state','mode','residual','residualNorm', ...
   'exitflag','primaryExitflag','primaryMessage','primaryErrorIdentifier','message', ...
   'lastFiniteEvaluatedBase','lastAcceptedIterate','finalJacobian', ...
   'finalizationMessage','finalizationErrorIdentifier','lastFailedProbe','lastFailedEvaluation', ...
   'derivativeEvaluated','derivativeModel','jacobianReliable','selectedFiniteDifferenceSteps', ...
   'perColumnReliability','stateScale','parameterScale','acceptedNewtonIterations', ...
   'invalidTrialCount','functionEvaluationCount','mapEvaluationCount','cacheHitCount', ...
   'invalidEvaluationCount','jacobianEvaluationCount','fallbackSource','originalSeedFallback'}
  if isfield(root,key{1})
   value=root.(key{1});
   if isstruct(value)&&ismember(key{1},{'lastFiniteEvaluatedBase','lastAcceptedIterate','lastFailedProbe','lastFailedEvaluation'})&&isfield(value,'diagnostic_info'),value=rmfield(value,'diagnostic_info');end
   selected.(key{1})=bounded(value);
  end
 end
 if isfield(root,'jacobianDiagnostics'),selected.jacobianDiagnostics=derivative(root.jacobianDiagnostics);end
 output=struct();if isfield(root,'output')&&isstruct(root.output)&&isscalar(root.output),output=root.output;end
 counters=struct();for key={'iterations','funcCount','functionEvaluations','invalidEvaluations','initialJacobianUsed','acceptedIterations','invalidTrialCount','algorithm','finalJacobianFreshAtFinalState'}
  if isfield(output,key{1}),counters.(key{1})=bounded(output.(key{1}));end
 end
 if isfield(output,'iterationDiagnostics')&&iscell(output.iterationDiagnostics)&&~isempty(output.iterationDiagnostics)
  counters.last_iteration_diagnostic=bounded(output.iterationDiagnostics{end});counters.iteration_diagnostic_count=numel(output.iterationDiagnostics);
 end
 selected.output=counters;out.solver=selected;
end
out.diagnostic_storage=struct('schema','bounded-continuation-failure-head-v2', ...
 'dense_map_replay_FD_iteration_and_classifier_tapes_retained',false, ...
 'physical_admission_created',false, ...
 'scope','Literal final/progress/failure heads and bounded FD availability/probe-cause summaries. No derivative or physical admission is certified.');
end

function out=derivative(info)
if ~(isstruct(info)&&isscalar(info)),out=bounded(info);return;end
head=info;if isfield(head,'probes'),head=rmfield(head,'probes');end;out=bounded(head);
if ~isfield(info,'probes'),return;end
if ~iscell(info.probes),out.probe_head_projection=struct('omitted','unexpected probe container','class',class(info.probes));return;end
count=numel(info.probes);maximum=128;take=min(count,maximum);heads=cell(take,1);
for k=1:take,heads{k}=probe(info.probes{k});end
out.probe_heads=heads;out.probe_head_count=take;out.source_probe_count=count;out.omitted_probe_head_count=count-take;out.maximum_probe_heads=maximum;
if count>take,out.last_probe_head=probe(info.probes{end});end
out.probe_projection_scope='Column, signed actual step, halving, invocation/validity and literal failure only. Coordinates/residual/map tapes omitted; reconstruct a simple FD point only from the actual base and signed step when that provider permits it.';
end

function out=probe(row)
if ~(isstruct(row)&&isscalar(row)),out=bounded(row);return;end
out=struct();for key={'probe_index','evaluation_index','column','direction','halving','actualSignedStep','invoked','returned','valid','column_usable','returned_output_class','returned_output_size','failure'}
 if isfield(row,key{1}),out.(key{1})=bounded(row.(key{1}));end
end
end

function out=bounded(value)
if isnumeric(value)||islogical(value)
 if numel(value)<=1024,out=value;else,out=struct('omitted','large diagnostic array','class',class(value),'size',size(value));end
elseif ischar(value)
 if numel(value)<=4096,out=value;else,out='[long diagnostic text omitted]';end
elseif isstring(value)
 if numel(value)<=16&&all(~ismissing(value),'all')&&sum(strlength(value),'all')<=4096,out=value;else,out='[long or missing diagnostic text omitted]';end
elseif isstruct(value)
 if numel(value)>16,out=struct('omitted','diagnostic struct tape','count',numel(value));return;end
 out=value;keys=fieldnames(value);for k=1:numel(value),for j=1:numel(keys),out(k).(keys{j})=bounded(value(k).(keys{j}));end,end
elseif iscell(value)
 if numel(value)>16,out=struct('omitted','diagnostic cell tape','count',numel(value));return;end
 out=value;for k=1:numel(value),out{k}=bounded(value{k});end
else,out=struct('omitted','runtime diagnostic','class',class(value));end
end
