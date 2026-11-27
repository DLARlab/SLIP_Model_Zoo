function result=PeriodicFailureCoreRegression_v3()
% Real algebraic Root refusal; expected column availability is independent
% of storage. No physical map, ODE, orbit or admission is invoked.
solver=RootSolver_v3(struct('Algorithm','root-newton','StateScale',ones(3,1),'MaxIterations',1,'MaxFunctionEvaluations',50,'MaxWallSeconds',30,'Jacobian',ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-8))));
[u,root]=solver.solve(@blocked,zeros(3,1),[],[]);assert(~root.converged);
assert(all(isnan(root.finalJacobian),'all')&&isequal(root.jacobianDiagnostics.perColumnNumericalAvailability,[true;false;false])&&isequal(root.jacobianDiagnostics.unattemptedColumns,3));
report=struct('status',root.status,'accepted',false,'final_coordinates',u,'solver',root);
before=report;out=CompactPeriodicFailureReport_v3(report);assert(isequaln(report,before),'PeriodicFailureCoreTest:Mutation','Projection changed its input.');
assert(isequal(out.final_coordinates,u)&&~out.accepted&&~out.diagnostic_storage.physical_admission_created);
assert(strcmp(out.solver.lastFailedProbe.identifier,'FailureProjectionTest:GuardDomain')&&out.solver.lastFailedProbe.derivative_probe&&~out.solver.lastFailedProbe.valid);
j=out.solver.jacobianDiagnostics;
assert(isequal(j.perColumnNumericalAvailability,[true;false;false])&&isequal(j.unattemptedColumns,3)&&isequal(j.failedColumns,[2 3]));
assert(j.source_probe_count==8&&j.probe_head_count==8&&j.omitted_probe_head_count==0&&numel(j.probe_heads)==8);
assert(j.probe_heads{2}.column==1&&j.probe_heads{2}.column_usable);
for k=3:8,p=j.probe_heads{k};assert(p.column==2&&~p.valid&&~p.column_usable&&~isempty(fieldnames(p.failure)));end
assert(isequaln(out.solver.finalJacobian,root.finalJacobian)&&~out.solver.jacobianReliable&&out.solver.derivativeEvaluated);
assert(~j.derivative_certificate_claimed&&j.unusable_all_NaN_refusal_sentinel);
many=report;many.solver.jacobianDiagnostics.probes=repmat(root.jacobianDiagnostics.probes(1),140,1);manyOut=CompactPeriodicFailureReport_v3(many);m=manyOut.solver.jacobianDiagnostics;
assert(m.source_probe_count==140&&m.probe_head_count==128&&m.omitted_probe_head_count==12&&isfield(m,'last_probe_head'));
assert(~isfield(j.probe_heads{1},'coordinates')&&~isfield(j.probe_heads{1},'residual'));
large=report;large.final_candidate=zeros(1025,1);large.solver.lastFailedProbe.diagnostic_info=struct('dense',ones(100));largeOut=CompactPeriodicFailureReport_v3(large);
assert(strcmp(largeOut.final_candidate.omitted,'large diagnostic array')&&~isfield(largeOut.solver.lastFailedProbe,'diagnostic_info'));
accepted=report;accepted.accepted=true;accepted.status='literal_source_value';acceptedOut=CompactPeriodicFailureReport_v3(accepted);
assert(acceptedOut.accepted&&strcmp(acceptedOut.status,'literal_source_value')&&~acceptedOut.diagnostic_storage.physical_admission_created);
textCase=report;textCase.primary_failure=struct('message',string(repmat('x',1,5000)));textOut=CompactPeriodicFailureReport_v3(textCase);assert(strcmp(textOut.primary_failure.message,'[long or missing diagnostic text omitted]'));
result=struct('schema','bounded-periodic-failure-core-regression-v1','passed',true,'case_count',5,'actual_root_refusal',out,'probe_cap_case',m,'large_tape_omission_case',largeOut.final_candidate,'accepted_flag_literal_preserved_without_admission',true,'long_scalar_string_omitted',true,'new_maps',0,'new_ODE',0,'new_admissions',0);
fprintf('PERIODIC_FAILURE_CORE_GREEN cases5 columnsAvailable%s unattempted%s probes%d newMaps0\n',mat2str(j.perColumnNumericalAvailability.'),mat2str(j.unattemptedColumns),j.source_probe_count);
end
function [r,info]=blocked(u)
if u(2)~=0,error('FailureProjectionTest:GuardDomain','The second coordinate leaves the fixture domain on both sides.');end
r=[u(1)-1;u(2)+1;u(3)-2];info=struct('valid',true);
end
