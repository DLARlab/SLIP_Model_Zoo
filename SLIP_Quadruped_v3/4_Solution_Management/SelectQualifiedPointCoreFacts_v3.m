function [core,dispositions]=SelectQualifiedPointCoreFacts_v3(point,essential)
%SELECTQUALIFIEDPOINTCOREFACTS_V3 Retain earned final facts, not solver tapes.
% Input must be the complete fail-closed data-only projection. Selection is
% by scientific field responsibility, never an array-length heuristic.
assert(strcmp(point.schema,'qualified-native-point-source-scientific-facts-v1')&&point.projection_census.all_members_traversed_without_size_filter);
assert(strcmp(point.native_id,essential.native_id)&&point.all_nine_original_gates_passed&&point.two_original_fine_observations_passed);
raw=point.payload;report=raw.report;record=raw.record;dispositions={};
% Final report and method/policy summaries use the existing Essential
% contract. Independent physical, contact, memory and coordinate facts are
% retained separately; iteration/FD/replayed-trajectory captures are not.
final=essential.report;
extra={'family_conditions','contact_viability','execution_memory_closure','final_coordinates','augmented_parameter','run_context','run_context_resolution','phase_timing','acceptance'};
for k=1:numel(extra),n=extra{k};if isfield(report,n),if strcmp(n,'run_context'),final.(n)=owner(report.(n));else,final.(n)=report.(n);end,end,end
omitted=setdiff(fieldnames(report),union(fieldnames(essential.report),extra));
dispositions{end+1,1}=struct('path','payload.report','action','final_Essential_report_plus_named_quantitative_contact_memory_coordinates_retained','unretained_source_fields',{omitted});
if isfield(record,'speed_report'),record=rmfield(record,'speed_report');dispositions{end+1,1}=struct('path','payload.record.speed_report','action','duplicate_corrector_report_and_classifier_tapes_omitted');end
for name={'run_context','owner_final'},if isfield(record,name{1}),record.(name{1})=owner(record.(name{1}));end,end
fine=cell(size(raw.fine));
for k=1:numel(raw.fine)
 f=raw.fine{k};
 if isfield(f,'gait'),[f.gait,removed]=classification(f.gait);dispositions{end+1,1}=struct('path',sprintf('payload.fine{%d}.gait',k),'action','scalar_classification_decisions_postures_and_uncertainty_retained','unretained_source_fields',{removed});end
 if isfield(f,'map_info'),f=rmfield(f,'map_info');dispositions{end+1,1}=struct('path',sprintf('payload.fine{%d}.map_info',k),'action','duplicate_native_runtime_capture_omitted_after_complete_census');end
 fine{k}=f;assert(f.passed);
end
core=struct('schema','qualified-native-point-selected-core-facts-v1','original_source',point.source,'source_role_facts',point.source_role_facts, ...
 'native_id',point.native_id,'essential_projection',essential,'final_admission_facts',final,'correction_frame_ancestry_and_qualification_facts',record, ...
 'fine_observations',{fine},'complete_source_census',point.projection_census,'field_dispositions',{dispositions}, ...
 'all_original_nine_and_fine2_retained',true,'new_admission',false,'requires_fresh_replay',true,'ordinary_edges_claimed',false);
core=ProjectPointQualificationFacts_v3(core);
end

function [out,removed]=classification(in)
keep={'contract_version','synchrony_predicate_version','label','alias','abbreviation','status','reason','validated_gait_type','canonical_point_label','canonical_label_qualified', ...
 'suspension_reference_posture','all_per_flight_postures','primitive_flight_count','flight_count_certain','descriptive_only','isotropy_proved','period_used','flight_count', ...
 'raw_positive_flight_count','flight_count_over_recorded_period','hind_pair_asymmetry','fore_pair_asymmetry','hind_pair_synchronized','front_pair_synchronized','fore_pair_synchronized', ...
 'legacy_original_suffix_verified_flight_count','v3_abbreviation_suffix2_measured','displaylabel','historical_labels','half_bounding_crosswalk','tolerances','borderline','ambiguity','flight_count_sensitivity'};
out=struct();for k=1:numel(keep),n=keep{k};if isfield(in,n),out.(n)=in.(n);end,end;removed=setdiff(fieldnames(in),keep);
end
function out=owner(in)
keep={'schema','identity','start_utc','deadline_utc','max_wall_seconds','elapsed_seconds','map_attempts','map_completed','map_unfinished'};
assert(isstruct(in)&&isscalar(in));out=struct();for k=1:numel(keep),n=keep{k};if isfield(in,n),out.(n)=in.(n);end,end
end
