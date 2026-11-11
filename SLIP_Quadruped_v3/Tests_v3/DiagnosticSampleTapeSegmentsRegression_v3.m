function result=DiagnosticSampleTapeSegmentsRegression_v3(o)
% Analytic producer conformance only; independent wrapper audit is separate.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);addpath(fullfile(r,'Tests_v3'));c=o.RunContext;c.check();
assert(~isfile(o.OutputFile));for k=1:numel(o.SourceFiles),verify(o.SourceFiles{k});end
cases=DiagnosticSampleTapeSegmentFixtures_v3();observations=cell(size(cases));
for k=1:numel(cases)
 fixture=cases{k};before=C1ScientificDigest_v3(fixture.samples);
 [core,seen]=SelectDiagnosticSampleTapeSegments_v3(fixture.samples,c);
 assert(strcmp(C1ScientificDigest_v3(fixture.samples),before)&&strcmp(core.original_tape_C1,before));
 assert(isequal(core.segment_ranges,uint32(fixture.known_maximal_ranges))&&numel(core.mode_source_enabled_direction_groups)==fixture.known_global_group_count);
 assert(core.original_full_boundary_records_retained&&core.boundary_calculation_views_are_not_original_records&& ...
 ~core.full_original_tape_reconstruction_or_physical_root_certificate_claimed&&seen.segment_validation_nodes_after_shared_root_charge==seen.canonical_validation_nodes);
 assert(exact(core.selected_complete_original_records,fixture.samples(core.selected_original_indices)));
 if fixture.same_group_schema_boundary_expected,assert(any(cellfun(@(v)v.same_typed_group,core.boundary_views)));end
 for boundary=1:numel(core.boundary_views)
  b=core.boundary_views{boundary};assert(all(ismember([b.left_index,b.right_index],core.selected_original_indices))&&~b.calculation_view_is_original_tape);
  if b.same_typed_group,assert(b.critical_only_calculation_view_created&&isempty(b.view_core.selected_complete_original_records(1).diagnostic_error));end
 end
 known=fixture.analytic_known_values;
 if isfield(known,'minimum_value')
  refs=core.global_Hermite_group_minimum_references;assert(numel(refs)==known.minimum_count);
  for w=1:numel(refs),assert(strcmp(refs{w}.origin_kind,'boundary_view')&&refs{w}.left_index==known.minimum_left&& ...
   refs{w}.right_index==known.minimum_right&&abs(refs{w}.minimum_value-known.minimum_value)<1e-13);end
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
 if isfield(known,'boundary_time_frontiers'),assert(sum(cellfun(@(v)v.view_core.nonincreasing_time_frontiers,core.boundary_views))==known.boundary_time_frontiers);end
 if isfield(known,'envelope_earliest_left')
  assert(core.global_Hermite_group_minimum_references{1}.left_index==known.envelope_earliest_left&& ...
   core.global_Hermite_minimum_reference_policy.coefficient_epsilon_factor==4096&& ...
   ~core.global_Hermite_minimum_reference_policy.strict_physical_minimum_ordering_claimed);
 end
 if strcmp(fixture.name,'returning_layout')||strcmp(fixture.name,'singleton_middle_segment'),assert(numel(core.layouts)==2);end
 observations{k}=struct('name',fixture.name,'input_C1',before,'selected_core_C1',C1ScientificDigest_v3(core),'observation',seen,'analytic_checks_passed',true);
 fprintf('TAPE_SEGMENTS_ANALYTIC %s segments%d retained%d\n',fixture.name,numel(core.segments),numel(core.selected_original_indices));
end
seed=cases{1}.samples;negative={};
bad=rmfield(seed,'energy');negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:RootFields','missing-root');
bad=orderfields(seed,flipud(fieldnames(seed)));negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:RootFields','root-order');
bad=seed;bad(2).physical_admissibility.reasons=@sin;negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Opaque','opaque-auxiliary');
bad=seed;bad(2).energy=sparse(1);negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Numeric','sparse-auxiliary');
bad=seed;bad(2).energy=complex(1,1);negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Numeric','complex-auxiliary');
bad=seed;for k=1:numel(bad),bad(k).guard_values=int8(1);end
negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalDouble','integer-Hermite-channel');
bad=seed;bad(2).state=[1;2;3];negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalLayout','critical-state-layout');
bad=seed;bad(2).source=char(['ab';'cd']);negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalUnknown','nonrow-source');
bad=seed;bad(2).state(1)=NaN;negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalUnknown','nonfinite-state');
bad=seed;bad(2).guard_directions=0;negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalUnknown','unknown-direction');
bad=seed;bad(2).source="first";negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CriticalUnknown','string-source');
bad=repmat(seed(1),20001,1);negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Input','record-cap');
bad=repmat(seed(1),257,1);for k=1:257,if mod(k,2)==0,bad(k).physical_admissibility.reasons={'a'};end;bad(k).time=k;end
negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Segments','maximal-segment-cap');
bad=repmat(seed(1),257,1);for k=1:257,bad(k).physical_admissibility.reasons=repmat('a',1,k);bad(k).time=k;end
negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:Layouts','unique-layout-cap');
bad=seed(1);bad.physical_admissibility.reasons=repmat({0},1,4090);
negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:RecordSchema','schema-row-cap');
bad=seed(1);deep=0;for k=1:130,deep={deep};end;bad.physical_admissibility.reasons=deep;
negative{end+1}=refuse(@()SelectDiagnosticSampleTapeSegments_v3(bad,c),'TapeSegments:CanonicalCapacity','depth-cap');
assert(numel(negative)==16&&numel(observations)==12);
result=struct('schema','segmented-diagnostic-tape-analytic-producer-controls-v1','passed',true,'analytic_cases',{observations}, ...
 'analytic_case_count',numel(observations),'negative_controls',{negative},'negative_control_count',numel(negative), ...
 'independent_wrapper_audit_performed',false,'original_source_payloads_loaded',false,'new_maps',0,'new_ODE',0, ...
 'no_original_scientific_custody_or_retirement_inferred',true,'run_context',c.snapshot());
save(o.OutputFile,'result','-v7');for pass=1:2,z=load(o.OutputFile,'result');assert(exact(z.result,result));end
assert(dirBytes(o.OutputFile)<=8*1024^2);for k=1:numel(o.SourceFiles),verify(o.SourceFiles{k});end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('TAPE_SEGMENTS_PRODUCER_CONTROL_GREEN analytic12 RED16 maps0\n');
end
function row=numberRow(core,path),at=find(cellfun(@(v)strcmp(v.path,path),core.global_fixed_layout_numeric_statistics));assert(isscalar(at));row=core.global_fixed_layout_numeric_statistics{at};end
function row=refuse(call,id,label),actual='';try,call();catch err,actual=err.identifier;end;assert(strcmp(actual,id),'TapeSegmentsTest:Control','%s expected %s actual %s',label,id,actual);row=struct('label',label,'expected',id,'actual',actual,'passed',true);end
function n=dirBytes(p),d=dir(p);assert(isscalar(d)&&~d.isdir);n=d.bytes;end
function yes=exact(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function verify(v),d=dir(v.path);assert(isscalar(d)&&~d.isdir&&d.bytes==v.bytes&&strcmp(RoundSHA256_v3(v.path),v.sha256));end
