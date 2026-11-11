function receipt=MaterializeQualifiedPALEarnedPair_v3(o)
% Materialize two stored native occurrences and their already-earned edge.
% This is an initializer projection, not whole-source custody or admission.
methods=methodEpoch();
if strcmp(o.Action,'methods'),receipt=struct('sources',{methods});return,end
c=o.RunContext;c.check();assert(strcmp(o.Action,'materialize'));
required={'Action';'RunContext';'GeometryAudit';'GeometryClosed';'PhysicalOwner';'PrimarySources';'ResultSources';'FineSources'; ...
 'SourceFiles';'OutputFile';'CoordinateFile';'ReceiptFile'};
assert(isequal(sort(fieldnames(o)),sort(required))&&numel(o.PrimarySources)==2&&numel(o.ResultSources)==2&&numel(o.FineSources)==2);
refs=uniqueRefs([{o.GeometryAudit,o.GeometryClosed,o.PhysicalOwner},reshape(o.PrimarySources,1,[]),reshape(o.ResultSources,1,[]),methods]);
for k=1:2,assert(numel(o.FineSources{k})==2);refs=uniqueRefs([refs,reshape(o.FineSources{k},1,[])]);end
assert(equal(refs,uniqueRefs(o.SourceFiles)));guards(refs,c);
for file={o.OutputFile,o.CoordinateFile,o.ReceiptFile},assert(~isfile(file{1})&&isfolder(fileparts(file{1})));end
audit=readOne(o.GeometryAudit,'audit',16*1024^2);observer=readOne(o.GeometryClosed,'closed',16*1024^2);
assert(good(observer)&&bound(observer,o.GeometryAudit)&&strcmp(observer.run_context.identity,audit.run_context.identity)&& ...
 strcmp(audit.schema,'closed-qualified-PAL-exact-native-identity-and-earned-pair-geometry-v1')&& ...
 ~audit.new_periodic_admission_or_qualification_performed&&~audit.graph_mutation_or_new_geometric_coverage_inferred);
ownerRef=declared(audit.source_owner,audit.source_manifest);assert(same(ownerRef,o.PhysicalOwner));verify(ownerRef);
% The owner is a separately registered complete metadata source.
assert(any(cellfun(@(v)same(v,ownerRef),o.SourceFiles)),'EarnedPair:OwnerRegistration');
owner=readOne(ownerRef,'closed',16*1024^2);assert(good(owner));
indices=audit.last_earned_pair_geometry.source_indices;assert(numel(indices)==2&&indices(2)==indices(1)+1);
coordinates={audit.last_earned_pair_geometry.prior_coordinates(:),audit.last_earned_pair_geometry.last_coordinates(:)};
points=cell(2,1);records=cell(2,1);results=cell(2,1);nativeIDs=cell(2,1);component=['earned-pair-' o.ResultSources{2}.sha256];
for k=1:2
 c.check();rawRef=o.PrimarySources{k};resultRef=o.ResultSources{k};
 declared(rawRef,audit.source_manifest);declared(resultRef,audit.source_manifest);
 assert(bound(owner,rawRef)&&bound(owner,resultRef));
 result=readOne(resultRef,'result',16*1024^2);results{k}=result;
 assert(result.accepted&&result.qualified&&result.B_family_credit&&strcmp(result.validated_gait_type,'B')&&result.phase_match.resolved&& ...
  result.engine_point_index==indices(k)&&same(result.primary_source,rawRef)&&same(result.raw_PSS_return_source,rawRef)&& ...
  strcmp(result.run_context.identity,owner.run_context.identity)&&isempty(fieldnames(result.failure)));
 returned=readOne(rawRef,'returned',1536*1024^2);
 actual=returned.literal_returned_solver_coordinates;
 assert(~returned.compaction_or_extra_qualification_performed&&isa(actual,'double')&&isequal(size(actual),[9 1])&& ...
  isa(returned.caller_augmented_coordinates,'double')&&isequal(size(returned.caller_augmented_coordinates),[9 1])&& ...
  all(isfinite(actual))&&equal(actual,returned.caller_augmented_coordinates)&&equal(actual,coordinates{k})&&nine(returned.report));
 classification=returned.report.classification;
 assert(strcmp(classification.validated_gait_type,'B')&&classification.flight_count_certain&& ...
  classification.primitive_flight_count==result.primary_primitive_flight_count&& ...
  ismember(result.primary_primitive_flight_count,[1 2])&& ...
  strcmp(classification.canonical_point_label,result.native_label)&& ...
  isequal(classification.canonical_label_qualified,result.primary_canonical_label_qualified));
 schema=QuadrupedSchema_v3();stateIndices=[schema.State.dx,schema.State.y,schema.State.phi,schema.State.dphi, ...
  schema.Leg.AngleIndices(1),schema.Leg.RateIndices(1),schema.Leg.AngleIndices(3),schema.Leg.RateIndices(3)];
 stateCoordinates=returned.orbit.initial_state(stateIndices);
 assert(equal(stateCoordinates(:),actual(1:8)),'EarnedPair:StateCoordinates');
 for j=1:2
  ref=o.FineSources{k}{j};declared(ref,audit.source_manifest);assert(bound(owner,ref)&&same(ref,result.fine_sources{j}));
  fine=readOne(ref,'fine',64*1024^2);steps=[.0005 .00025];
  assert(fine.passed&&same(fine.source_identity,rawRef)&&fine.MaxStep==steps(j)&& ...
   strcmp(fine.map_context_identity,owner.run_context.identity)&&strcmp(fine.gait.validated_gait_type,'B')&& ...
   fine.gait.flight_count_certain&&fine.gait.primitive_flight_count==result.primary_primitive_flight_count&& ...
   isequal(fine.gait.canonical_label_qualified,result.fine_canonical_label_qualified(j))&& ...
   strcmp(fine.gait.canonical_point_label,result.fine_native_labels{j}));clear fine;
 end
 enabled=k==2;from=[];if enabled,from=1;end
 metadata=struct('component_identity',component,'order',indices(k),'classification',char(result.native_label), ...
  'nativeE',result.actual_energy,'signedmeanU',result.mean_signed_velocity,'edge_enabled',enabled,'edge_from',from);
 context=struct('role','accepted','occurrence_id',['source-sha256:' resultRef.sha256], ...
  'source_reference',reference(rawRef),'source_index',indices(k),'expected_index',k,'native_id',result.native_id);
 if enabled
  assert(result.ordinary_adjacent_edge_qualified&&result.adjacency.passed&&result.section_check.compatible&& ...
   result.cohort_chart_compatible&&numel(result.fine_hyperplane_checks)==2&&all(cellfun(@(v)v.passed,result.fine_hyperplane_checks)));
  context.physical_edge_provenance=struct('kind','historical_physical_edge','source_reference',reference(audit.source_state), ...
   'source_from',indices(1),'source_to',indices(2),'receipt_reference',reference(resultRef),'receipt_availability','current');
 end
 records{k}=EssentialBranchSolutionFile_v3.project(returned.orbit,returned.report,metadata,context);
 assert(strcmp(records{k}.native_id,result.native_id));nativeIDs{k}=result.native_id;
 points{k}=struct('native_id',result.native_id,'coordinates',actual,'primary_source',rawRef,'result_source',resultRef);clear returned;
end
source_coordinates=struct('schema','native-initializer-independent-coordinate-source-v1','points',{points}, ...
 'geometry_audit',o.GeometryAudit,'geometry_actual_closed',o.GeometryClosed,'physical_owner',ownerRef, ...
 'new_admission_or_qualification_performed',false,'derived_H_substituted_for_solved_energy',false);
save(o.CoordinateFile,'source_coordinates','-v7');assert(identity(o.CoordinateFile).bytes<=1024^2);
for pass=1:2,z=load(o.CoordinateFile,'source_coordinates');assert(equal(z.source_coordinates,source_coordinates));end
edge=struct('from',1,'to',2,'component_identity',component,'provenance',records{2}.context.physical_edge_provenance);
branch=struct('schema','C1-essential-branch-graph-v1','role','stored-native-earned-pair-initializer', ...
 'displayname','Stored final earned pair; partial native initializer', 'physical_edges',{{edge}}, ...
 'record_equalities',{cell(0,1)},'qualified_aliases',{cell(0,1)},'numerical_seams',{cell(0,1)}, ...
 'source_versions',{{reference(o.GeometryAudit);reference(o.GeometryClosed);reference(identity(o.CoordinateFile))}});
index=EssentialBranchSolutionFile_v3.writeProjections(o.OutputFile,branch,records,4*1024^2);
for pass=1:2
 for k=1:2
  [orbit,report,metadata]=EssentialBranchSolutionFile_v3.loadSolution(o.OutputFile,k);
  projected=EssentialBranchSolutionFile_v3.project(orbit,report,metadata,index.points{k}.provenance);
  assert(equal(projected,records{k}));
 end
end
receipt=struct('schema','stored-qualified-PAL-two-occurrence-earned-pair-initializer-v1','dataset',identity(o.OutputFile), ...
 'coordinate_source',identity(o.CoordinateFile),'native_ids',{nativeIDs},'source_indices',indices, ...
 'geometry_audit',o.GeometryAudit,'geometry_actual_closed',o.GeometryClosed,'physical_owner',ownerRef, ...
 'stored_ordinary_edge_count',1,'new_edge_qualification_performed',false,'new_admission_or_qualification_performed',false, ...
 'old_base_alias_or_incoming_edge_inferred',false,'whole_raw_PSS_or_state_or_failure_custody_claimed',false, ...
 'source_retirement_authorized',false,'two_native_readbacks_equal',true,'independent_coordinates_copied_literally',true, ...
 'derived_H_substituted_for_solved_energy',false,'methods',{methods},'run_context',c.snapshot());
receipt.literal_stored_label_decisions=cellfun(@(v)struct('native_label',v.native_label, ...
 'primary_canonical_label_qualified',v.primary_canonical_label_qualified,'fine_native_labels',{v.fine_native_labels}, ...
 'fine_canonical_label_qualified',v.fine_canonical_label_qualified,'target_label_credit',v.target_label_credit, ...
 'validated_gait_type',v.validated_gait_type,'B_family_credit',v.B_family_credit,'qualified',v.qualified),results,'UniformOutput',false);
save(o.ReceiptFile,'receipt','-v7');for pass=1:2,z=load(o.ReceiptFile,'receipt');assert(equal(z.receipt,receipt));end
assert(sum(cellfun(@fileBytes,{o.OutputFile,o.CoordinateFile,o.ReceiptFile}))+256*1024<=8*1024^2);
guards(refs,c);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('QUALIFIED_PAL_EARNED_PAIR_GREEN records2 historicalEdges1 newAdmission0 maps0\n');
end
function refs=methodEpoch()
names={mfilename,'V3Root_v3','V3AddPaths_v3','RoundSHA256_v3','C1ScientificDigest_v3','EssentialBranchSolutionFile_v3', ...
 'RecordedReturnPolicy_v3','OrbitContentIdentity_v3','QuadrupedSchema_v3','HybridOrbit_v3','Trajectory_v3', ...
 'ReturnPolicyBase_v3','BLMarkedApexReturnPolicy_v3','FirstReturnPolicy_v3','IteratedReturnPolicy_v3','EventCycleReturnPolicy_v3'};
refs=uniqueRefs(cellfun(@(n)identity(which(n)),names,'UniformOutput',false));
end
function value=readOne(ref,name,cap)
verify(ref);h=whos('-file',ref.path);at=find(strcmp({h.name},name));assert(isscalar(at)&&h(at).bytes<=cap,'EarnedPair:ReadCap');
settings=warning('query','all');[m,i]=lastwarn;guard=onCleanup(@()restore(settings,m,i));warning('on','all');lastwarn('');
messages=evalc('z=load(ref.path,name);');clear guard;assert(isempty(messages),'EarnedPair:LoadMessages');value=z.(name);verify(ref);
end
function restore(s,m,i),warning(s);lastwarn(m,i);end
function ref=declared(ref,list),at=find(cellfun(@(v)same(v,ref),list));assert(isscalar(at),'EarnedPair:Undeclared');end
function yes=nine(r),names={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'};yes=isequal(r.accepted,true)&&numel(fieldnames(r.acceptance_gates))==9&&all(cellfun(@(n)isequal(r.acceptance_gates.(n),true),names));end
function yes=good(v),yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&&v.run_context.map_unfinished==0;end
function yes=bound(v,s),yes=any(cellfun(@(x)same(x,s),v.result_sources));end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function yes=same(a,b),yes=strcmp(a.path,b.path)&&strcmp(a.sha256,b.sha256);if isfield(a,'bytes')&&isfield(b,'bytes'),yes=yes&&a.bytes==b.bytes;end,end
function v=reference(ref),v=struct('file',ref.path,'sha256',ref.sha256);end
function n=fileBytes(p),d=dir(p);assert(isscalar(d)&&~d.isdir);n=d.bytes;end
function ref=identity(p),ref=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',fileBytes(p));end
function verify(ref),assert(isequal(identity(ref.path),ref),'EarnedPair:Changed');end
function guards(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=reshape(order,1,[]),v=refs{k};if ~isempty(out)&&strcmp(v.path,out{end}.path),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;end
