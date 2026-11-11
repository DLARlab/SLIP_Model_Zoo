function report=BuildQualifiedBoundingCollectionDescriptor_v3(o)
% Compile already-stored qualified occurrences, with separate physical/fine owners.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);
methods=cellfun(@(n)id(which(n)),{mfilename,'V3Root_v3','V3AddPaths_v3', ...
 'C1ScientificDigest_v3','ProjectPointQualificationFacts_v3','RoundSHA256_v3'},'UniformOutput',false);
if strcmp(o.Action,'methods'),report=struct('sources',{methods},'scientific_payloads_loaded',0);return,end
expected={'Action';'RunContext';'DeclarationSource';'ConstructorRequests';'CodeArchives';'DeclaredFiles'; ...
 'ContractSource';'CanaryKeys';'OutputFile';'CanaryFile';'ReportFile'};
assert(strcmp(o.Action,'compile')&&isequal(sort(fieldnames(o)),sort(expected)));
c=o.RunContext;c.check();known=uniqueRefs(o.DeclaredFiles);for k=1:numel(known),verify(known{k});end
for k=1:numel(methods),declared(known,methods{k});end
declared(known,o.DeclarationSource);declared(known,o.ContractSource);d=jsondecode(fileread(o.DeclarationSource.path));
points=asCells(d.ordered_points);n=numel(points);assert(n>=1&&n<=64&&d.occurrence_count==n&&d.point_role_count==10*n);
genericDeclaration=isfield(d,'schema')&&strcmp(d.schema,'stored-qualified-generic-bounding-envelope-declaration-v1');
assert(~d.new_qualification_or_source_release_inferred);
if genericDeclaration
 assert(d.complete_declared_returned_primary_envelopes_in_scope&&~d.raw_failure_tapes_opaque_states_or_point_extras_coverage_claimed);
else
 assert(~d.raw_PSS_failure_tapes_opaque_states_or_point_extras_coverage_claimed);
end
keys=cellfun(@(v)v.key,points,'UniformOutput',false);assert(numel(unique(keys))==n);
assert(iscell(o.CanaryKeys)&&~isempty(o.CanaryKeys)&&all(ismember(o.CanaryKeys,keys)));
for f={o.OutputFile,o.CanaryFile,o.ReportFile},assert(~isfile(f{1})&&isfolder(fileparts(f{1}))&&startsWith(canonical(f{1}),[canonical(r) filesep]));end
S=struct('sources',{{}},'joins',{{}},'known',{known});owners={};ownerNames=fieldnames(d.owners);
for k=1:numel(ownerNames)
 q=d.owners.(ownerNames{k});closed=readSmall(declared(known,q.closed),'closed');start=readSmall(declared(known,q.start),'invocation');
 assert(actualClosed(closed)&&strcmp(start.id,closed.id)&&strcmp(start.context_identity,closed.run_context.identity)&&same(start.helper_source,closed.helper_source));
 [S,ownerKey]=add(S,['owner-' closed.id],q.closed,'mat','closed-owner',{'closed'},'',struct('kind','self-closed-record'),{});
 [S,startKey]=add(S,['start-' closed.id],q.start,'mat','producer-start',{'invocation'},'',struct('kind','paired-start-record','authority_source',q.closed),{});
 [S,shared]=methodRows(S,start.shared_core_epoch,q.start,q.closed,startKey,{'invocation','shared_core_epoch'},o.CodeArchives,['shared-' closed.id]);
 [S,helper]=methodRows(S,{start.helper_source},q.start,q.closed,startKey,{'invocation','helper_source'},o.CodeArchives,['helper-' closed.id],false);
 owners{end+1}=struct('id',closed.id,'closed',closed,'start',start,'closed_source',q.closed,'start_source',q.start, ...
  'owner_key',ownerKey,'start_key',startKey,'shared_method_keys',{shared},'helper_key',helper{1}); %#ok<AGROW>
end
constructors=cell(size(o.ConstructorRequests));
for k=1:numel(constructors)
 q=o.ConstructorRequests{k};owner=readSmall(declared(known,q.closed),'closed');start=readSmall(declared(known,q.start),'invocation');
 control=readSmall(declared(known,q.control),'control');
 assert(actualClosed(owner)&&isempty(fieldnames(owner.failure))&&owner.run_context.map_attempts==0&&owner.run_context.map_completed==0&& ...
  bound(owner,q.control)&&strcmp(start.id,owner.id)&&strcmp(start.context_identity,owner.run_context.identity)&&same(start.helper_source,owner.helper_source));
 expectedReds=19;genericConstructor=isfield(q,'constructor_profile')&&strcmp(q.constructor_profile,'generic-bounding-public-PAL-v1');
 if genericConstructor
  assert(ismember(q.expected_native_label,{'BG1','BE1'}));expectedReds=24+2*strcmp(q.expected_native_label,'BE1');
  assert(q.expected_negative_control_count==expectedReds&& ...
   strcmp(control.schema,'qualified-bounding-public-PAL-source-and-shared-loop-controls-v1')&& ...
   control.prepared.configuration.generic_bounding_mode&&control.actual_count_preserved&& ...
   control.prepared.configuration.base_solved_dimension==8&&control.prepared.configuration.increment_solved_dimension==9&& ...
   control.prepared.posture_credit_controls.generic_B_other_label_continues&& ...
   control.prepared.selected_header_controls.actual_returned_cell_transition_relationship_checked&& ...
   control.prepared.selected_header_controls.repeated_header_callback_reuses_first_HOLD);
 end
 assert(control.passed&&control.negative_control_count==expectedReds&&control.new_maps==0&&control.new_ODE==0&& ...
  control.prepared.constructor_passed&&same(control.control_helper_source,owner.helper_source)&& ...
  strcmp(control.run_context.identity,owner.run_context.identity));
 cfg=control.prepared.configuration;assert(strcmp(cfg.schema,'qualified-bounding-fresh-public-PAL-configuration-v1'));
 if genericConstructor,assert(strcmp(cfg.expected_native_label,q.expected_native_label));end
 [S,ownerKey]=add(S,['constructor-owner-' owner.id],q.closed,'mat','closed-owner',{'closed'},'',struct('kind','self-closed-record'),{});
 [S,startKey]=add(S,['constructor-start-' owner.id],q.start,'mat','producer-start',{'invocation'},'',struct('kind','paired-start-record','authority_source',q.closed),{});
 [S,controlKey]=add(S,['constructor-control-' owner.id],q.control,'mat','constructor-control',{'control'},'',struct('kind','actual-closed-manifest','authority_source',q.closed),{});
 [S,methodKeys]=methodRows(S,cfg.methods,q.control,q.closed,controlKey,{'control','prepared','configuration','methods'},o.CodeArchives,['constructor-method-' owner.id]);
 [S,~]=methodRows(S,start.shared_core_epoch,q.start,q.closed,startKey,{'invocation','shared_core_epoch'},o.CodeArchives,['constructor-shared-' owner.id]);
 [S,~]=methodRows(S,{control.control_helper_source},q.control,q.closed,controlKey,{'control','control_helper_source'},o.CodeArchives,['constructor-audit-' owner.id],false);
 constructors{k}=struct('primary_owner_id',q.primary_owner_id,'control_source',q.control,'owner_source',q.closed, ...
  'cfg',cfg,'control_key',controlKey,'owner_key',ownerKey,'method_keys',{methodKeys},'generic',genericConstructor);
end
occurrences=cell(n,1);results=cell(n,1);relations={};pointRoles=0;
for k=1:n
 c.check();q=points{k};physical=byID(owners,q.primary_root_owner);fineOwner=byID(owners,q.result_fine_owner);
 ctorAt=find(cellfun(@(v)strcmp(v.primary_owner_id,q.primary_root_owner),constructors));assert(isscalar(ctorAt));ctor=constructors{ctorAt};genericConstructor=ctor.generic;
 assert(same(physical.start.function_options.ConstructorSource,ctor.control_source)&&same(physical.start.function_options.ConstructorClosed,ctor.owner_source));
 result=readSmall(declared(known,q.result),'result');results{k}=result;
 assert(bound(fineOwner.closed,q.result)&&bound(physical.closed,q.primary)&&same(result.primary_source,q.primary)&& ...
  result.qualified&&strcmp(result.native_label,q.label)&& ...
  result.phase_match.resolved&&result.apex_velocity>=-1e-8&&isempty(fieldnames(result.failure))&& ...
  result.engine_point_index==q.engine_point_index&&strcmp(result.run_context.identity,fineOwner.closed.run_context.identity));
 profile='ordinary-qualified-bounding-PAL-v1';completion=strcmp(q.source_qualification_profile,'accepted-bounding-PAL-return-two-fine-completion-v1');
 generic=strcmp(q.source_qualification_profile,'generic-public-PAL-result-v1');primaryPrefix={};
 if generic
  assert(genericDeclaration&&genericConstructor&&strcmp(q.primary_root_owner,q.result_fine_owner)&& ...
   strcmp(q.primary_scientific_role,'literal-periodic-returned-envelope')&&strcmp(q.validated_gait_type,'B')&& ...
   strcmp(result.validated_gait_type,'B')&&isequal(result.B_family_credit,true)&& ...
   isequal(result.primary_canonical_label_qualified,q.canonical_label_qualified)&& ...
   isequal(result.target_label_credit,q.target_label_credit)&& ...
   result.primary_primitive_flight_count==q.primitive_flight_count&&ismember(q.primitive_flight_count,[1 2]));
  profile='generic-qualified-bounding-PAL-v1';primaryPrefix={'returned'};
 elseif completion,profile=q.source_qualification_profile;
 else,assert(strcmp(q.source_qualification_profile,'ordinary-public-PAL-result-v1')&&strcmp(q.primary_root_owner,q.result_fine_owner));end
 if ~generic
  assert(result.primary_canonical_label_qualified&&numel(result.fine_canonical_label_qualified)==2&& ...
   all(result.fine_canonical_label_qualified)&&numel(result.fine_native_labels)==2&& ...
   all(cellfun(@(v)strcmp(v,q.label),result.fine_native_labels)));
 end
 [selected,decision]=selectStoredBoundingQualification(result,profile);
 primaryCustody=struct('kind','actual-closed-manifest','authority_source',physical.closed_source);
 fineCustody=struct('kind','actual-closed-manifest','authority_source',fineOwner.closed_source);
 if generic
  [S,primaryKey]=add(S,[q.key ':primary'],q.primary,'mat','literal-periodic-returned-envelope', ...
   {'returned'},q.key,primaryCustody,{{'returned','root_info'},{'returned','report','solver'}});
 else
  [S,primaryKey]=add(S,[q.key ':primary'],q.primary,'mat','periodic-primary', ...
   {'coordinates','orbit','prepared_source','report','root_info','storage'},q.key,primaryCustody,{{'root_info'},{'report','solver'}});
 end
 [S,resultKey]=add(S,[q.key ':result'],q.result,'mat','qualification-result',{'result'},q.key,fineCustody,{});pointRoles=pointRoles+2;
 S=join(S,payload(resultKey,{'result','primary_source'}),sourceID(primaryKey),'source-identity','actual result primary identity');
 S=join(S,payload(resultKey,{'result','native_id'}),nativeID(primaryKey),'C1-equal','original result to freshly computed primary native identity');
 S=join(S,payload(resultKey,{'result','run_context','identity'}),payload(fineOwner.owner_key,{'closed','run_context','identity'}),'C1-equal','actual result and fine owner');
 S=join(S,payload(primaryKey,[primaryPrefix,{'report','run_context','identity'}]),payload(physical.owner_key,{'closed','run_context','identity'}),'C1-equal','separate original primary and root owner');
 S=join(S,payload(primaryKey,[primaryPrefix,{'prepared_source'}]),literal(struct()),'C1-equal','literal empty primary preparer, no invented source');
 S=join(S,payload(primaryKey,[primaryPrefix,{'report','accepted'}]),literal(true),'C1-equal','source-time primary admission');
 for gate={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'}
  S=join(S,payload(primaryKey,[primaryPrefix,{'report','acceptance_gates',gate{1}}]),literal(true),'C1-equal','source-time primary nine-gate decision');
 end
 fields=fieldnames(selected);for j=1:numel(fields)
  field=fields{j};path={'result',field};if strcmp(field,'phase_match_resolved'),path={'result','phase_match','resolved'};end
  S=join(S,payload(resultKey,path),literal(selected.(field)),'C1-equal','explicit selected original qualification field');
 end
 S=join(S,payload(resultKey,{'result','period'}),payload(primaryKey,[primaryPrefix,{'orbit','properties','period'}]),'C1-equal','original primary period');
 S=join(S,payload(resultKey,{'result','native_label'}),payload(primaryKey,[primaryPrefix,{'report','classification','canonical_point_label'}]),'C1-equal','original primary canonical label');
 if generic
  S=join(S,payload(resultKey,{'result','raw_PSS_return_source'}),sourceID(primaryKey),'source-identity','one exact primary and raw physical source');
  S=join(S,payload(primaryKey,{'returned','compaction_or_extra_qualification_performed'}),literal(false),'C1-equal','literal pre-compaction raw return');
  S=join(S,payload(primaryKey,{'returned','literal_returned_solver_coordinates'}),payload(primaryKey,{'returned','report','final_coordinates'}),'C1-equal','literal actual solved coordinates, including eight-vector base');
  if q.engine_point_index>1
   S=join(S,payload(primaryKey,{'returned','caller_augmented_coordinates'}),payload(primaryKey,{'returned','literal_returned_solver_coordinates'}),'C1-equal','increment actual nine solved coordinates');
  end
  S=join(S,payload(primaryKey,{'returned','report','classification','canonical_label_qualified'}),literal(q.canonical_label_qualified),'C1-equal','literal primary canonical credit, including false');
  S=join(S,payload(primaryKey,{'returned','report','classification','validated_gait_type'}),literal(result.validated_gait_type),'C1-equal','stored physical B family');
  S=join(S,payload(primaryKey,{'returned','report','classification','primitive_flight_count'}),literal(q.primitive_flight_count),'C1-equal','actual certain physical flight count');
  S=join(S,payload(primaryKey,{'returned','report','classification','flight_count_certain'}),literal(true),'C1-equal','actual primary flight-count certainty');
 end
 S=join(S,payload(physical.start_key,{'invocation','function_options','ConstructorSource'}),sourceID(ctor.control_key),'source-identity','original producer actual constructor');
 S=join(S,payload(physical.start_key,{'invocation','function_options','ConstructorClosed'}),sourceID(ctor.owner_key),'source-identity','original producer actual constructor closed');
 fineRequests=asCells(q.fine_roles);assert(numel(fineRequests)==2&&numel(result.fine_sources)==2);fineRoles=cell(1,2);
 for j=1:2
  f=fineRequests{j};assert(same(f.wrapper,result.fine_sources{j}));
  fineType='';if generic,fineType=result.validated_gait_type;end
  [S,fineRoles{j}]=addFine(S,f,q.key,j,primaryKey,fineOwner,physical,completion,fineCustody,result.fine_native_labels{j},primaryPrefix,result.fine_canonical_label_qualified(j),generic,result.primary_primitive_flight_count,fineType);pointRoles=pointRoles+4;
  S=join(S,payload(resultKey,{'result','fine_sources',j}),sourceID(fineRoles{j}.wrapper_key),'source-identity','ordered original fine wrapper');
 end
 if completion
  assert(same(result.accepted_owner,physical.closed_source));
  S=join(S,payload(resultKey,{'result','accepted_owner'}),sourceID(physical.owner_key),'source-identity','completion original accepted physical owner');
  [S,~]=methodRows(S,result.source_epoch,q.result,fineOwner.closed_source,resultKey,{'result','source_epoch'},o.CodeArchives,[q.key '-completion-method']);
 end
 receipt=struct('original_result_source',q.result,'actual_owner_source',fineOwner.closed_source,'actual_start_source',fineOwner.start_source, ...
  'original_primary_owner_source',physical.closed_source,'original_primary_start_source',physical.start_source, ...
  'actual_constructor_source',ctor.control_source,'actual_constructor_closed',ctor.owner_source,'constructor_control_key',ctor.control_key, ...
  'physics_method_source_keys',{ctor.method_keys},'producer_shared_epoch_method_source_keys',{fineOwner.shared_method_keys}, ...
  'source_qualification_record',selected,'source_qualification_record_C1',C1ScientificDigest_v3(selected), ...
  'source_qualification_record_is_explicit_selected_plain_fields',true,'whole_original_result_payload_coverage_claimed_by_this_receipt',false, ...
  'stored_admission_decision_profile',decision,'native_id',result.native_id,'native_label',result.native_label, ...
  'new_admission_inferred',false,'source_to_fresh_base_edge_inferred',false,'raw_PSS_return_payload_coverage_claimed',false, ...
  'opaque_PAL_state_payload_coverage_claimed',false,'original_source_owner_failure_preserved',physical.closed.failure, ...
  'returned_primary_envelope_scientific_role_declared',generic);
 occurrences{k}=struct('key',q.key,'kind','B','primary_key',primaryKey,'result_key',resultKey,'owner_key',fineOwner.owner_key, ...
  'primary_owner_key',physical.owner_key,'fine_roles',{fineRoles},'primary_preparer_key','','literal_relation_receipts',receipt);
end
components=asCells(d.components);used=false(1,n);
for componentAt=1:numel(components)
 component=components{componentAt};componentKeys=reshape(component.ordered_point_keys,1,[]);
 assert(all(ismember(componentKeys,keys))&&component.no_source_to_base_link_inferred);
 componentIndices=find(ismember(keys,componentKeys));assert(~any(used(componentIndices)));used(componentIndices)=true;
 expectedPairs=pairRows(component.earned_internal_edge_pairs);assert(size(expectedPairs,1)==numel(componentKeys)-1);
 for edgeAt=2:numel(componentKeys)
  assert(strcmp(expectedPairs{edgeAt-1,1},componentKeys{edgeAt-1})&&strcmp(expectedPairs{edgeAt-1,2},componentKeys{edgeAt}));
  a=find(strcmp(keys,componentKeys{edgeAt-1}));b=find(strcmp(keys,componentKeys{edgeAt}));assert(isscalar(a)&&isscalar(b));
  left=results{a};right=results{b};q=points{b};assert(right.engine_point_index==left.engine_point_index+1&&right.ordinary_adjacent_edge_qualified);
  if isfield(right,'schema')&&strcmp(right.schema,'accepted-bounding-PAL-return-two-fine-completion-v1')
   adjacency=right.literal_original_adjacency;section=right.parent_section_check;cohort=right.parent_cohort_chart_compatible;
   adjacencyPath={'result','literal_original_adjacency'};sectionPath={'result','parent_section_check'};cohortPath={'result','parent_cohort_chart_compatible'};
   assert(same(right.parent_result,points{a}.result)&&same(right.parent_primary,points{a}.primary));
   S=join(S,payload(occurrences{b}.result_key,{'result','parent_result'}),sourceID(occurrences{a}.result_key),'source-identity','actual completion parent result');
   S=join(S,payload(occurrences{b}.result_key,{'result','parent_primary'}),sourceID(occurrences{a}.primary_key),'source-identity','actual completion parent primary');
  else
   adjacency=right.adjacency;section=right.section_check;cohort=right.cohort_chart_compatible;
   adjacencyPath={'result','adjacency'};sectionPath={'result','section_check'};cohortPath={'result','cohort_chart_compatible'};
   assert(strcmp(points{a}.result_fine_owner,q.result_fine_owner));
  end
  assert(adjacency.passed&&section.compatible&&cohort&&numel(right.fine_hyperplane_checks)==2&&all(cellfun(@(v)v.passed,right.fine_hyperplane_checks)));
  S=join(S,payload(occurrences{b}.result_key,adjacencyPath),literal(adjacency),'C1-equal','literal original adjacency authority');
  S=join(S,payload(occurrences{b}.result_key,sectionPath),literal(section),'C1-equal','literal original section authority');
  S=join(S,payload(occurrences{b}.result_key,cohortPath),literal(cohort),'C1-equal','literal original cohort authority');
  S=join(S,payload(occurrences{b}.result_key,{'result','fine_hyperplane_checks'}),literal(right.fine_hyperplane_checks),'C1-equal','literal original fine plane authority');
  rightOwner=byID(owners,q.result_fine_owner);
  relations{end+1,1}=struct('kind','literal-earned-internal-bounding-adjacency','left_occurrence_key',points{a}.key, ...
   'right_occurrence_key',q.key,'result_source_key',occurrences{b}.result_key,'actual_result_source',q.result, ...
   'actual_owner_source',rightOwner.closed_source,'adjacency',adjacency,'section_check',section, ...
   'cohort_chart_compatible',cohort,'fine_hyperplane_checks',{right.fine_hyperplane_checks}, ...
   'ordinary_adjacent_edge_qualified',right.ordinary_adjacent_edge_qualified,'new_edge_qualification_performed',false); %#ok<AGROW>
 end
end
assert(all(used)&&pointRoles==10*n&&numel(relations)==d.earned_internal_edge_count);
descriptor=struct('schema','scientific-source-collection-descriptor-v1','contract_source',o.ContractSource, ...
 'loss_policy','native-dense-checked-owner-maps-root-journal-v1','sources',{S.sources},'occurrences',{occurrences}, ...
 'relations',{relations},'declared_joins',{S.joins},'limits',struct('capsule_bytes',48*1024^2,'carrier_bytes',8*1024^2,'audit_bytes',8*1024^2), ...
 'scope','Stored qualified occurrences and literal earned component edges only; no new admission, source-to-base edge, raw PSS, state or failure-tape coverage.');
if genericDeclaration
 descriptor.scope='Stored qualified generic B occurrences and their complete declared returned-primary envelopes under explicit scientific projection losses; literal canonical-credit flags and earned internal edges only. No new admission, source-base alias/edge, failure-tape, opaque state, point-extras or private-runtime restoration claim.';
end
canary=descriptor;canary.occurrences=occurrences(ismember(keys,o.CanaryKeys));
canary.relations=relations(cellfun(@(v)all(ismember({v.left_occurrence_key,v.right_occurrence_key},o.CanaryKeys)),relations));
canary.sources=S.sources(cellfun(@(v)isempty(v.occurrence_keys)||any(ismember(v.occurrence_keys,o.CanaryKeys)),S.sources));
canarySourceKeys=cellfun(@(v)v.key,canary.sources,'UniformOutput',false);
canary.declared_joins=S.joins(cellfun(@(v)available(v.left,canarySourceKeys)&&available(v.right,canarySourceKeys),S.joins));
for k=1:numel(canary.sources),canary.sources{k}.occurrence_keys=intersect(canary.sources{k}.occurrence_keys,o.CanaryKeys,'stable');end
canary.scope='Explicit declared canary occurrences only; all other occurrences remain outside this collection.';
values={descriptor,canary};files={o.OutputFile,o.CanaryFile};for k=1:2,descriptor=values{k};save(files{k},'descriptor','-v7');for pass=1:2,z=load(files{k},'descriptor');assert(equal(z.descriptor,descriptor));end,end
report=struct('schema','stored-qualified-bounding-descriptor-compilation-v1','full_descriptor',id(o.OutputFile), ...
 'canary_descriptor',id(o.CanaryFile),'occurrence_count',n,'point_role_count',pointRoles,'relation_count',numel(relations), ...
 'source_row_count',numel(S.sources),'declared_join_count',numel(S.joins),'canary_occurrence_keys',{o.CanaryKeys}, ...
 'new_qualification_performed',false,'complete_scientific_coverage_claimed',false,'source_retirement_authorized',false, ...
 'raw_PSS_state_failure_tapes_remain_HOLD',true,'new_maps',0,'new_ODE',0,'methods',{methods},'run_context',c.snapshot());
save(o.ReportFile,'report','-v7');for pass=1:2,z=load(o.ReportFile,'report');assert(equal(z.report,report));end
assert(sum(cellfun(@fileBytes,{o.OutputFile,o.CanaryFile,o.ReportFile}))+256*1024<=8*1024^2,'BoundingDescriptor:OutputCap');
for k=1:numel(known),c.check();verify(known{k});end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
end
function [S,f]=addFine(S,q,key,j,primaryKey,owner,physical,completion,custody,label,primaryPrefix,canonicalQualified,generic,count,type)
prefix=sprintf('%s:fine%d',key,j);steps=[.0005 .00025];vars={'fine','primary_source'};role='plain-fine-wrapper';
if completion,vars{3}='original_accepted_owner';role='plain-fine-wrapper-with-accepted-owner';end
assert(isequal(sort(reshape(q.expected_whole_wrapper_variables,1,[])),sort(vars)));
[S,wrapper]=add(S,[prefix ':wrapper'],q.wrapper,'mat',role,vars,key,custody,{});
[S,raw]=add(S,[prefix ':raw'],q.raw,'mat','plain-fine-raw',{'raw'},key,custody,{});
[S,automatic]=add(S,[prefix ':automatic-preparer'],q.automatic_preparer,'mat','plain-fine-automatic-preparer',{'prepared'},key,custody,{});
[S,caller]=add(S,[prefix ':caller-preparer'],q.caller_preparer,'mat','plain-fine-caller-preparer',{'prepared'},key,custody,{});
f=struct('wrapper_key',wrapper,'raw_key',raw,'automatic_preparer_key',automatic,'caller_preparer_key',caller);
identityJoins={{wrapper,{'primary_source'},primaryKey},{wrapper,{'fine','source_identity'},primaryKey}, ...
 {wrapper,{'fine','raw_replay_source'},raw},{wrapper,{'fine','prepared_source'},automatic}, ...
 {raw,{'raw','source_identity'},primaryKey},{automatic,{'prepared','source_identity'},primaryKey}, ...
 {caller,{'prepared','primary_source'},primaryKey}};
if completion,identityJoins{end+1}={wrapper,{'original_accepted_owner'},physical.owner_key};end
for k=1:numel(identityJoins),v=identityJoins{k};S=join(S,payload(v{1},v{2}),sourceID(v{3}),'source-identity','explicit whole fine source role identity');end
callerOwnerPath={'prepared','owner','identity'};if completion,callerOwnerPath={'prepared','owner_before','identity'};end
ownerJoins={{wrapper,{'fine','map_context_identity'}},{raw,{'raw','map_context_identity'}}, ...
 {automatic,{'prepared','owner_before','identity'}},{caller,callerOwnerPath}};
for k=1:numel(ownerJoins),v=ownerJoins{k};S=join(S,payload(v{1},v{2}),payload(owner.owner_key,{'closed','run_context','identity'}),'C1-equal','actual fine replay owner');end
S=join(S,payload(wrapper,{'fine','MaxStep'}),literal(steps(j)),'C1-equal','ordered fine step');
callerStepPath={'prepared','step'};if completion,callerStepPath={'prepared','MaxStep'};end
S=join(S,payload(caller,callerStepPath),literal(steps(j)),'C1-equal','ordered caller fine step');
S=join(S,payload(wrapper,{'fine','passed'}),literal(true),'C1-equal','stored fine pass');
S=join(S,payload(wrapper,{'fine','gait','canonical_point_label'}),literal(label),'C1-equal','stored fine literal candidate label');
S=join(S,payload(wrapper,{'fine','gait','canonical_label_qualified'}),literal(canonicalQualified),'C1-equal','stored fine canonical qualification, including declared false');
if generic
 S=join(S,payload(wrapper,{'fine','gait','validated_gait_type'}),literal(type),'C1-equal','stored fine physical B family');
 S=join(S,payload(wrapper,{'fine','gait','flight_count_certain'}),literal(true),'C1-equal','stored fine certain primitive count');
 S=join(S,payload(wrapper,{'fine','gait','primitive_flight_count'}),literal(count),'C1-equal','stored fine actual primitive count');
end
for leaf={'initial_state','initial_mode','parameter'}
 name=leaf{1};native=payload(primaryKey,[primaryPrefix,{'orbit','properties',name}]);
 S=join(S,payload(wrapper,{'fine',['source_' name]}),native,'C1-equal','literal primary initial native value');
 S=join(S,payload(raw,{'raw',name}),native,'C1-equal','literal raw replay initial native value');
 S=join(S,payload(automatic,{'prepared',name}),native,'C1-equal','literal automatic preparer initial native value');
end
period=payload(primaryKey,[primaryPrefix,{'orbit','properties','period'}]);
S=join(S,payload(wrapper,{'fine','source_period'}),period,'C1-equal','nominal primary period');
S=join(S,payload(automatic,{'prepared','period'}),period,'C1-equal','nominal preparer period');
S=join(S,payload(raw,{'raw','period'}),payload(wrapper,{'fine','period'}),'C1-equal','returned raw replay period equals own wrapper');
end
function [S,keys]=methodRows(S,refs,authority,closed,authorityKey,path,archives,prefix,indexed)
if nargin<9,indexed=true;end
assert(iscell(refs));keys=cell(size(refs));
for k=1:numel(refs)
 historical=refs{k};p=path;if indexed,p=[p,{k}];end
 proof=struct('kind','recorded-method-epoch','authority_source',authority,'authority_closed',closed,'method_identity_path',{p});
 at=find(cellfun(@(v)strcmp(pathOf(v.recorded_identity),pathOf(historical))&&strcmp(v.recorded_identity.sha256,historical.sha256),archives));
 if isempty(at)
  ref=declared(S.known,historical);
 else
  assert(isscalar(at));ref=declared(S.known,archives{at}.archive_source);
  assert(strcmp(ref.sha256,historical.sha256)&&~strcmp(ref.path,pathOf(historical)));
  if isfield(historical,'bytes'),assert(ref.bytes==historical.bytes);end
  proof.kind='archived-recorded-method-epoch';proof.literal_recorded_method_identity=historical;
 end
 [S,keys{k}]=add(S,sprintf('%s-%03d',prefix,k),ref,'utf8-matlab-source','scientific-method-source',{},'',proof,{});
 S=join(S,payload(authorityKey,p),literal(historical),'C1-equal','complete literal original method identity including field shape');
end
end
function [S,key]=add(S,key,ref,format,role,vars,occurrence,custody,roots)
ref=declared(S.known,ref);at=find(cellfun(@(v)strcmp(v.source.path,ref.path),S.sources));
if ~isempty(at)
 assert(isscalar(at));old=S.sources{at};assert(same(old.source,ref)&&strcmp(old.format,format)&&strcmp(old.scientific_role,role)&&equal(old.variables,vars)&&equal(old.root_paths,roots));
 if ~isempty(occurrence),old.occurrence_keys=unique([old.occurrence_keys,{occurrence}],'stable');end
 S.sources{at}=old;key=old.key;return
end
if strcmp(format,'mat'),h=whos('-file',ref.path);assert(isequal(sort({h.name}),sort(reshape(vars,1,[]))));end
if strcmp(custody.kind,'actual-closed-manifest'),owner=readSmall(declared(S.known,custody.authority_source),'closed');assert(bound(owner,ref));end
assert(~any(cellfun(@(v)strcmp(v.key,key),S.sources)));occ={};if ~isempty(occurrence),occ={occurrence};end
S.sources{end+1,1}=struct('key',key,'source',ref,'format',format,'scientific_role',role,'variables',{vars}, ...
 'occurrence_keys',{occ},'custody',custody,'root_paths',{roots});
end
function S=join(S,left,right,operation,scope),S.joins{end+1,1}=struct('left',left,'right',right,'operation',operation,'scope',scope);end
function owner=byID(owners,identity),at=find(cellfun(@(v)strcmp(v.id,identity),owners));assert(isscalar(at));owner=owners{at};end
function out=asCells(v),if iscell(v),out=reshape(v,1,[]);else,assert(strcmp(builtin('class',v),'struct'));out=reshape(num2cell(v),1,[]);end,end
function out=pairRows(v)
if isempty(v),out=cell(0,2);return,end
assert(iscell(v)&&ismatrix(v),'BoundingDescriptor:EdgePairShape');
if size(v,2)==2&&all(cellfun(@(x)ischar(x)&&isrow(x)&&~isempty(x),v(:)))
 out=v;
else
 assert(iscolumn(v),'BoundingDescriptor:EdgePairShape');out=cell(numel(v),2);
 for k=1:numel(v)
  row=v{k};assert(iscell(row)&&ismatrix(row)&&numel(row)==2&&all(cellfun(@(x)ischar(x)&&isrow(x)&&~isempty(x),row(:))),'BoundingDescriptor:EdgePairShape');
  out(k,:)=reshape(row,1,2);
 end
end
end
function ref=declared(known,historical)
p=pathOf(historical);at=find(cellfun(@(v)strcmp(v.path,p),known));assert(isscalar(at),'BoundingDescriptor:UndeclaredRead');ref=known{at};assert(same(ref,historical));verify(ref);
end
function value=readSmall(ref,name)
verify(ref);h=whos('-file',ref.path);assert(isscalar(h)&&strcmp(h.name,name)&&strcmp(h.class,'struct')&&isequal(h.size,[1 1])&&h.bytes<=16*1024^2,'BoundingDescriptor:ReadCap');
settings=warning('query','all');[m,i]=lastwarn;guard=onCleanup(@()restore(settings,m,i));warning('on','all');lastwarn('');z=[];messages=evalc('z=load(ref.path,name);');clear guard;
assert(isempty(messages),'BoundingDescriptor:LoadMessages');value=z.(name);verify(ref);
end
function restore(settings,m,i),warning(settings);lastwarn(m,i);end
function yes=actualClosed(v)
yes=strcmp(builtin('class',v),'struct')&&isscalar(v)&&strcmp(v.schema,'BG1-BE1-36h-native-closed-invocation-v1')&& ...
 v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&v.run_context.map_unfinished==0;
end
function yes=bound(v,ref),yes=any(cellfun(@(x)same(x,ref),v.result_sources));end
function v=payload(key,path),v=struct('source_key',key,'surface','payload','path',{path});end
function v=sourceID(key),v=struct('source_key',key,'surface','source-identity','path',{{}});end
function v=nativeID(key),v=struct('source_key',key,'surface','native-orbit-id','path',{{}});end
function v=literal(value),v=struct('surface','literal','value',{value});end
function yes=available(v,keys),yes=strcmp(v.surface,'literal')||ismember(v.source_key,keys);end
function yes=same(a,b),yes=strcmp(pathOf(a),pathOf(b))&&strcmp(a.sha256,b.sha256);if isfield(a,'bytes')&&isfield(b,'bytes'),yes=yes&&a.bytes==b.bytes;end,end
function p=pathOf(v),if isfield(v,'path'),p=v.path;else,p=v.file;end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function n=fileBytes(p),d=dir(p);assert(isscalar(d)&&~d.isdir);n=d.bytes;end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=id(p),ref=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',fileBytes(p));end
function verify(v),assert(strcmp(v.path,canonical(v.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(v.path).toPath())&&fileBytes(v.path)==v.bytes&&strcmp(RoundSHA256_v3(v.path),v.sha256),'BoundingDescriptor:Changed');end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[p,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(p{k},p{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
function [selected,decision]=selectStoredBoundingQualification(result,profile)
% Explicit selected source fields; never synthesize a literal accepted flag.
assert(strcmp(builtin('class',result),'struct')&&isscalar(result));
assert(ischar(profile)&&isrow(profile));
completion=strcmp(profile,'accepted-bounding-PAL-return-two-fine-completion-v1');
generic=strcmp(profile,'generic-qualified-bounding-PAL-v1');
assert(completion||generic||strcmp(profile,'ordinary-qualified-bounding-PAL-v1'),'StoredBoundingQualification:Profile','Unknown stored qualification profile.');
if completion
 assert(isfield(result,'schema')&&strcmp(result.schema,profile),'StoredBoundingQualification:Schema');
else
 assert(isfield(result,'accepted'),'StoredBoundingQualification:OrdinaryAcceptanceMissing');
end
required={'qualified','native_id','native_label','primary_canonical_label_qualified','actual_energy', ...
 'period','plot_amplitude_A','apex_velocity','mean_signed_velocity','primary_source','fine_sources','fine_native_labels', ...
 'engine_point_index','ordinary_adjacent_edge_qualified'};
assert(all(isfield(result,required))&&isfield(result,'phase_match')&& ...
 strcmp(builtin('class',result.phase_match),'struct')&&isscalar(result.phase_match)&&isfield(result.phase_match,'resolved'));
selected=struct();
% Retain the original schema only when it actually exists.
if isfield(result,'schema'),selected.schema=result.schema;end
if isfield(result,'accepted'),selected.accepted=result.accepted;end
for at=1:numel(required),name=required{at};selected.(name)=result.(name);end
selected.phase_match_resolved=result.phase_match.resolved;
optional={'primary_primitive_flight_count','fine_primitive_flight_counts','fine_canonical_label_qualified', ...
 'fresh_base_requalification_only','source_to_base_edge_inferred','target_label_credit', ...
 'physical_global_endpoint_established','admitted_chart_recovery_required','validated_gait_type','B_family_credit','primary_codec'};
for at=1:numel(optional),name=optional{at};if isfield(result,name),selected.(name)=result.(name);end,end
if completion
 flags={'original_nine_gate_admission_preserved','new_periodic_solution_admission_performed', ...
  'PSS_or_Root_recorrection_performed','original_owner_or_pending_pointer_modified'};
 assert(all(isfield(result,flags)));
 for at=1:numel(flags),selected.(flags{at})=result.(flags{at});end
 % These are literal authority locators, not a newly inferred incoming edge.
 for name={'accepted_owner','parent_primary','parent_result'}
  assert(isfield(result,name{1}));selected.(name{1})=result.(name{1});
 end
end
accepted=storedBoundingAccepted(result);
assert(accepted&&isequal(result.qualified,true)&&isequal(result.phase_match.resolved,true), ...
 'StoredBoundingQualification:Unqualified','Stored acceptance, source-time qualification and resolved phase are required.');
% The same predicate is used by ExportScientificCollectionCarrier_v3.
assert(storedBoundingAccepted(selected));
if generic
 requiredGeneric={'validated_gait_type','B_family_credit','primary_codec','target_label_credit', ...
  'primary_primitive_flight_count','fine_primitive_flight_counts','fine_canonical_label_qualified'};
 assert(all(isfield(result,requiredGeneric))&&strcmp(result.primary_codec,'literal-returned-PSS-envelope-v1')&& ...
  strcmp(result.validated_gait_type,'B')&&isequal(result.B_family_credit,true)&& ...
  islogical(result.primary_canonical_label_qualified)&&isscalar(result.primary_canonical_label_qualified)&& ...
  islogical(result.fine_canonical_label_qualified)&&numel(result.fine_canonical_label_qualified)==2&& ...
  islogical(result.target_label_credit)&&isscalar(result.target_label_credit)&& ...
  ismember(result.primary_primitive_flight_count,[1 2])&&numel(result.fine_primitive_flight_counts)==2&& ...
  all(result.fine_primitive_flight_counts==result.primary_primitive_flight_count), ...
  'StoredBoundingQualification:GenericB','Require literal physical B qualification, actual counts and canonical-credit fields.');
 if result.target_label_credit
  assert(result.primary_primitive_flight_count==1&&result.primary_canonical_label_qualified&& ...
   all(result.fine_canonical_label_qualified)&&all(cellfun(@(v)strcmp(v,result.native_label),result.fine_native_labels)), ...
   'StoredBoundingQualification:TargetCredit','A false or changed canonical candidate cannot acquire target credit.');
 end
end
ProjectPointQualificationFacts_v3(selected,'selected_original_stored_bounding_qualification');
C1ScientificDigest_v3(selected);
decision=struct('profile',profile,'accepted',accepted,'original_accepted_field_present',isfield(result,'accepted'), ...
 'literal_original_schema_present',isfield(result,'schema'),'literal_selected_fields_are_source_time_values',true, ...
 'flattened_phase_value_source_path',{{'phase_match','resolved'}}, ...
 'literal_accepted_field_synthesized',false,'whole_original_result_coverage_claimed',false, ...
 'new_periodic_solution_admission_or_qualification_performed',false,'original_payload_modified',false);
end
function yes=storedBoundingAccepted(v)
if isfield(v,'accepted'),yes=isequal(v.accepted,true);return,end
expected={'original_nine_gate_admission_preserved','new_periodic_solution_admission_performed', ...
 'PSS_or_Root_recorrection_performed','original_owner_or_pending_pointer_modified'};
yes=isfield(v,'schema')&&strcmp(v.schema,'accepted-bounding-PAL-return-two-fine-completion-v1')&& ...
 all(isfield(v,expected))&&isequal(v.original_nine_gate_admission_preserved,true)&& ...
 isequal(v.new_periodic_solution_admission_performed,false)&&isequal(v.PSS_or_Root_recorrection_performed,false)&& ...
 isequal(v.original_owner_or_pending_pointer_modified,false);
end
