function result=DiagnosticSampleTapeSegmentsAuditRegression_v3(o)
% The producer supplies test subjects only; auditor expectations use originals.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);addpath(fullfile(r,'Tests_v3'));c=o.RunContext;c.check();
methods=uniqueRefs(cellfun(@(n)id(which(n)),{mfilename,'DiagnosticSampleTapeSegmentFixtures_v3', ...
 'AuditDiagnosticSampleTapeSegments_v3','AuditDiagnosticSampleTape_v3','SelectDiagnosticSampleTapeSegments_v3', ...
 'SelectDiagnosticSampleTape_v3','C1ScientificDigest_v3','RoundSHA256_v3','V3Root_v3','V3AddPaths_v3','NumericalRunContext_v3'},'UniformOutput',false));
inputs=uniqueRefs([methods,{o.ContractSource,o.CallerSource}]);
assert(exact(uniqueRefs(o.SourceFiles),inputs)&&~isfolder(o.OutputFolder));for k=1:numel(inputs),verify(inputs{k});end
mkdir(o.OutputFolder);cases=DiagnosticSampleTapeSegmentFixtures_v3();assert(numel(cases)==12);
checks=cell(size(cases));cores=checks;names=cellfun(@(v)v.name,cases,'UniformOutput',false);
for k=1:numel(cases)
 fixture=cases{k};[core,~]=SelectDiagnosticSampleTapeSegments_v3(fixture.samples,c);
 check=AuditDiagnosticSampleTapeSegments_v3(fixture.samples,core,c);
 assert(check.passed&&isequal(core.segment_ranges,uint32(fixture.known_maximal_ranges))&& ...
  numel(core.mode_source_enabled_direction_groups)==fixture.known_global_group_count);
 known=fixture.analytic_known_values;
 if isfield(known,'minimum_value')
  minimums=core.global_Hermite_group_minimum_references;assert(numel(minimums)==known.minimum_count);
  for j=1:numel(minimums),v=minimums{j};assert(strcmp(v.origin_kind,'boundary_view')&& ...
   v.left_index==known.minimum_left&&v.right_index==known.minimum_right&&abs(v.minimum_value-known.minimum_value)<1e-13);end
 end
 if isfield(known,'uint64_min')
  row=numberRow(core,'sample_diagnostics(1).physical_admissibility(1).counter');
  assert(isa(row.finite_min,'uint64')&&row.finite_min==known.uint64_min&&row.finite_max==known.uint64_max&& ...
   row.earliest_min_index==known.min_index&&row.earliest_max_index==known.max_index);
 end
 if isfield(known,'nonfinite_counts')
  row=numberRow(core,'sample_diagnostics(1).energy');assert(isequal(row.nonfinite_groups{1}.kind_counts,known.nonfinite_counts)&& ...
   isequal(row.nonfinite_groups{1}.run_counts,known.nonfinite_runs));
 end
 if isfield(known,'envelope_earliest_left'),assert(core.global_Hermite_group_minimum_references{1}.left_index==known.envelope_earliest_left);end
 checks{k}=struct('name',fixture.name,'independent_audit',check,'known_analytic_values_checked',true);cores{k}=core;
 fprintf('SEGMENT_AUDIT_POSITIVE %s partition%d selected%d\n',fixture.name,check.segment_count,check.selected_original_record_count);
end
at=find(strcmp(names,'cross_boundary_TD_minimum'));assert(isscalar(at));hidden=cases{at}.samples;hiddenCore=cores{at};
at=find(strcmp(names,'auxiliary_cell_and_double_shapes'));variant=cases{at}.samples;variantCore=cores{at};
at=find(strcmp(names,'nonfinite_run_crosses_schema_boundary'));nonfinite=cases{at}.samples;nfCore=cores{at};
flat=cases{1}.samples;flatCore=cores{1};reds={};
at=find(strcmp(names,'rounding_envelope_earliest_overlap'));near=cases{at}.samples;nearCore=cores{at};
% The unchanged checker permits small numerical witness variation. Global
% choice must still use original-derived envelopes, never these claims.
perturbed=nearCore;originalWitness=perturbed.segments{1}.uniform_core.minimum_Hermite_interval_per_guard_group{1};
changed=originalWitness.minimum_value+2e-13;
perturbed.segments{1}.uniform_core.minimum_Hermite_interval_per_guard_group{1}.minimum_value=changed;
for k=1:numel(perturbed.segments{1}.uniform_core.Hermite_candidate_intervals)
 v=perturbed.segments{1}.uniform_core.Hermite_candidate_intervals{k};
 if v.left_index==originalWitness.left_index&&v.right_index==originalWitness.right_index&&v.guard==originalWitness.guard
  perturbed.segments{1}.uniform_core.Hermite_candidate_intervals{k}.minimum_value=changed;
 end
end
assert(strcmp(perturbed.global_Hermite_group_minimum_references{1}.origin_kind,'segment')&& ...
 perturbed.global_Hermite_group_minimum_references{1}.origin_index==1);
perturbed.global_Hermite_group_minimum_references{1}.minimum_value=changed;
checked=AuditDiagnosticSampleTapeSegments_v3(near,perturbed,c);
checks{end+1}=struct('name','within-old-rounding-witness-perturbation-keeps-original-envelope-choice', ...
 'independent_audit',checked,'known_analytic_values_checked',true);
bad=variantCore;bad.segment_ranges(1,2)=bad.segment_ranges(1,2)-1;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Partition','partition-range');
bad=variantCore;bad.segments{2}.first_index=1;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Partition','overlapping-segment');
bad=variantCore;bad.record_layout_indices(1)=uint16(2);reds{end+1}=reject(variant,bad,c,'SegmentAudit:Layouts','layout-assignment');
bad=variantCore;bad.layouts{1}.schema_C1=repmat('0',1,64);reds{end+1}=reject(variant,bad,c,'SegmentAudit:Layouts','layout-fingerprint');
bad=variantCore;bad.complete_schema_variants{1}.occurrences=0;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Variants','variant-missingness-count');
bad=variantCore;bad.complete_schema_variants{end}.first_sample=1;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Variants','variant-support-first-index');
bad=flatCore;bad.record_group_indices(1)=uint16(2);reds{end+1}=reject(flat,bad,c,'SegmentAudit:Groups','typed-group-assignment');
bad=flatCore;bad.mode_source_enabled_direction_groups{1}.record_count=0;reds{end+1}=reject(flat,bad,c,'SegmentAudit:Groups','typed-group-count');
bad=variantCore;bad.boundary_views{1}.full_original_endpoint_C1{1}=repmat('0',1,64);reds{end+1}=reject(variant,bad,c,'SegmentAudit:Boundary','original-endpoint-fingerprint');
bad=variantCore;bad.boundary_views{1}.same_typed_group=false;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Boundary','boundary-group-claim');
bad=variantCore;bad.boundary_views{1}.calculation_view_is_original_tape=true;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Boundary','synthetic-view-as-original');
bad=variantCore;bad.boundary_views{1}.auxiliary_replacements.energy=1;reds{end+1}=reject(variant,bad,c,'SegmentAudit:Boundary','view-replacement-contract');
bad=hiddenCore;bad.boundary_views{1}.view_core.Hermite_candidate_intervals{1}.minimum_value=9;
reds{end+1}=reject(hidden,bad,c,'TapeAudit:Hermite','boundary-polynomial-minimum');
bad=flatCore;bad.segments{1}.uniform_core.numeric_leaf_statistics{1}.finite_count=0;
reds{end+1}=reject(flat,bad,c,'TapeAudit:NumericStatistics','embedded-uniform-statistic');
bad=flatCore;bad.global_fixed_layout_numeric_statistics{1}.finite_count=0;
reds{end+1}=reject(flat,bad,c,'SegmentAudit:GlobalNumeric','global-finite-count');
bad=flatCore;bad.global_fixed_layout_numeric_statistics{1}.finite_min=99;
reds{end+1}=reject(flat,bad,c,'SegmentAudit:GlobalNumeric','global-typed-extremum');
bad=flatCore;bad.global_fixed_layout_numeric_statistics{1}.earliest_min_index=uint32(2);
reds{end+1}=reject(flat,bad,c,'SegmentAudit:GlobalNumeric','global-earliest-tie');
at=find(cellfun(@(v)strcmp(v.path,'sample_diagnostics(1).energy'),nfCore.global_fixed_layout_numeric_statistics));assert(isscalar(at));
bad=nfCore;bad.global_fixed_layout_numeric_statistics{at}.nonfinite_groups{1}.run_counts(1,1)=2;
reds{end+1}=reject(nonfinite,bad,c,'SegmentAudit:GlobalNumeric','nonfinite-boundary-run-merge');
bad=nfCore;bad.global_fixed_layout_numeric_statistics{at}.nonfinite_groups{1}.first_indices(1,1)=uint32(3);
reds{end+1}=reject(nonfinite,bad,c,'SegmentAudit:GlobalNumeric','nonfinite-first-index');
bad=flatCore;bad.global_fixed_layout_text_statistics{1}.change_count=99;
reds{end+1}=reject(flat,bad,c,'SegmentAudit:GlobalText','global-text-change-count');
bad=hiddenCore;bad.global_Hermite_group_minimum_references{1}.minimum_value=1;
reds{end+1}=reject(hidden,bad,c,'SegmentAudit:GlobalHermite','global-minimum-value');
bad=hiddenCore;bad.global_Hermite_group_minimum_references{1}.origin_kind='segment';
reds{end+1}=reject(hidden,bad,c,'SegmentAudit:GlobalHermite','global-minimum-origin');
bad=hiddenCore;bad.global_Hermite_group_minimum_references{1}.local_witness_index=99;
reds{end+1}=reject(hidden,bad,c,'SegmentAudit:GlobalHermite','global-minimum-local-index');
bad=nearCore;bad.global_Hermite_group_minimum_references{1}=reference(nearCore.segments{2},2,1);
reds{end+1}=reject(near,bad,c,'SegmentAudit:GlobalHermite','later-rounding-equivalent-choice-violates-earliest-policy');
bad=hiddenCore;bad.global_Hermite_group_minimum_references{1}=reference(hiddenCore.segments{1},1,1);
reds{end+1}=reject(hidden,bad,c,'SegmentAudit:GlobalHermite','coherent-but-outside-envelope-segment-choice');
bad=flatCore;bad.global_Hermite_minimum_reference_policy.coefficient_epsilon_factor=1;
reds{end+1}=reject(flat,bad,c,'SegmentAudit:GlobalHermitePolicy','undeclared-rounding-policy');
bad=variantCore;bad.selected_original_indices(1)=[];reds{end+1}=reject(variant,bad,c,'SegmentAudit:Selection','missing-required-original');
bad=variantCore;bad.selected_index_reason_bits(1)=uint16(0);reds{end+1}=reject(variant,bad,c,'SegmentAudit:Selection','selected-reason-bits');
bad=variantCore;bad.selected_complete_original_records(1).energy=2;reds{end+1}=reject(variant,bad,c,'SegmentAudit:OriginalRecords','changed-original-record');
bad=variantCore;bad.selected_original_record_C1{1}=repmat('0',1,64);reds{end+1}=reject(variant,bad,c,'SegmentAudit:OriginalRecords','changed-original-record-fingerprint');
bad=flatCore;bad.original_tape_C1=repmat('0',1,64);reds{end+1}=reject(flat,bad,c,'SegmentAudit:Identity','whole-tape-fingerprint');
bad=flatCore;bad.full_original_tape_reconstruction_or_physical_root_certificate_claimed=true;
reds{end+1}=reject(flat,bad,c,'SegmentAudit:Claims','physical-certificate-claim');
bad=flatCore;bad.limits.canonical_nodes=8000000;reds{end+1}=reject(flat,bad,c,'SegmentAudit:Limits','capacity-relaxation');
bad=flatCore;bad.extra=0;reds{end+1}=reject(flat,bad,c,'SegmentAudit:CoreSchema','unknown-core-field');
badOriginal=flat;badOriginal(1).physical_admissibility.reasons=@sin;
reds{end+1}=reject(badOriginal,flatCore,c,'SegmentAudit:Opaque','unknown-original-callback');
badOriginal=flat;badOriginal(1).guard_values=int8(1);
reds{end+1}=reject(badOriginal,flatCore,c,'SegmentAudit:Critical','integer-Hermite-input');
assert(numel(reds)==36&&numel(checks)==13);
for k=1:numel(inputs),verify(inputs{k});end
result=struct('schema','independent-segmented-diagnostic-tape-analytic-and-tamper-controls-v1','passed',true, ...
 'positive_cases',{checks},'positive_case_count',numel(checks),'tamper_controls',{reds},'tamper_refusal_count',numel(reds), ...
 'producer_called_only_to_supply_test_subjects_not_auditor_expectations',true,'original_scientific_sources_loaded',false, ...
 'methods',{methods},'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
file=fullfile(o.OutputFolder,'controls.mat');save(file,'result','-v7');for k=1:2,z=load(file,'result');assert(exact(z.result,result));end
assert(dir(file).bytes+256*1024<=8*1024^2&&c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('SEGMENT_AUDIT_CONTROLS_GREEN positive13 tamperRED36 maps0\n');
end
function ref=reference(segment,index,group)
w=segment.uniform_core.minimum_Hermite_interval_per_guard_group{1};
ref=struct('group',group,'guard',w.guard,'left_index',w.left_index+segment.first_index-1,'right_index',w.right_index+segment.first_index-1, ...
 'minimum_value',w.minimum_value,'origin_kind','segment','origin_index',index,'local_witness_index',1);
end
function row=numberRow(core,path),at=find(cellfun(@(v)strcmp(v.path,path),core.global_fixed_layout_numeric_statistics));assert(isscalar(at));row=core.global_fixed_layout_numeric_statistics{at};end
function row=reject(original,subject,c,expected,label)
actual='';try,AuditDiagnosticSampleTapeSegments_v3(original,subject,c);catch err,actual=err.identifier;end
assert(strcmp(actual,expected),'SegmentAuditControl:Unexpected','%s expected %s actual %s',label,expected,actual);
row=struct('label',label,'expected',expected,'actual',actual,'passed',true);
end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[p,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(p{k},p{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
function ref=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(isequal(id(ref.path),ref));end
function yes=exact(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
