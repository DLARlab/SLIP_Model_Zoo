function report=FixedParameterEntryRegression_v3()
%FIXEDPARAMETERENTRYREGRESSION_V3 Live admission at the preserved public entry.
% One known B control checks the fixed-parameter adapter's admission handoff.
% This is not a daughter acquisition, fine-replay qualification or coverage.
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);V3AddPaths_v3(root);
source=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
 'Strict_Contact_Results','Validated_Generic_Principal_Points','B_Amplitude_06505','C1_B_10_20_2.mat');
sourceHash=RoundSHA256_v3(source);loaded=load(source,'solutions');control=loaded.solutions{1}.orbit;
owner=NumericalRunContext_v3('fixed-parameter-public-entry-control',240);
integration=struct('RelTol',1e-10,'AbsTol',1e-12,'MaxStep',.001);
map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
 HybridSimulator_v3(integration),BLMarkedApexReturnPolicy_v3(),struct('RunContext',owner));
problem=PeriodicOrbitResidual_v3(map,control.initial_state);
solver=RootSolver_v3(struct('RunContext',owner,'MaxWallSeconds',180));
settings=struct('Symmetry','left-right','MaxPoints',1,'RootSolver',solver, ...
 'ServiceOptions',struct('RunContext',owner,'ReplayIntegration', ...
 struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005)));
[branch,family]=FixedParameterContinuation_v3.run(problem,problem.packState(control.initial_state), ...
 control.parameter,control.initial_mode,settings);
assert(branch.count==1&&branch.independently_admitted&&branch.point_validity);
assert(branch.execution_completed&&~branch.success&&~branch.scientific_target_completed);
assert(~branch.terminal_boundary.established);
admission=branch.points(1).solverInfo.periodic_solution_report;
assert(admission.accepted&&numel(fieldnames(admission.acceptance_gates))==9 ...
 &&all(structfun(@logical,admission.acceptance_gates)));
assert(branch.points(1).solverInfo.independently_admitted&&admission.solver.residualNorm<=1e-10);
assert(isequal(branch.physical_parameter(:),control.parameter(:)) ...
 &&isequal(family.PhysicalParameter(:),control.parameter(:)));
assert(strcmp(admission.run_context_resolution.identity,owner.Identity) ...
 &&strcmp(admission.independent_replay.map_info.run_context_identity,owner.Identity));
snapshot=owner.snapshot();assert(snapshot.map_attempts>0&&snapshot.map_unfinished==0);
report=struct('schema','fixed-parameter-public-entry-conformance-v1','passed',true, ...
 'source',struct('path',source,'sha256',sourceHash),'shared_admission',admission, ...
 'orbit',branch.points(1).orbit,'run_context',snapshot, ...
 'execution_completed',branch.execution_completed,'scientific_target_completed',false, ...
 'scope','Fresh shared nine-gate B control through FixedParameterContinuation_v3.run; no new branch, endpoint or paper qualification.');
names={'FixedParameterEntryRegression_v3','FixedParameterContinuation_v3', ...
 'PseudoArclengthContinuation_v3','PhysicalContinuationCorrection_v3','PeriodicSolutionSolver_v3'};
report.method_hashes=cell(size(names));
for k=1:numel(names),report.method_hashes{k}=struct('name',names{k},'sha256',RoundSHA256_v3(which(names{k})));end
assert(strcmp(sourceHash,RoundSHA256_v3(source))&&~hasContext(report,0));
destination=fullfile(root,'Tests_v3','Evidence','FixedParameterEntryRegression_v3.mat');
save(destination,'report','-v7.3');roundtrip=load(destination,'report');assert(~hasContext(roundtrip,0));
fprintf('FIXED_PARAMETER_ENTRY_GREEN maps=%d completed=%d unfinished=%d closure=%.16g\n', ...
 snapshot.map_attempts,snapshot.map_completed,snapshot.map_unfinished,admission.full_closure);
end
function found=hasContext(value,depth)
found=isa(value,'NumericalRunContext_v3');if found||depth>40,return;end
if isstruct(value)
 for k=1:numel(value),for key=fieldnames(value(k)).',if hasContext(value(k).(key{1}),depth+1),found=true;return;end,end,end
elseif iscell(value)
 for k=1:numel(value),if hasContext(value{k},depth+1),found=true;return;end,end
elseif isobject(value)&&~isa(value,'function_handle')
 for k=1:numel(value),for key=properties(value(k)).',if hasContext(value(k).(key{1}),depth+1),found=true;return;end,end,end
end
end
