function output=CompactContinuationEvidence_v3(input)
%COMPACTCONTINUATIONEVIDENCE_V3 Explicit scientific test-evidence schema.
% Final trajectories, residuals/events, admission audits and numerical
% provenance have separate owners; arbitrary trial maps are not serialized.
output=select(input,{'source','passed','scope','perturbation','pivot_transition','perturbed_recovery','perturbed_initial_attempt_passed','shared_recovery_context','policy_restoration'});
orbits={};if isfield(input,'final_admitted_orbits'),orbits=input.final_admitted_orbits;end
branches={'parameter_branch','PAL_branch','pivot_branch','perturbed_branch','perturbed_recovery_branch'};
for k=1:numel(branches)
 key=branches{k};if ~isfield(input,key),continue;end
 branch=input.(key);
 for j=1:numel(branch.points)
  orbit=branch.points(j).orbit;
  if ~isempty(orbit),orbits{end+1}=struct('entry',key,'point_index',j,'orbit',orbit);end %#ok<AGROW>
 end
 output.(key)=compactBranch(branch);
end
output.final_admitted_orbits=orbits;
output.evidence_storage=struct('schema','allowlisted-native-continuation-regression-v2','retained','Final admitted orbits and full trajectories; final residuals, events, gates, audits, effective options and numerical progress journals.','omitted','Arbitrary per-evaluation map_info/evaluationInfo/attempts and nested solver workspaces.');
end
function out=compactBranch(branch)
out=select(branch,{'type','activeParameterIndex','activeParameter','requestedParameterValues','count','x','p','mode','period','arclength','continuationCoordinate','point_validity','independently_admitted','execution_completed','scientific_target_completed','terminal_boundary','interrupted','status','success','admission_mode','metric','original_identity','configuration','run_context','terminationReason'});
for field={'points','failures'}
 items=branch.(field{1});cells=cell(1,numel(items));
 for j=1:numel(items)
  item=select(items(j),{'index','x','fullState','p','mode','period','arclength','continuationCoordinate','residual','residualNorm','converged','failed_predictor','last_accepted_point','retry_step','failure','tangent'});
  item.orbit=[];item.solverInfo=compactRoot(items(j).solverInfo);
  if isfield(items(j),'tangentInfo'),item.tangentInfo=compactDerivative(items(j).tangentInfo);end
  cells{j}=item;
 end
 if isempty(cells),out.(field{1})=struct([]);else,out.(field{1})=[cells{:}];end
end
end
function out=compactRoot(root)
out=select(root,{'converged','primaryConverged','primaryMessage','primaryErrorIdentifier','primaryExitflag','finalizationMessage','finalizationErrorIdentifier','residual','residualNorm','mode','fullState','message','initialGuess','initialState','finalJacobian','jacobianReliable','independently_admitted','periodicAcceptance','functionEvaluationCount','mapEvaluationCount','cacheHitCount','invalidEvaluationCount','jacobianEvaluationCount','adjacency'});
if isfield(root,'output')
 out.output=select(root.output,{'iterations','funcCount','algorithm','firstorderopt','stepsize','acceptedIterations','invalidTrialCount','initialJacobianUsed','message'});
 if isfield(root.output,'jacobianInfo'),out.output.jacobianInfo=compactDerivative(root.output.jacobianInfo);end
end
journalFields={'iterationJournal','lastFiniteEvaluatedBase','lastAcceptedIterate','lastAcceptedOptimizerIterate','bestAdmissibleCandidate','lastFailedEvaluation','lastFailedProbe'};
for k=1:numel(journalFields)
 key=journalFields{k};if ~isfield(root,key),continue;end
 rows=root.(key);cells=cell(1,numel(rows));
 for j=1:numel(rows)
  cells{j}=select(rows(j),{'kind','phase','function_evaluation_index','map_evaluation_count','elapsed_seconds','coordinates','scaled_coordinates','state_scale','parameter','parameter_scale','mode','scaled_residual','unscaled_residual','residual_scale','residual_norm','valid','from_cache','derivative_probe','map_elapsed_seconds','identifier','message','native_energy','free_energy','energy_is_free','full13_closure','full13_closure_norm','selector_error','cyclic_event_signature','section_relative_event_signature','event_cluster_signature','physical_margins','minimum_physical_margin','topology_margins','jacobian_reliable','jacobian_selected_steps','jacobian_column_reliability','iteration','algorithm','native_state','scaled_step','step','damping','trust_radius','line_search_fraction'});
 end
 if isempty(cells),out.(key)=struct([]);else,out.(key)=[cells{:}];end
end
if isfield(root,'periodic_solution_report'),out.periodic_solution_report=compactAdmission(root.periodic_solution_report);end
end
function out=compactAdmission(report)
out=select(report,{'schema_version','status','accepted','seed','options','delegated_residual_description','acceptance','integration','replay_integration','effective_correction_ode','effective_replay_ode','correction_return_policy','initial_residual','initial_scaled_norm','initial_physical_norm','final_residual','final_scaled_norm','final_physical_norm','full_closure','full_closure_residual','final_candidate','final_coordinates','augmented_parameter','primary_failure','finalization_failure','replay_failure','physical_inequalities','primitive','classification','constraint_residual','family_conditions','acceptance_gates','provenance','elapsed_seconds','failure_stage','retryable','phase_timing','period','drift','event_signature','chart_signature','chart','energy_pivot','active_coordinate_indices','contact_viability','execution_memory_closure','run_context'});
if isfield(report,'independent_replay')
 replay=report.independent_replay;
 out.independent_replay=select(replay,{'first_replay_next_state','repeated_replay_difference','next_state','section_state','raw_state','periodic_residual','phase_residual','mode_closed','discrete_closed','admissible','valid','residual_norm'});
 if isfield(replay,'map_info')
  out.independent_replay.map_info=select(replay.map_info,{'event_history','mode_sequence','period','stride_displacement','initial_mode','final_mode','discrete_closed','event_counts','event_counts_per_leg','section_relative_event_signature','cyclic_event_signature','event_cluster_signature','guard_transversality_margins','minimum_physical_margins','minimum_stance_admissibility_margin','minimum_physical_margin','topology_margins','section_transversality','section_coincident_events','return_multiplicity'});
 end
end
end
function out=compactDerivative(info)
out=select(info,{'method','reliable','use_for_predictor','numericalAcquisitionOnly','derivative_certificate_claimed','classicalDerivative','allReliable','success','selectedSteps','estimatedErrors','perColumnReliability','steps','relativeStep','maximumHalvings','maximumFunctionCalls','evaluations','failedColumns','unattemptedColumns','perColumnNumericalAvailability','rank','rankTolerance','singularValues','extendedJacobian','scaledJacobian','scale','failure','topologyBoundary','reason','coordinateSystem','residualValidityAuthority','unusable_all_NaN_refusal_sentinel'});
end
function out=select(input,fields)
out=struct();if ~(isstruct(input)&&isscalar(input)),return;end
for j=1:numel(fields),key=fields{j};if isfield(input,key),out.(key)=input.(key);end,end
end
