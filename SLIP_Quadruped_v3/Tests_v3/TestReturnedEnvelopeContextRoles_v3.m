function audit=TestReturnedEnvelopeContextRoles_v3(o)
% Metadata-only controls for fourteen finite literal context locations.
required={'RunContext';'TypeSource';'TypeClosed';'CallerSource';'OutputFolder';'SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required))&&~isfolder(o.OutputFolder));
c=o.RunContext;c.check();epoch=ScientificSourceCollection_v3(struct('Action','methods'));
refs=uniqueRefs([epoch.sources,{id(which(mfilename)),o.TypeSource,o.TypeClosed,o.CallerSource}]);
assert(equal(uniqueRefs(o.SourceFiles),refs));guard(refs,c);
assert(strcmp(o.TypeSource.sha256,'f547338f0cd666d1105099c3b95337e83fc047aecf3dccc1ccf26de91e9da33d')&& ...
 strcmp(o.TypeClosed.sha256,'59382255b8f3fa99a9847328ab8e1e912a125035c4f38bd4fb0535ec61876e69'));
facts=small(o.TypeSource,'audit');owner=small(o.TypeClosed,'closed');
assert(owner.result_manifest_complete&&owner.helper_source_unchanged&&owner.shared_core_epoch_unchanged&& ...
 isempty(fieldnames(owner.failure))&&owner.run_context.map_attempts==0&&owner.run_context.map_unfinished==0&& ...
 strcmp(owner.run_context.identity,facts.run_context.identity)&& ...
 any(cellfun(@(v)same(v,o.TypeSource),owner.result_sources))&& ...
 ~facts.all_sources_warning_free_and_complete&&facts.total_visited_input_nodes==2000000);
registry=RecordedMapContextRoleRegistry_v3();prefixes=registry.context_prefixes;
assert(strcmp(registry.schema,'fourteen-exact-recorded-map-context-roles-v1')&&numel(prefixes)==14&& ...
 numel(unique(prefixes))==14&&registry.all_indices_are_literal&&~registry.unobserved_indices_or_context_roles_supported);
% Row one was fully traversed. Every new path/class must be observed there;
% no completeness or scientific coverage is inferred for the other sources.
observed=facts.rows{1};assert(observed.complete_plain_container_surface_walk);
for role=5:14
 for member=1:3
  expected=[prefixes{role} '.' registry.members{member}.field];
  at=find(cellfun(@(v)strcmp(v.path,expected),observed.opaque_rows));assert(isscalar(at));
  witness=observed.opaque_rows{at};assert(strcmp(witness.class,registry.members{member}.class)&&isequal(witness.shape,[1 1]));
 end
end
schema=QuadrupedSchema_v3();parts=struct('ContinuousDynamicsComponent',ContinuousDynamics_v3(schema,struct( ...
 'GeometryTolerance',3e-10,'AdmissibilityTolerance',4e-8, ...
 'AdmissibilityOptions',struct('MinimumLegLength',2e-8,'CheckFrontHipClearance',false))), ...
 'ResetMapComponent',ResetMap_v3(schema,struct('SingularityTolerance',7e-11)));
groups={{Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3()}, ...
 {Quadrupedal_Dynamics_v3(parts),PoincareSection_v3.apex(4,struct('Name','returned-control-apex4', ...
 'ValueTolerance',3e-9,'DerivativeTolerance',4e-10,'MaxProjectionIterations',17)), ...
 HybridSimulator_v3(struct('RelTol',3e-10,'AbsTol',4e-12,'MaxStep',.002))}};
limits=struct('maximum_nodes',2000000,'maximum_depth',128);cases=cell(2,14);negative=cell(0,1);
for group=1:2
 for role=1:14
  cases{group,role}=exercise(groups{group},prefixes{role},limits,c);
 end
end
nondefault=cases{2,5}.descriptors;
model=nondefault{1}.complete_loaded_property_snapshot.complete_loaded_serialized_properties;
assert(model.ContinuousDynamicsComponent.complete_loaded_serialized_properties.GeometryTolerance==3e-10&& ...
 model.ResetMapComponent.complete_loaded_serialized_properties.SingularityTolerance==7e-11);
assert(strcmp(nondefault{2}.literal_loaded_serialized_fields.Name,'returned-control-apex4')&& ...
 nondefault{2}.literal_loaded_serialized_fields.ValueTolerance==3e-9&& ...
 nondefault{3}.literal_loaded_serialized_options.MaxStep==.002);
for role=5:14
 bad=regexprep(prefixes{role},'context\(1\)$','context(2)');
 negative{end+1}=refuse(@()ProjectRecordedQuadrupedModel_v3(groups{1}{1},[bad '.system'],c,limits),'RecordedModel:Role');
 negative{end+1}=refuse(@()ProjectRecordedMapCollaborator_v3(groups{1}{2},[bad '.section'],c,limits),'RecordedCollaborator:Role');
 negative{end+1}=refuse(@()ProjectRecordedMapCollaborator_v3(groups{1}{3},[bad '.simulator'],c,limits),'RecordedCollaborator:Role');
end
negative{end+1}=refuse(@()ProjectRecordedQuadrupedModel_v3(groups{1}{1}, ...
 'payload(1).returned(1).unobserved(1).context(1).system',c,limits),'RecordedModel:Role');
negative{end+1}=refuse(@()ProjectRecordedMapCollaborator_v3(groups{1}{2}, ...
 'payload(1).returned(1).unobserved(1).context(1).section',c,limits),'RecordedCollaborator:Role');
negative{end+1}=refuse(@()ProjectRecordedMapCollaborator_v3(groups{1}{3}, ...
 'payload(1).returned(1).unobserved(1).context(1).simulator',c,limits),'RecordedCollaborator:Role');
audit=struct('schema','fourteen-literal-context-metadata-projection-controls-v1','passed',true, ...
 'positive_case_count',numel(cases),'projected_object_count',3*numel(cases),'negative_count',numel(negative), ...
 'cases',{cases},'negative_controls',{negative},'literal_registry',registry,'type_source',o.TypeSource, ...
 'type_closed',o.TypeClosed,'all25_type_census_completed',false,'raw_scientific_coverage_claimed',false, ...
 'new_maps',0,'new_ODE',0,'source_files',{refs},'run_context',c.snapshot());
mkdir(o.OutputFolder);file=fullfile(o.OutputFolder,'controls.mat');save(file,'audit','-v7');
for pass=1:2,copy=small(id(file),'audit',32*1024^2);assert(equal(copy,audit));end
assert(id(file).bytes+256*1024<=8*1024^2,'ReturnedRoles:MetadataCap','Keep the controls and future closure within eight MiB.');
guard(refs,c);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('RETURNED_CONTEXT_ROLES_GREEN positive28 objects84 RED33 noPhysics1 noRawCoverage1\n');
end
function row=exercise(objects,prefix,limits,c)
descriptors=cell(1,3);proofs=cell(1,3);
[descriptors{1},proofs{1}]=ProjectRecordedQuadrupedModel_v3(objects{1},[prefix '.system'],c,limits);
for member=2:3
 suffix='.section';if member==3,suffix='.simulator';end
 [descriptors{member},proofs{member}]=ProjectRecordedMapCollaborator_v3(objects{member},[prefix suffix],c,limits);
end
context=struct('system',objects{1},'section',objects{2},'simulator',objects{3});
tokens=regexp(prefix,'\.','split');assert(strcmp(tokens{1},'payload(1)'));
payload=context;
for field=numel(tokens):-1:2
 token=regexp(tokens{field},'^([A-Za-z][A-Za-z0-9_]*)\(1\)$','tokens','once');assert(numel(token)==1);
 next=struct();next.(token{1})=payload;payload=next;
end
[plain,census]=ProjectNativeScientificPayload_v3(payload,c);actual=plain;
for field=2:numel(tokens),token=regexp(tokens{field},'^([A-Za-z][A-Za-z0-9_]*)\(1\)$','tokens','once');actual=actual.(token{1});end
assert(equal(actual.system,descriptors{1})&&equal(actual.section,descriptors{2})&&equal(actual.simulator,descriptors{3})&& ...
 isempty(census.omissions)&&numel(census.object_descriptors)==3&& ...
 census.nodes==numel(tokens)+sum(cellfun(@(v)v.source_input_node_count,proofs)), ...
 'ReturnedRoles:NodeCharge','Charge each literal wrapper and original metadata input node once.');
row=struct('prefix',prefix,'descriptors',{descriptors},'direct_input_node_counts',cellfun(@(v)v.source_input_node_count,proofs), ...
 'public_projection_C1',C1ScientificDigest_v3(plain),'public_node_count',census.nodes,'whole_descriptors_equal',true);
end
function cause=refuse(fn,expected)
cause=struct();try,fn();catch err,cause=struct('identifier',err.identifier,'message',err.message);end
assert(isfield(cause,'identifier')&&strcmp(cause.identifier,expected),'ReturnedRoles:Control','The exact unobserved role must refuse.');
end
function value=small(ref,name,cap)
if nargin<3,cap=16*1024^2;end
assert(ismember(cap,[16 32]*1024^2));
verify(ref);h=whos('-file',ref.path);assert(isscalar(h)&&strcmp(h.name,name)&&strcmp(h.class,'struct')&&isequal(h.size,[1 1])&&h.bytes<=cap);
z=load(ref.path,name);value=z.(name);verify(ref);
end
function guard(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function verify(ref),assert(isequal(id(ref.path),ref));end
function yes=same(a,b),yes=strcmp(a.path,b.path)&&strcmp(a.sha256,b.sha256)&&a.bytes==b.bytes;end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function ref=id(file),d=dir(file);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for at=1:numel(order),k=order(at);if ~isempty(out)&&strcmp(out{end}.path,refs{k}.path),assert(isequal(out{end},refs{k}));else,out{end+1}=refs{k};end,end;end
