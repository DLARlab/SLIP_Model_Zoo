function output=ScientificSourceCollection_v3(o)
%SCIENTIFICSOURCECOLLECTION_V3 Collect and independently audit declared science.
% Actions collect/audit require separate native invocations. The methods action
% reads only current implementation identities for explicit lease registration.
assert(isstruct(o)&&isscalar(o)&&isfield(o,'Action'));
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);
methods=methodSources();
if strcmp(o.Action,'methods')
    output=struct('schema','scientific-source-collection-current-methods-v1', ...
        'sources',{methods},'scientific_payloads_read',0,'new_maps',0,'new_ODE',0);
    return
end
assert(ismember(o.Action,{'collect','audit'}),'ScientificCollection:Action','Use collect, audit or metadata-only methods.');
c=o.RunContext;assert(isa(c,'NumericalRunContext_v3'));c.check();
[descriptor,authority,inputs]=readDescriptor(o,methods,r,c);
if strcmp(o.Action,'collect')
    output=collect(o,descriptor,authority,inputs,methods,r,c);
else
    output=audit(o,descriptor,authority,inputs,methods,r,c);
end
end

function publication=collect(o,d,authority,inputs,methods,r,c)
assert(~isfolder(o.OutputFolder)&&startsWith(canonical(o.OutputFolder),[r filesep]));
controls=projectionControls(c);mkdir(o.OutputFolder);rows=cell(size(d.sources));
for k=1:numel(d.sources)
    c.check();request=d.sources{k};[raw,custody,originalNames]=readSource(request,c);
    if strcmp(request.format,'mat')
        [selected,projection]=projectPayload(raw,request.root_paths,c);
    else
        selected=raw;projection=struct('scope','exact UTF8 MATLAB code only', ...
            'scientific_MAT_census_claimed',false,'owner_dispositions',{{}},'journal_dispositions',{{}});
    end
    rows{k}=struct('key',request.key,'source',request.source, ...
        'scientific_role',request.scientific_role,'format',request.format, ...
        'occurrence_keys',{request.occurrence_keys},'original_variable_names',{originalNames}, ...
        'custody',custody,'selected_payload',selected,'projection',projection, ...
        'computed_native_orbit_id',sourceNativeID(raw,request), ...
        'complete_selected_payload_digest',C1ScientificDigest_v3(selected));
    progress=struct('schema','scientific-source-collection-progress-v1', ...
        'descriptor_source',o.DescriptorSource,'completed_source_count',k, ...
        'completed_keys',{cellfun(@(v)v.key,rows(1:k),'UniformOutput',false)}, ...
        'all_raw_HOLD',true,'scientific_completion_inferred',false,'run_context',c.snapshot());
    save(fullfile(o.OutputFolder,'progress.mat'),'progress','-v7');
    fprintf('SCIENTIFIC_COLLECTION_SOURCE %d/%d %s maps0ODE0\n',k,numel(rows),request.key);
    clear raw selected projection;
end
collectionJoins=checkDeclaredJoins(d,rows);
texts=cellfun(@(v)struct('source',v,'literal_UTF8_source',readCode(v)),methods,'UniformOutput',false);
capsule=struct('schema','declared-whole-source-scientific-collection-v1', ...
    'descriptor_source',o.DescriptorSource,'literal_descriptor',d, ...
    'descriptor_actual_authority',authority,'sources',{rows}, ...
    'occurrences',{d.occurrences},'relations',{d.relations}, ...
    'method_sources',{methods},'literal_method_sources',{texts}, ...
    'exercised_projection_controls',controls, ...
    'collection_declared_join_checks',{collectionJoins}, ...
    'loss_policy',d.loss_policy,'native_carrier_created',false, ...
    'source_retirement_authorized',false,'requires_independent_source_audit',true, ...
    'new_admission_edge_endpoint_or_historical_family_claimed',false, ...
    'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
file=fullfile(o.OutputFolder,'scientific_core.mat');save(file,'capsule','-v7');
expected=C1ScientificDigest_v3(capsule);
for readIndex=1:2
    c.check();loaded=load(file,'capsule');assert(isequaln(loaded.capsule,capsule));
    assert(strcmp(C1ScientificDigest_v3(loaded.capsule),expected));
    for k=1:numel(rows)
        assert(strcmp(C1ScientificDigest_v3(loaded.capsule.sources{k}.selected_payload), ...
            rows{k}.complete_selected_payload_digest));
    end
end
guardAll(inputs,c);guardAll(methods,c);ref=identity(file);
publication=struct('schema','declared-scientific-source-collection-publication-v1', ...
    'scientific_core',ref,'descriptor_source',o.DescriptorSource, ...
    'descriptor_closed',o.DescriptorClosed,'source_count',numel(rows), ...
    'occurrence_count',numel(d.occurrences),'two_complete_capsule_readbacks_equal',true, ...
    'all_declared_source_schemas_and_custody_checked',true, ...
    'all_source_method_postguards_unchanged',true, ...
    'scientific_core_bytes',ref.bytes,'scientific_core_maximum_bytes',d.limits.capsule_bytes, ...
    'size_cap_passed',ref.bytes<=d.limits.capsule_bytes, ...
    'independent_source_coverage_claimed',false,'native_carrier_created',false, ...
    'source_retirement_authorized',false,'methods',{methods}, ...
    'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
save(fullfile(o.OutputFolder,'publication.mat'),'publication','-v7');
assert(publication.size_cap_passed,'ScientificCollection:StorageCap', ...
    'Keep the complete candidate and all raw HOLD; no automatic loss or allocation change.');
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('SCIENTIFIC_COLLECTION_GREEN sources%d occurrences%d bytes%d rawHOLD1 maps0ODE0\n',numel(rows),numel(d.occurrences),ref.bytes);
end

function result=audit(o,d,authority,inputs,methods,r,c)
assert(~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile))&&startsWith(canonical(o.OutputFile),[r filesep]));
verify(o.CollectionSource);verify(o.CollectionClosed);
z=load(o.CollectionClosed.path,'closed');owner=z.closed;
assert(good(owner)&&bound(owner,o.CollectionSource));
metaRefs=collectionMetadataRefs(owner,o.CollectionSource);guardAll(metaRefs,c);
z=load(metaRefs{1}.path,'publication');published=z.publication;
assert(strcmp(published.schema,'declared-scientific-source-collection-publication-v1')&& ...
    same(published.scientific_core,o.CollectionSource)&&published.size_cap_passed&& ...
    published.two_complete_capsule_readbacks_equal&&published.all_source_method_postguards_unchanged);
first=load(o.CollectionSource.path,'capsule');second=load(o.CollectionSource.path,'capsule');
capsule=first.capsule;assert(equal(capsule,second.capsule)&&strcmp(capsule.schema,'declared-whole-source-scientific-collection-v1'));
completeMethodIdentities(capsule.method_sources);
assert(equal(uniqueRefs(capsule.method_sources),uniqueRefs(methods)), ...
    'ScientificCollection:MethodEpoch','Collection and independent audit require the same complete exact method epoch.');
assert(same(capsule.descriptor_source,o.DescriptorSource)&&equal(capsule.literal_descriptor,d)&& ...
    strcmp(capsule.run_context.identity,owner.run_context.identity)&& ...
    numel(capsule.sources)==numel(d.sources)&&strcmp(capsule.loss_policy,d.loss_policy)&& ...
    ~capsule.source_retirement_authorized);
moduleAt=find(cellfun(@(v)endsWith(v.path,[filesep 'ScientificSourceCollection_v3.m']),capsule.method_sources));
assert(isscalar(moduleAt)&&historyMatches(owner.helper_source,capsule.method_sources{moduleAt}));
checks=cell(size(d.sources));visited=0;currentRows=cell(size(d.sources));
for k=1:numel(d.sources)
    c.check();request=d.sources{k};kept=capsule.sources{k};
    assert(strcmp(request.key,kept.key)&&same(request.source,kept.source)&& ...
        strcmp(request.scientific_role,kept.scientific_role)&&strcmp(request.format,kept.format));
    [raw,custody,names]=readSource(request,c);assert(equal(custody,kept.custody)&&isequal(names,kept.original_variable_names));
    freshID=sourceNativeID(raw,request);assert(strcmp(freshID,kept.computed_native_orbit_id));
    currentRows{k}=kept;currentRows{k}.computed_native_orbit_id=freshID;
    if strcmp(request.format,'mat')
        [plain,census]=ProjectNativeScientificPayload_v3(raw,c);
        comparison=comparePayload(plain,kept.selected_payload,kept.projection,request.root_paths,c);
        assert(equal(census,kept.projection.native_census));visited=visited+comparison.visited_nodes;
    else
        assert(equal(raw,kept.selected_payload));comparison=struct('exact_UTF8_source_equal',true,'scientific_MAT_coverage_claimed',false);
    end
    assert(strcmp(C1ScientificDigest_v3(kept.selected_payload),kept.complete_selected_payload_digest));
    checks{k}=struct('key',request.key,'source',request.source,'custody',custody,'independent_comparison',comparison);
    fprintf('SCIENTIFIC_COLLECTION_INDEPENDENT %d/%d %s\n',k,numel(checks),request.key);
    clear raw plain census comparison;
end
joinChecks=checkDeclaredJoins(d,currentRows);
guardAll(inputs,c);guardAll(methods,c);verify(o.CollectionSource);verify(o.CollectionClosed);
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
result=struct('schema','independent-declared-whole-source-scientific-coverage-v1', ...
    'descriptor_source',o.DescriptorSource,'descriptor_actual_authority',authority, ...
    'collection_source',o.CollectionSource,'literal_actual_collection_closed',owner, ...
    'source_checks',{checks},'source_count',numel(checks),'visited_comparison_nodes',visited, ...
    'all_declared_complete_source_payloads_covered',true, ...
    'independent_declared_cross_source_join_checks',{joinChecks}, ...
    'declared_cross_source_identity_step_and_value_joins_independently_checked',true, ...
    'cross_source_join_scope','Only descriptor.declared_joins are independently checked; compiler-only interpretation and undeclared scientific relationships are not recertified.', ...
    'own_report_and_raw_root_captures_compared_separately',true, ...
    'only_independently_witnessed_native_owner_and_journal_losses_accepted',true, ...
    'all_sources_and_current_methods_postguarded',true, ...
    'collection_metadata_sources',{metaRefs}, ...
    'aggregate_metadata_limit_bytes',d.limits.audit_bytes,'future_own_native_closure_reserved_bytes',65536, ...
    'actual_own_closure_budget_check_required_before_retirement',true, ...
    'retirement_roster_or_consumer_release_authorized',false,'methods',{methods}, ...
    'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
save(o.OutputFile,'result','-v7');for k=1:2,z=load(o.OutputFile,'result');assert(equal(z.result,result));end
q=dir(o.OutputFile);metadataBytes=q.bytes+o.DescriptorSource.bytes+o.DescriptorClosed.bytes+o.CollectionClosed.bytes+sum(cellfun(@(v)v.bytes,metaRefs));
assert(metadataBytes+65536<=d.limits.audit_bytes,'ScientificCollection:AuditCap', ...
    'Keep complete QA and raw HOLD. The aggregate metadata cap includes a declared64KiB reserve for this still-future native closure.');
guardAll(metaRefs,c);verify(o.CollectionSource);verify(o.CollectionClosed);
fprintf('SCIENTIFIC_COLLECTION_INDEPENDENT_GREEN sources%d nodes%d rawHOLD1 maps0ODE0\n',numel(checks),visited);
end

function [d,authority,inputs]=readDescriptor(o,methods,r,c)
verify(o.DescriptorSource);verify(o.DescriptorClosed);z=load(o.DescriptorSource.path);
assert(isequal(fieldnames(z),{'descriptor'}));d=z.descriptor;z=load(o.DescriptorClosed.path,'closed');closed=z.closed;
assert(good(closed)&&bound(closed,o.DescriptorSource)&&isstruct(d)&&isscalar(d)&& ...
    strcmp(d.schema,'scientific-source-collection-descriptor-v1')&& ...
    strcmp(d.loss_policy,'native-dense-checked-owner-maps-root-journal-v1'));
assert(iscell(d.sources)&&~isempty(d.sources)&&iscell(d.occurrences)&&iscell(d.relations));
assert(isfield(d,'declared_joins')&&iscell(d.declared_joins),'ScientificCollection:JoinDeclaration', ...
    'Declare cross-source joins explicitly; an empty list does not claim independent occurrence interpretation.');
assert(isempty(d.occurrences)||~isempty(d.declared_joins),'ScientificCollection:JoinDeclaration', ...
    'A nonempty occurrence declaration requires explicit independently checkable joins.');
assert(isstruct(d.limits)&&isscalar(d.limits));
for key={'capsule_bytes','carrier_bytes','audit_bytes'}
    v=d.limits.(key{1});assert(isnumeric(v)&&isscalar(v)&&isfinite(v)&&v>0&&v==fix(v));
end
verify(d.contract_source);keys=cell(1,numel(d.sources));paths=keys;
inputs={o.DescriptorSource,o.DescriptorClosed,d.contract_source};
for k=1:numel(d.sources)
    row=d.sources{k};assert(isstruct(row)&&isscalar(row));keys{k}=row.key;paths{k}=row.source.path;
    assert(ischar(row.key)&&isrow(row.key)&&~isempty(row.key)&& ...
        ischar(row.scientific_role)&&~isempty(row.scientific_role)&& ...
        iscell(row.variables)&&iscell(row.occurrence_keys)&&iscell(row.root_paths)&& ...
        ismember(row.format,{'mat','utf8-matlab-source'}));
    verify(row.source);assert(startsWith(row.source.path,[r filesep]));
    if strcmp(row.format,'utf8-matlab-source'),assert(isempty(row.variables)&&isempty(row.root_paths));end
    for j=1:numel(row.root_paths)
        root=row.root_paths{j};
        if strcmp(row.scientific_role,'literal-periodic-returned-envelope')
            allowed=isequal(root,{'returned','root_info'})||isequal(root,{'returned','report','solver'});
        else
            allowed=isequal(root,{'root_info'})||isequal(root,{'report','solver'});
        end
        assert(allowed,'ScientificCollection:RootScope','Unsupported role-specific root scope remains HOLD.');
    end
    validateRole(row);
    if strcmp(row.custody.kind,'observed-immutable-source')
        assert(ismember(row.scientific_role,{'periodic-point-envelope','periodic-point-envelope-with-storage'}), ...
            'ScientificCollection:ObservedRole','Observed custody is restricted to registered complete periodic-point envelopes.');
    end
    inputs{end+1}=row.source;
    for field={'authority_source','authority_closed'}
        if isfield(row.custody,field{1}),inputs{end+1}=row.custody.(field{1});end
    end
end
assert(numel(unique(keys))==numel(keys)&&numel(unique(paths))==numel(paths));
for k=1:numel(d.declared_joins)
    join=d.declared_joins{k};assert(ismember(join.operation,{'source-identity','C1-equal'}));
    for side={'left','right'}
        v=join.(side{1});assert(ismember(v.surface,{'payload','source-identity','native-orbit-id','literal'}));
        if strcmp(v.surface,'literal'),assert(isfield(v,'value'));
        else,assert(ismember(v.source_key,keys)&&iscell(v.path));end
    end
end
occurrenceKeys=cellfun(@(v)v.key,d.occurrences,'UniformOutput',false);assert(numel(unique(occurrenceKeys))==numel(occurrenceKeys));
for k=1:numel(d.sources),assert(all(ismember(d.sources{k}.occurrence_keys,occurrenceKeys)));end
for k=1:numel(d.occurrences)
    row=d.occurrences{k};needed={row.primary_key,row.result_key,row.owner_key};
    if ~isempty(row.primary_preparer_key),needed{end+1}=row.primary_preparer_key;end
    assert(iscell(row.fine_roles));for j=1:numel(row.fine_roles)
        fine=row.fine_roles{j};needed=[needed,{fine.wrapper_key,fine.raw_key,fine.automatic_preparer_key,fine.caller_preparer_key}];
    end
    assert(all(ismember(needed,keys)),'ScientificCollection:OccurrenceJoin','A declared occurrence has a missing source role.');
end
if isfield(d,'external_authorities')
    assert(iscell(d.external_authorities));durable=canonical(fullfile(r,'Research_v3','PKBounding','Core_Audits'));
    for k=1:numel(d.external_authorities)
        row=d.external_authorities{k};assert(~row.payload_coverage_claimed&&startsWith(row.source.path,[durable filesep]));
        inputs{end+1}=row.source;
    end
end
externalPaths={};if isfield(d,'external_authorities'),externalPaths=cellfun(@(v)v.source.path,d.external_authorities,'UniformOutput',false);externalPaths=reshape(externalPaths,1,[]);end
for k=1:numel(d.sources)
    proof=d.sources{k}.custody;
    for field={'authority_source','authority_closed'}
        if ~isfield(proof,field{1}),continue,end
        ref=proof.(field{1});allowed=paths;
        if strcmp(proof.kind,'retained-closed-manifest')&&strcmp(field{1},'authority_source'),allowed=[allowed,externalPaths];end
        assert(ismember(ref.path,allowed),'ScientificCollection:AuthorityRole', ...
            'Every whole authority is a declared source role; retained journal keepers require explicit durable external authority.');
    end
end
assert(isfield(closed,'helper_source'));inputs{end+1}=closed.helper_source;
authority=struct('literal_actual_descriptor_closed',closed,'builder_source',closed.helper_source, ...
    'literal_builder_source_text',readCode(closed.helper_source));
inputs=uniqueRefs([inputs,methods(:).']);
completeMethodIdentities(o.MethodSources);
assert(equal(uniqueRefs(o.MethodSources),uniqueRefs(methods)),'ScientificCollection:Methods','Register the exact current implementation methods.');
registered=uniqueRefs(o.SourceFiles);expected=inputs;
if strcmp(o.Action,'audit')
    verify(o.CollectionClosed);z=load(o.CollectionClosed.path,'closed');extras=collectionMetadataRefs(z.closed,o.CollectionSource);
    expected=uniqueRefs([expected,{o.CollectionSource,o.CollectionClosed},extras]);
end
assert(equal(registered,expected),'ScientificCollection:InputRegistration','Register every exact physical source/authority/method read and no undisclosed input.');
guardAll(inputs,c);
end

function [raw,custody,names]=readSource(row,c)
c.check();verify(row.source);
if strcmp(row.format,'mat')
    header=whos('-file',row.source.path);
    assert(isequal(sort({header.name}),sort(reshape(row.variables,1,[]))), ...
        'ScientificCollection:VariableSchema','Unknown or extra variables remain HOLD before payload loading.');
    if strcmp(row.custody.kind,'observed-immutable-source')
        [raw,loadMessages]=loadObservedMAT(row.source.path);
    else
        raw=load(row.source.path);
    end
    names=fieldnames(raw);
    wholeVariables(raw,row.variables);
    if strcmp(row.scientific_role,'literal-periodic-returned-envelope'),validateReturnedEnvelope(raw);end
else
    raw=struct('literal_UTF8_MATLAB_source',readCode(row.source),'original_byte_count',row.source.bytes, ...
        'UTF8_roundtrip_byte_equal',true,'scientific_MAT_payload_coverage_claimed',false);names={};
end
p=row.custody;custody=struct('kind',p.kind,'source',row.source,'file_producer_claimed',false);
switch p.kind
    case 'observed-immutable-source'
        verify(p.authority_source);verify(p.authority_closed);
        observed=load(p.authority_source.path,'audit');z=load(p.authority_closed.path,'closed');v=z.closed;
        assert(good(v)&&v.run_context.map_completed==0&&bound(v,p.authority_source)&& ...
            isequal(fieldnames(observed),{'audit'})&& ...
            strcmp(observed.audit.schema,'observed-known-periodic-point-source-layouts-v1')&& ...
            strcmp(observed.audit.run_context.identity,v.run_context.identity), ...
            'ScientificCollection:ObservedAuthority','A complete actual zero-map observer authority is required.');
        evidence=atPath(observed,p.observation_path);
        validateObservedEvidence(evidence,row,header,loadMessages);
        custody.authority_source=p.authority_source;custody.authority_closed=p.authority_closed;
        custody.actual_observer=closedHeader(v);custody.literal_source_observation=evidence;
        custody.literal_current_load_messages=loadMessages;
        custody.observed_load_warning_policy='All warnings enabled only during load; complete prior configuration and lastwarn restored on every exit.';
        custody.original_producer_status='unverified-not-inferred';
        custody.original_method_execution_or_ancestry_inferred=false;
        custody.file_producer_claimed=false;
    case 'actual-closed-manifest'
        verify(p.authority_source);z=load(p.authority_source.path,'closed');v=z.closed;
        assert(actualClosed(v)&&bound(v,row.source));custody.authority_source=p.authority_source;
        custody.actual_producer=closedHeader(v);custody.literal_bound_source=matchedResult(v,row.source);custody.file_producer_claimed=true;
    case 'self-closed-record'
        assert(strcmp(row.format,'mat')&&isequal(names,{'closed'})&&actualClosed(raw.closed));
        custody.actual_producer=closedHeader(raw.closed);
    case 'paired-start-record'
        assert(strcmp(row.format,'mat')&&isequal(names,{'invocation'}));verify(p.authority_source);
        z=load(p.authority_source.path,'closed');v=z.closed;validateStart(raw.invocation,v);
        custody.authority_source=p.authority_source;custody.actual_matching_owner=closedHeader(v);
        custody.historical_start_file_SHA_claimed=false;
    case 'recorded-method-epoch'
        assert(strcmp(row.format,'utf8-matlab-source'));verify(p.authority_source);verify(p.authority_closed);
        payload=load(p.authority_source.path);z=load(p.authority_closed.path,'closed');v=z.closed;
        assert(actualClosed(v));if isequal(fieldnames(payload),{'invocation'}),validateStart(payload.invocation,v);else,assert(bound(v,p.authority_source));end
        historical=atPath(payload,p.method_identity_path);assert(historyMatches(historical,row.source));
        custody.authority_source=p.authority_source;custody.authority_closed=p.authority_closed;
        custody.literal_recorded_method_identity=historical;custody.actual_authority=closedHeader(v);
    case 'archived-recorded-method-epoch'
        assert(strcmp(row.format,'utf8-matlab-source'));verify(p.authority_source);verify(p.authority_closed);
        payload=load(p.authority_source.path);z=load(p.authority_closed.path,'closed');v=z.closed;
        assert(actualClosed(v));if isequal(fieldnames(payload),{'invocation'}),validateStart(payload.invocation,v);else,assert(bound(v,p.authority_source));end
        historical=atPath(payload,p.method_identity_path);
        validateArchivedMethodIdentity(historical,p.literal_recorded_method_identity,row.source);
        custody.authority_source=p.authority_source;custody.authority_closed=p.authority_closed;
        custody.literal_recorded_method_identity=historical;custody.archive_byte_source=row.source;
        custody.historical_original_path_is_provenance_only=true;
        custody.current_original_path_verified_or_executed=false;
        custody.actual_authority=closedHeader(v);
    case 'closed-observer-source-snapshot'
        assert(strcmp(row.format,'mat'));verify(p.authority_source);verify(p.authority_closed);
        observed=load(p.authority_source.path);z=load(p.authority_closed.path,'closed');v=z.closed;
        assert(actualClosed(v)&&bound(v,p.authority_source));historical=atPath(observed,p.source_identity_path);
        assert(historyMatches(historical,row.source));
        [sourceValue,sourceCensus]=ProjectNativeScientificPayload_v3(atPath(raw,p.source_payload_path),c);
        [observedValue,observerCensus]=ProjectNativeScientificPayload_v3(atPath(observed,p.observed_payload_path),c);
        assert(equal(sourceValue,observedValue),'ScientificCollection:ObserverPayload','The actual observer does not contain the complete selected source snapshot.');
        custody.authority_source=p.authority_source;custody.authority_closed=p.authority_closed;
        custody.literal_historical_source_identity=historical;custody.actual_observer=closedHeader(v);
        custody.complete_native_snapshot_equal=true;custody.source_snapshot_census=sourceCensus;
        custody.observed_snapshot_census=observerCensus;custody.historical_bytes_recorded=isfield(historical,'bytes');
    case 'retained-closed-manifest'
        verify(p.authority_source);z=load(p.authority_source.path,'core');v=z.core;
        assert(strcmp(v.schema,'PK-native-literal-operational-journal-core-audit-v1'));
        index=p.closed_record_index;assert(isscalar(index)&&index==fix(index)&&index>=1&&index<=numel(v.records));
        saved=v.records{index};assert(strcmp(saved.variable,'closed')&& ...
            strcmp(saved.plain_digest,C1ScientificDigest_v3(saved.literal_value))&& ...
            actualClosed(saved.literal_value)&&bound(saved.literal_value,row.source));
        custody.authority_source=p.authority_source;custody.original_journal_locator=saved.original;
        custody.actual_producer=closedHeader(saved.literal_value);custody.literal_closed_digest=saved.plain_digest;
        custody.literal_bound_source=matchedResult(saved.literal_value,row.source);
        custody.file_producer_claimed=true;
    otherwise
        error('ScientificCollection:Custody','Unknown source custody kind remains HOLD.');
end
verify(row.source);
end

function value=closedHeader(v)
% Complete closed authorities are separate declared source rows, not copied
% into each source's short custody join. Original pending snapshots stay data.
value=struct('schema',v.schema,'id',v.id,'phase',v.phase, ...
    'execution_status',v.execution_status,'context_identity',v.run_context.identity, ...
    'map_attempts',v.run_context.map_attempts,'map_completed',v.run_context.map_completed, ...
    'map_unfinished',v.run_context.map_unfinished,'complete_authority_payload_is_separate',true);
end

function validateObservedEvidence(evidence,row,header,loadMessages)
assert(isstruct(evidence)&&isscalar(evidence)&&all(isfield(evidence, ...
    {'source','scientific_role','whole_variable_schema','literal_load_message_text','original_producer_verified'})), ...
    'ScientificCollection:ObservedObservation','Missing observed-source metadata remains HOLD.');
assert(all(isfield(evidence.source,{'path','sha256','bytes'}))&&same(evidence.source,row.source)&& ...
    strcmp(evidence.scientific_role,row.scientific_role)&& ...
    islogical(evidence.original_producer_verified)&&isscalar(evidence.original_producer_verified)&& ...
    ~evidence.original_producer_verified&&equal(evidence.whole_variable_schema,observedVariableSchema(header)), ...
    'ScientificCollection:ObservedObservation','Source identity, exact variable schema, role or unverified-producer status changed.');
assert(ischar(evidence.literal_load_message_text)&&isempty(evidence.literal_load_message_text)&& ...
    ischar(loadMessages)&&isempty(loadMessages), ...
    'ScientificCollection:ObservedLoadMessage','An observed or current MATLAB load message requires HOLD; it cannot be normalized away.');
for k=1:numel(header)
    value=header(k);cls=value.class;shape=value.size;
    switch value.name
        case 'orbit'
            known=(strcmp(cls,'HybridOrbit_v3')&&isequal(shape,[1 1]))|| ...
                (strcmp(cls,'double')&&prod(shape)==0);
        case {'report','record','storage'}
            known=strcmp(cls,'struct')&&isequal(shape,[1 1]);
        case 'fine'
            known=strcmp(cls,'cell');
        otherwise
            known=false;
    end
    assert(known,'ScientificCollection:ObservedSchema','An unsupported original top-variable class or shape remains HOLD.');
end
end
function values=observedVariableSchema(header)
values=cell(numel(header),1);
for k=1:numel(header)
    values{k}=struct('name',header(k).name,'class',header(k).class,'shape',header(k).size);
end
end
function [raw,messages]=loadObservedMAT(file)
settings=warning('query','all');[lastMessage,lastID]=lastwarn;
restore=onCleanup(@()restoreObservedWarnings(settings,lastMessage,lastID));
warning('on','all');lastwarn('');
messages=evalc('raw=load(file);');
clear restore;
end
function restoreObservedWarnings(settings,message,identifier)
warning(settings);lastwarn(message,identifier);
end
function value=matchedResult(v,ref)
at=find(cellfun(@(x)historyMatches(x,ref),v.result_sources));assert(~isempty(at));
value=v.result_sources{at(1)};for k=2:numel(at),assert(equal(value,v.result_sources{at(k)}));end
end

function validateStart(start,closed)
assert(actualClosed(closed)&&strcmp(start.id,closed.id)&&strcmp(start.phase,closed.phase)&& ...
    strcmp(start.context_identity,closed.run_context.identity));
assert(isfield(start,'helper_source')==isfield(closed,'helper_source'));
if isfield(start,'helper_source'),assert(historyMatches(start.helper_source,closed.helper_source));end
end

function [selected,projection]=projectPayload(raw,rootPaths,c)
% Selection implementation. The independent comparer below never calls it.
[plain,census]=ProjectNativeScientificPayload_v3(raw,c);
assert(census.all_members_traversed_without_size_filter&& ...
    strcmp(census.schema,'native-scientific-payload-explicit-trajectory-projection-v1'));
[selected,ownerLosses]=selectOwners(plain,{},c,{});
journalLosses={};rootChecks={};
for k=1:numel(rootPaths)
    path=rootPaths{k};value=atPath(selected,path);
    [value,journalLosses,rootChecks]=selectRoot(value,path,c,journalLosses,rootChecks);
    selected=setPath(selected,path,value);
end
projection=struct('schema','complete-native-owner-and-declared-root-journal-projection-v1', ...
    'native_census',census,'owner_dispositions',{ownerLosses}, ...
    'journal_dispositions',{journalLosses},'root_controls',{rootChecks}, ...
    'declared_root_paths',{rootPaths},'FD_output_classifier_and_all_other_plain_fields_retained',true, ...
    'new_maps',0,'new_ODE',0);
end

function controls=projectionControls(c)
% Exercise both selection and independent comparison before large reads.
self=identity(which(mfilename));historical=rmfield(self,'bytes');
registered=uniqueRefs({historical,self});freshOnly=uniqueRefs({historical});
assert(numel(registered)==1&&same(registered{1},self)&&same(freshOnly{1},self)&&~isfield(historical,'bytes'));
expectRefusal(@()completeMethodIdentities({historical}),'ScientificCollection:MethodEpoch');
legacyCode=self;legacyCode.path=fullfile(fileparts(self.path),'synthetic-historical-code.m');
validateArchivedMethodIdentity(legacyCode,legacyCode,self);
legacyWithoutBytes=rmfield(legacyCode,'bytes');validateArchivedMethodIdentity(legacyWithoutBytes,legacyWithoutBytes,self);
assert(~isfield(legacyWithoutBytes,'bytes'));
badLiteral=legacyCode;badLiteral.path=[badLiteral.path '.different'];
expectRefusal(@()validateArchivedMethodIdentity(legacyCode,badLiteral,self),'ScientificCollection:ArchivedMethodIdentity');
badCode=self;badCode.sha256=repmat('0',1,64);
expectRefusal(@()validateArchivedMethodIdentity(legacyCode,legacyCode,badCode),'ScientificCollection:ArchivedMethodIdentity');
badCode=self;badCode.bytes=badCode.bytes+1;
expectRefusal(@()validateArchivedMethodIdentity(legacyCode,legacyCode,badCode),'ScientificCollection:ArchivedMethodIdentity');
expectRefusal(@()validateArchivedMethodIdentity(self,self,self),'ScientificCollection:ArchivedMethodIdentity');
completedFineRole=struct('scientific_role','plain-fine-wrapper-with-accepted-owner','format','mat', ...
    'variables',{{'fine','primary_source','original_accepted_owner'}},'root_paths',{{}});
validateRole(completedFineRole);badFineRole=completedFineRole;badFineRole.variables{end+1}='unknown_extra';
expectRefusal(@()validateRole(badFineRole),'ScientificCollection:RoleSchema');
badFineRole=completedFineRole;badFineRole.scientific_role='plain-fine-wrapper';
expectRefusal(@()validateRole(badFineRole),'ScientificCollection:RoleSchema');
header=struct('name',{'fine','orbit','record','report'}, ...
    'class',{'cell','double','struct','struct'},'size',{[0 0],[0 0],[1 1],[1 1]});
request=struct('source',self,'scientific_role','periodic-point-envelope');
observation=struct('source',self,'scientific_role',request.scientific_role, ...
    'whole_variable_schema',{observedVariableSchema(header)},'literal_load_message_text','', ...
    'original_producer_verified',false);
validateObservedEvidence(observation,request,header,'');
bad=observation;bad.source.bytes=bad.source.bytes+1;
expectRefusal(@()validateObservedEvidence(bad,request,header,''),'ScientificCollection:ObservedObservation');
bad=rmfield(observation,'whole_variable_schema');
expectRefusal(@()validateObservedEvidence(bad,request,header,''),'ScientificCollection:ObservedObservation');
bad=observation;bad.whole_variable_schema{2}.shape=[1 1];
expectRefusal(@()validateObservedEvidence(bad,request,header,''),'ScientificCollection:ObservedObservation');
bad=observation;bad.original_producer_verified=true;
expectRefusal(@()validateObservedEvidence(bad,request,header,''),'ScientificCollection:ObservedObservation');
bad=observation;bad.literal_load_message_text='SYNTHETIC_LOAD_MESSAGE';
expectRefusal(@()validateObservedEvidence(bad,request,header,''),'ScientificCollection:ObservedLoadMessage');
expectRefusal(@()validateObservedEvidence(observation,request,header,'SYNTHETIC_CURRENT_LOAD_MESSAGE'), ...
    'ScientificCollection:ObservedLoadMessage');
unknownHeader=header;unknownHeader(2).class='SYNTHETIC_UNKNOWN_CLASS';
bad=observation;bad.whole_variable_schema=observedVariableSchema(unknownHeader);
expectRefusal(@()validateObservedEvidence(bad,request,unknownHeader,''),'ScientificCollection:ObservedSchema');
entry=struct('ticket',1,'start_seconds',0,'end_seconds',.1,'completed',true);
pending=struct('ticket',2,'start_seconds',.2,'end_seconds',NaN,'completed',false);
owner=struct('schema','shared-native-deadline-map-journal-v1','identity','SYNTHETIC_PENDING', ...
    'map_attempts',2,'map_completed',1,'map_unfinished',1,'maps',{{entry,pending}});
row=struct('valid',true,'derivative_probe',false,'kind','accepted-iterate','residual_norm',2,'context',owner);
rows=[row,row];rows(2).residual_norm=1;
root=struct('state',1,'fullState',2,'parameter',3,'mode',false,'residual',4,'residualNorm',4, ...
    'finalJacobian',[2 3;4 5],'selectedFiniteDifferenceSteps',[.01;.02], ...
    'iterationJournal',rows,'initialGuess',6,'lastAcceptedIterate',7,'lastFiniteEvaluatedBase',8, ...
    'bestAdmissibleCandidate',9,'lastFailedProbe',10,'lastFailedEvaluation',11, ...
    'jacobianDiagnostics',struct('probes',[12 13 14],'reliability',[true false]), ...
    'output',struct('iterationDiagnostics',[15 16 17]),'orbit',struct('saved_capture',18), ...
    'periodic_solution_report',struct('captured_quantitative_value',19));
other=root;other.state=20;other.finalJacobian=other.finalJacobian+100;
raw=struct('root_info',root,'report',struct('solver',other,'classification',struct('uncertain',true,'display',[21 22])),'context',owner);
[selected,proof]=projectPayload(raw,{{'root_info'},{'report','solver'}},c);
[plain,~]=ProjectNativeScientificPayload_v3(raw,c);
comparison=comparePayload(plain,selected,proof,{{'root_info'},{'report','solver'}},c);
assert(selected.context.map_unfinished==1&&selected.root_info.state==1&&selected.report.solver.state==20&& ...
    equal(selected.root_info.jacobianDiagnostics,root.jacobianDiagnostics)&& ...
    equal(selected.root_info.output,root.output)&&equal(selected.report.classification,raw.report.classification));
partial=rmfield(root,'lastFailedProbe');partial.attempts=root;
[kept,partialProof]=projectPayload(struct('root_info',partial),{{'root_info'}},c);
[sourcePartial,~]=ProjectNativeScientificPayload_v3(struct('root_info',partial),c);
[sourcePartial,~]=normalizeOwnersForAudit(sourcePartial,{},partialProof.owner_dispositions,c);
assert(equal(kept,sourcePartial)&&isempty(partialProof.journal_dispositions));
undefinedBest=root;undefinedBest.iterationJournal(2).residual_norm=NaN;
[kept,undefinedProof]=projectPayload(struct('root_info',undefinedBest),{{'root_info'}},c);
[sourceUndefined,~]=ProjectNativeScientificPayload_v3(struct('root_info',undefinedBest),c);
[sourceUndefined,~]=normalizeOwnersForAudit(sourceUndefined,{},undefinedProof.owner_dispositions,c);
assert(equal(kept,sourceUndefined)&&isempty(undefinedProof.journal_dispositions));
bad=selected;bad.root_info.jacobianDiagnostics.probes(1)=999;
expectRefusal(@()comparePayload(plain,bad,proof,{{'root_info'},{'report','solver'}},c),'ScientificCollection:PlainValue');
badOwner=owner;badOwner.map_completed=0;
expectRefusal(@()projectPayload(struct('context',badOwner),{},c),'ScientificCollection:OwnerCounters');
badOwner=owner;badOwner.map_unfinished=0;
expectRefusal(@()projectPayload(struct('context',badOwner),{},c),'ScientificCollection:OwnerCounters');
expectRefusal(@()wholeVariables(struct('expected',1,'unknown',2),{'expected'}),'ScientificCollection:VariableSchema');
fakeRole=struct('scientific_role','unknown-unregistered-workspace','format','mat','variables',{{'payload'}},'root_paths',{{}});
expectRefusal(@()validateRole(fakeRole),'ScientificCollection:RoleSchema');
expectRefusal(@()ProjectNativeScientificPayload_v3(struct('callback',@()1),c),'PointFacts:UnknownCallback');
expectRefusal(@()ProjectNativeScientificPayload_v3(MException('Synthetic:Unsupported','metadata only'),c),'NativeFacts:UnknownClass');
returnedRole=struct('scientific_role','literal-periodic-returned-envelope','format','mat', ...
    'variables',{{'returned'}},'root_paths',{{{'returned','root_info'},{'returned','report','solver'}}});
validateRole(returnedRole);badRole=returnedRole;badRole.root_paths={{'root_info'},{'report','solver'}};
expectRefusal(@()validateRole(badRole),'ScientificCollection:RoleSchema');
badRole=returnedRole;badRole.variables{end+1}='extra';expectRefusal(@()validateRole(badRole),'ScientificCollection:RoleSchema');
syntheticOrbit=HybridOrbit_v3(struct('initial_state',zeros(14,1),'initial_mode',false(4,1), ...
    'period',1,'parameter',zeros(10,1)));
returned=struct('orbit',syntheticOrbit,'report',struct('accepted',false,'solver',other), ...
    'root_info',root,'caller_augmented_coordinates',(1:9)', ...
    'literal_returned_solver_coordinates',(11:18)','prepared_source',struct(), ...
    'owner_after_return',owner,'compaction_or_extra_qualification_performed',false);
boxed=struct('returned',returned);validateReturnedEnvelope(boxed);
solvedNine=boxed;solvedNine.returned.literal_returned_solver_coordinates=(11:19)';validateReturnedEnvelope(solvedNine);
assert(strcmp(sourceNativeID(boxed,returnedRole),OrbitContentIdentity_v3(syntheticOrbit)));
[boxedSelected,boxedProjection]=projectPayload(boxed,returnedRole.root_paths,c);
[boxedPlain,~]=ProjectNativeScientificPayload_v3(boxed,c);
boxedComparison=comparePayload(boxedPlain,boxedSelected,boxedProjection,returnedRole.root_paths,c);
assert(~boxedSelected.returned.report.accepted&&equal(boxedSelected.returned.caller_augmented_coordinates,(1:9)')&& ...
    equal(boxedSelected.returned.literal_returned_solver_coordinates,(11:18)')&& ...
    boxedSelected.returned.root_info.state==1&&boxedSelected.returned.report.solver.state==20);
badBox=boxed;badBox.returned=rmfield(badBox.returned,'prepared_source');
expectRefusal(@()validateReturnedEnvelope(badBox),'ScientificCollection:ReturnedEnvelope');
badBox=boxed;badBox.returned.extra=1;expectRefusal(@()validateReturnedEnvelope(badBox),'ScientificCollection:ReturnedEnvelope');
badBox=boxed;badBox.returned.compaction_or_extra_qualification_performed=true;
expectRefusal(@()validateReturnedEnvelope(badBox),'ScientificCollection:ReturnedEnvelope');
badBox=boxed;badBox.returned.literal_returned_solver_coordinates=1:9;
expectRefusal(@()validateReturnedEnvelope(badBox),'ScientificCollection:ReturnedEnvelope');
badSelected=boxedSelected;badSelected.returned.literal_returned_solver_coordinates(9)=999;
expectRefusal(@()comparePayload(boxedPlain,badSelected,boxedProjection,returnedRole.root_paths,c),'ScientificCollection:PlainValue');
controls=struct('complete_distinct_root_report_J_FD_output_classifier_fields_preserved',true, ...
    'archived_recorded_method_literal_path_SHA_optional_bytes_preserved',true, ...
    'wrong_archived_method_literal_SHA_bytes_or_same_original_path_refused',true, ...
    'complete_three_variable_fine_wrapper_requires_explicit_accepted_owner_role',true, ...
    'literal_returned_envelope_nested_root_native_ID_and_independent_caller9_solved8_or9_controlled',true, ...
    'returned_control_does_not_certify_new_runtime_object_paths_or_actual_payloads',true, ...
    'returned_synthetic_comparison_nodes',boxedComparison.visited_nodes, ...
    'historical_missing_bytes_register_separate_fresh_identity_without_rewriting_history',true, ...
    'missing_recorded_method_bytes_refused',true, ...
    'observed_source_identity_schema_missing_fields_producer_upgrade_and_load_messages_refused',true, ...
    'observed_source_control_is_metadata_only_no_actual_owner_or_source_production_claimed',true, ...
    'known_journal_and_pending_owner_witnesses_independently_compared',true, ...
    'partial_root_with_nested_complete_attempt_retained_entirely',true, ...
    'undefined_best_accepted_residual_root_retained_entirely',true, ...
    'changed_FD_probe_value_refused',true,'bad_owner_counter_refused',true, ...
    'extra_variable_unknown_role_callback_and_unknown_class_refused',true, ...
    'visited_synthetic_comparison_nodes',comparison.visited_nodes,'physical_maps_performed',0);
end

function expectRefusal(operation,identifier)
caught=false;
try
    operation();
catch err
    caught=strcmp(err.identifier,identifier);
end
assert(caught,'ScientificCollection:Control','A declared refusal or independent comparison control did not occur.');
end
function wholeVariables(raw,variables)
assert(isequal(sort(fieldnames(raw)),sort(variables(:))),'ScientificCollection:VariableSchema','Unknown or extra variables remain HOLD.');
end

function validateRole(row)
role=row.scientific_role;v=sort(reshape(row.variables,1,[]));roots=row.root_paths;
switch role
    case 'periodic-primary'
        a=sort({'coordinates','orbit','report','root_info','storage'});
        b=sort([a,{'prepared_source'}]);ok=strcmp(row.format,'mat')&&(isequal(v,a)||isequal(v,b))&& ...
            isequal(roots,{{'root_info'},{'report','solver'}});
    case {'periodic-point-envelope','periodic-point-envelope-with-storage'}
        a={'fine','orbit','record','report'};if strcmp(role,'periodic-point-envelope-with-storage'),a{end+1}='storage';end
        ok=strcmp(row.format,'mat')&&isequal(v,sort(a))&& ...
            (isempty(roots)||isequal(roots,{{'report','solver'}}));
    case 'literal-periodic-returned-envelope'
        ok=strcmp(row.format,'mat')&&isequal(v,{'returned'})&& ...
            isequal(roots,{{'returned','root_info'},{'returned','report','solver'}});
    case 'scientific-method-source'
        ok=strcmp(row.format,'utf8-matlab-source')&&isempty(v)&&isempty(roots);
    case 'plain-fine-wrapper-with-accepted-owner'
        ok=strcmp(row.format,'mat')&&isempty(roots)&&isequal(v,sort({'fine','primary_source','original_accepted_owner'}));
    otherwise
        roles={'closed-owner','producer-start','qualification-result','plain-fine-wrapper', ...
            'plain-fine-raw','plain-fine-automatic-preparer','plain-fine-caller-preparer', ...
            'periodic-primary-preparer','closed-phase-envelope','closed-observer-audit', ...
            'closed-seam-controller','immutable-session','constructor-control'};
        variables={{'closed'},{'invocation'},{'result'},{'fine','primary_source'}, ...
            {'raw'},{'prepared'},{'prepared'},{'prepared'},{'state'},{'audit'},{'state'},{'session'},{'control'}};
        at=find(strcmp(roles,role));ok=isscalar(at)&&strcmp(row.format,'mat')&&isempty(roots);
        if ok
            ok=isequal(v,sort(variables{at}));
            if strcmp(role,'closed-phase-envelope'),ok=ok||isequal(v,{'outcome'});end
        end
end
assert(ok,'ScientificCollection:RoleSchema','An unknown scientific role or whole-variable/root schema remains HOLD.');
end

function validateArchivedMethodIdentity(historical,literalRecorded,archive)
assert(plainRecordedCodeIdentity(historical)&&plainRecordedCodeIdentity(literalRecorded)&& ...
    equal(historical,literalRecorded)&&strcmp(historical.sha256,archive.sha256)&& ...
    ~strcmp(pathOf(historical),archive.path), ...
    'ScientificCollection:ArchivedMethodIdentity','An explicit archived byte authority must preserve the complete literal recorded identity and original path.');
if isfield(historical,'bytes')
    assert(historical.bytes==archive.bytes, ...
        'ScientificCollection:ArchivedMethodIdentity','Recorded optional bytes must equal the exact archived file bytes without filling missing historical fields.');
end
end
function yes=plainRecordedCodeIdentity(v)
yes=false;if ~strcmp(builtin('class',v),'struct')||~isscalar(v)||~isfield(v,'sha256'),return,end
fields=sort(fieldnames(v));pathField='path';if ~isfield(v,pathField),pathField='file';end
expected=sort({pathField;'sha256'});withBytes=sort([expected;{'bytes'}]);
if ~(isequal(fields,expected)||isequal(fields,withBytes))||~isfield(v,pathField),return,end
path=v.(pathField);sha=v.sha256;
if ~strcmp(builtin('class',path),'char')||~isrow(path)||isempty(path)|| ...
    ~strcmp(builtin('class',sha),'char')||~isrow(sha)||isempty(regexp(sha,'^[0-9a-f]{64}$','once')),return,end
if isfield(v,'bytes')
    b=v.bytes;cls=builtin('class',b);
    if ~ismember(cls,{'double','single','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})|| ...
        ~isscalar(b)||~isreal(b)||~isfinite(b)||b<0||b~=fix(b),return,end
end
yes=true;
end

function id=sourceNativeID(raw,request)
id='';
if strcmp(request.scientific_role,'literal-periodic-returned-envelope')
    validateReturnedEnvelope(raw);id=OrbitContentIdentity_v3(raw.returned.orbit);
elseif isstruct(raw)&&isscalar(raw)&&isfield(raw,'orbit')&&strcmp(class(raw.orbit),'HybridOrbit_v3')
    assert(isscalar(raw.orbit));id=OrbitContentIdentity_v3(raw.orbit);
end
end
function validateReturnedEnvelope(raw)
assert(strcmp(builtin('class',raw),'struct')&&isscalar(raw)&&isequal(fieldnames(raw),{'returned'}), ...
    'ScientificCollection:ReturnedEnvelope','The complete returned envelope must be the sole source variable.');
v=raw.returned;fields={'orbit';'report';'root_info';'caller_augmented_coordinates'; ...
    'literal_returned_solver_coordinates';'prepared_source';'owner_after_return';'compaction_or_extra_qualification_performed'};
assert(strcmp(builtin('class',v),'struct')&&isscalar(v)&&isequal(sort(fieldnames(v)),sort(fields)), ...
    'ScientificCollection:ReturnedEnvelope','Every literal returned field must be preserved without extras or defaults.');
assert(strcmp(builtin('class',v.orbit),'HybridOrbit_v3')&&isscalar(v.orbit)&& ...
    strcmp(builtin('class',v.report),'struct')&&isscalar(v.report)&& ...
    strcmp(builtin('class',v.root_info),'struct')&&isscalar(v.root_info)&& ...
    strcmp(builtin('class',v.prepared_source),'struct')&&isscalar(v.prepared_source)&& ...
    strcmp(builtin('class',v.owner_after_return),'struct')&&isscalar(v.owner_after_return)&& ...
    strcmp(builtin('class',v.compaction_or_extra_qualification_performed),'logical')&& ...
    isscalar(v.compaction_or_extra_qualification_performed)&&~v.compaction_or_extra_qualification_performed, ...
    'ScientificCollection:ReturnedEnvelope','Only the exact pre-compaction literal returned envelope has this role.');
for key={'caller_augmented_coordinates','literal_returned_solver_coordinates'}
    value=v.(key{1});expectedLengths=9;if strcmp(key{1},'literal_returned_solver_coordinates'),expectedLengths=[8 9];end
    assert(strcmp(builtin('class',value),'double')&&iscolumn(value)&&ismember(numel(value),expectedLengths)&& ...
        isreal(value)&&~issparse(value)&&all(isfinite(value)), ...
        'ScientificCollection:ReturnedEnvelope','Preserve caller9 and literal solved8-or9 independently; no energy, padding or state substitution.');
end
end

function checks=checkDeclaredJoins(d,rows)
checks=cell(size(d.declared_joins));
for k=1:numel(d.declared_joins)
    join=d.declared_joins{k};left=joinValue(join.left,rows);right=joinValue(join.right,rows);
    if strcmp(join.operation,'source-identity')
        assert(historyMatches(left,right),'ScientificCollection:DeclaredJoin','Declared immutable source references do not match.');
    else
        assert(equal(left,right),'ScientificCollection:DeclaredJoin','Declared complete selected values or steps do not match.');
    end
    checks{k}=struct('literal_declaration',join,'independently_checked',true,'new_admission_or_edge_inferred',false);
end
end
function value=joinValue(ref,rows)
if strcmp(ref.surface,'literal'),value=ref.value;return,end
at=find(cellfun(@(v)strcmp(v.key,ref.source_key),rows));assert(isscalar(at));row=rows{at};
switch ref.surface
    case 'payload',value=atPath(row.selected_payload,ref.path);
    case 'source-identity',assert(isempty(ref.path));value=row.source;
    case 'native-orbit-id',assert(isempty(ref.path)&&~isempty(row.computed_native_orbit_id));value=row.computed_native_orbit_id;
    otherwise,error('ScientificCollection:JoinSurface','Unknown join surface remains HOLD.');
end
end

function [out,losses]=selectOwners(value,path,c,losses)
out=value;if isnumeric(value)||islogical(value)||ischar(value)||isstring(value),return,end
c.check();
if iscell(value)
    for k=1:numel(value),[out{k},losses]=selectOwners(value{k},[path,{k}],c,losses);end
    return
end
assert(isstruct(value),'ScientificCollection:PlainPayload','A complete native projection must contain only registered plain values.');
if isOwner(value)
    checkOwner(value);out=rmfield(value,'maps');first=[];last=[];
    if ~isempty(value.maps),first=value.maps{1};last=value.maps{end};end
    losses{end+1,1}=struct('path',{path},'schema',value.schema, ...
        'complete_snapshot_except_maps',out,'tape_class',class(value.maps), ...
        'tape_shape',size(value.maps),'tape_count',numel(value.maps), ...
        'tape_digest',C1ScientificDigest_v3(value.maps),'first_entry',first,'last_entry',last, ...
        'exact_execution_prefix_restoration_claimed',false);
end
names=fieldnames(out);
for k=1:numel(out)
    base=memberPath(path,k,numel(out));
    for j=1:numel(names)
        name=names{j};[out(k).(name),losses]=selectOwners(out(k).(name),[base,{name}],c,losses);
    end
end
end

function [out,losses,controls]=selectRoot(value,path,c,losses,controls)
out=value;c.check();if ~isstruct(value),return,end
required={'finalJacobian','selectedFiniteDifferenceSteps','iterationJournal', ...
    'lastAcceptedIterate','lastFiniteEvaluatedBase','bestAdmissibleCandidate', ...
    'lastFailedProbe','lastFailedEvaluation','jacobianDiagnostics'};
critical={'state','fullState','parameter','mode','residual','residualNorm','initialGuess', ...
    'originalSeedFallback','lastAcceptedIterate','lastFiniteEvaluatedBase','bestAdmissibleCandidate', ...
    'lastFailedProbe','lastFailedEvaluation','finalJacobian','selectedFiniteDifferenceSteps', ...
    'jacobianDiagnostics','jacobianReliable','perColumnReliability','stateScale','parameterScale', ...
    'functionEvaluationCount','mapEvaluationCount','cacheHitCount','invalidEvaluationCount', ...
    'jacobianEvaluationCount','acceptedNewtonIterations','invalidTrialCount','output'};
for k=1:numel(value)
    source=value(k);here=memberPath(path,k,numel(value));
    if ~all(isfield(source,required))||~knownJournal(source.iterationJournal)
        controls{end+1,1}=struct('path',{here},'unsupported_or_partial_root_retained_entirely_literal',true, ...
            'original_selected_digest',C1ScientificDigest_v3(source),'journal_omissions',0);
        continue
    end
    rows=source.iterationJournal;[accepted,first,best,last]=journalEndpoints(rows);
    witness=struct('scientific_tape_kind','root-iteration-journal-v1','source_field','iterationJournal', ...
        'source_class',class(rows),'source_shape',size(rows),'source_count',numel(rows), ...
        'source_digest',C1ScientificDigest_v3(rows), ...
        'digest_scope','complete-native-projection-with-checked-owner-map-selection', ...
        'accepted_source_indices',accepted,'first_valid_nonprobe_accepted',first, ...
        'best_valid_nonprobe_accepted',best,'last_valid_nonprobe_accepted',last, ...
        'full_tape_retained',false,'recovery_eligibility_created',false);
    out(k).iterationJournal=witness;
    losses{end+1,1}=struct('path',{[here,{'iterationJournal'}]},'witness',witness);
    for relation={'attempts','rejectedModeDiagnostics'}
        name=relation{1};if isfield(source,name)&&isstruct(source.(name))
            [out(k).(name),losses,controls]=selectRoot(source.(name),[here,{name}],c,losses,controls);
        end
    end
    if isfield(source,'periodic_solution_report')&&isstruct(source.periodic_solution_report)&& ...
            isscalar(source.periodic_solution_report)&&isfield(source.periodic_solution_report,'solver')
        [out(k).periodic_solution_report.solver,losses,controls]=selectRoot( ...
            source.periodic_solution_report.solver,[here,{'periodic_solution_report','solver'}],c,losses,controls);
    end
    present=intersect(critical,fieldnames(source),'stable');
    for j=1:numel(present),assert(equal(source.(present{j}),out(k).(present{j})),'ScientificCollection:CriticalRoot','A controlling root, FD, output or counter field changed.');end
    controls{end+1,1}=struct('path',{here},'complete_known_root',true, ...
        'literal_preserved_critical_field_names',{present},'all_critical_values_equal',true, ...
        'FD_probe_and_output_iteration_tapes_retained',true);
end
end

function comparison=comparePayload(source,retained,projection,rootPaths,c)
% Independent field comparison: recompute source loss witnesses, not output.
assert(strcmp(projection.schema,'complete-native-owner-and-declared-root-journal-projection-v1')&& ...
    isequal(projection.declared_root_paths,rootPaths));
state=struct('visited_nodes',0,'owner_matches',0,'journal_matches',0);
allowed={};for k=1:numel(rootPaths),allowed=auditableJournalPaths(atPath(source,rootPaths{k}),rootPaths{k},allowed);end
assert(numel(allowed)==numel(projection.journal_dispositions));
for k=1:numel(projection.journal_dispositions)
    assert(any(cellfun(@(p)isequal(p,projection.journal_dispositions{k}.path),allowed)), ...
        'ScientificCollection:JournalScope','A tape loss lies outside a complete declared known root.');
end
state=cover(source,retained,{},projection,state,c);
assert(state.owner_matches==numel(projection.owner_dispositions)&& ...
    state.journal_matches==numel(projection.journal_dispositions), ...
    'ScientificCollection:UnusedLoss','Every declared omission must have an actual independently checked source match.');
comparison=struct('visited_nodes',state.visited_nodes,'matched_owner_dispositions',state.owner_matches, ...
    'matched_journal_dispositions',state.journal_matches,'all_other_fields_class_shape_order_and_C1_equal',true, ...
    'selector_called_to_manufacture_expectation',false);
end

function paths=auditableJournalPaths(value,path,paths)
% Independently establish where the declared policy permits a journal loss.
if ~isstruct(value),return,end
for k=1:numel(value)
    s=value(k);here=memberPath(path,k,numel(value));
    complete=all(isfield(s,{'finalJacobian','selectedFiniteDifferenceSteps','iterationJournal', ...
        'lastAcceptedIterate','lastFiniteEvaluatedBase','bestAdmissibleCandidate', ...
        'lastFailedProbe','lastFailedEvaluation','jacobianDiagnostics'}));
    if ~complete||~knownJournal(s.iterationJournal),continue,end
    paths{end+1,1}=[here,{'iterationJournal'}];
    if isfield(s,'attempts')&&isstruct(s.attempts),paths=auditableJournalPaths(s.attempts,[here,{'attempts'}],paths);end
    if isfield(s,'rejectedModeDiagnostics')&&isstruct(s.rejectedModeDiagnostics),paths=auditableJournalPaths(s.rejectedModeDiagnostics,[here,{'rejectedModeDiagnostics'}],paths);end
    if isfield(s,'periodic_solution_report')&&isstruct(s.periodic_solution_report)&& ...
            isscalar(s.periodic_solution_report)&&isfield(s.periodic_solution_report,'solver')
        paths=auditableJournalPaths(s.periodic_solution_report.solver,[here,{'periodic_solution_report','solver'}],paths);
    end
end
end

function state=cover(source,retained,path,projection,state,c)
state.visited_nodes=state.visited_nodes+1;if mod(state.visited_nodes,256)==0,c.check();end
journalAt=findPath(projection.journal_dispositions,path);
if ~isempty(journalAt)
    assert(isscalar(journalAt));row=projection.journal_dispositions{journalAt};
    assert(equal(retained,row.witness)&&isstruct(retained)&&isscalar(retained)&& ...
        strcmp(retained.scientific_tape_kind,'root-iteration-journal-v1'));
    [normalized,used]=normalizeOwnersForAudit(source,path,projection.owner_dispositions,c);
    assert(knownJournal(normalized)&&strcmp(retained.source_class,class(normalized))&& ...
        isequal(retained.source_shape,size(normalized))&&retained.source_count==numel(normalized)&& ...
        strcmp(retained.source_digest,C1ScientificDigest_v3(normalized))&& ...
        strcmp(retained.digest_scope,'complete-native-projection-with-checked-owner-map-selection')&& ...
        ~retained.full_tape_retained&&~retained.recovery_eligibility_created);
    indices=[];first=[];best=[];last=[];
    if ~isempty(normalized)
        indices=find([normalized.valid]&~[normalized.derivative_probe]&strcmp({normalized.kind},'accepted-iterate'));
        if ~isempty(indices)
            first=normalized(indices(1));values=[normalized(indices).residual_norm];
            [~,at]=min(values);best=normalized(indices(at));last=normalized(indices(end));
        end
    end
    assert(equal(retained.accepted_source_indices,indices)&&equal(retained.first_valid_nonprobe_accepted,first)&& ...
        equal(retained.best_valid_nonprobe_accepted,best)&&equal(retained.last_valid_nonprobe_accepted,last));
    state.owner_matches=state.owner_matches+used;state.journal_matches=state.journal_matches+1;return
end
if iscell(source)
    assert(iscell(retained)&&isequal(size(source),size(retained)),'ScientificCollection:CellShape','A complete source cell shape changed.');
    for k=1:numel(source),state=cover(source{k},retained{k},[path,{k}],projection,state,c);end
    return
end
if ~isstruct(source),assert(equal(source,retained),'ScientificCollection:PlainValue','A complete source class, shape or raw value changed.');return,end
assert(isstruct(retained)&&isequal(size(source),size(retained)),'ScientificCollection:StructShape','A complete source struct shape changed.');
names=fieldnames(source);expectedNames=names;
if isOwner(source)
    at=findPath(projection.owner_dispositions,path);assert(isscalar(at));
    verifyOwnerWitness(source,projection.owner_dispositions{at});
    expectedNames=names(~strcmp(names,'maps'));state.owner_matches=state.owner_matches+1;
end
assert(isequal(fieldnames(retained),expectedNames),'ScientificCollection:FieldOrder','Uncovered field or changed field ordering.');
for k=1:numel(source)
    base=memberPath(path,k,numel(source));
    for j=1:numel(expectedNames)
        name=expectedNames{j};state=cover(source(k).(name),retained(k).(name),[base,{name}],projection,state,c);
    end
end
end

function [out,used]=normalizeOwnersForAudit(value,path,witnesses,c)
% This normalization is used only to verify an explicitly omitted journal.
out=value;used=0;c.check();
if iscell(value)
    for k=1:numel(value),[out{k},n]=normalizeOwnersForAudit(value{k},[path,{k}],witnesses,c);used=used+n;end
elseif isstruct(value)
    if isOwner(value)
        at=findPath(witnesses,path);assert(isscalar(at));verifyOwnerWitness(value,witnesses{at});
        out=rmfield(value,'maps');used=used+1;
    end
    names=fieldnames(out);for k=1:numel(out)
        base=memberPath(path,k,numel(out));for j=1:numel(names)
            name=names{j};[out(k).(name),n]=normalizeOwnersForAudit(out(k).(name),[base,{name}],witnesses,c);used=used+n;
        end
    end
end
end

function verifyOwnerWitness(source,witness)
checkOwner(source);first=[];last=[];if ~isempty(source.maps),first=source.maps{1};last=source.maps{end};end
assert(strcmp(witness.schema,source.schema)&&strcmp(witness.tape_class,class(source.maps))&& ...
    isequal(witness.tape_shape,size(source.maps))&&witness.tape_count==numel(source.maps)&& ...
    strcmp(witness.tape_digest,C1ScientificDigest_v3(source.maps))&& ...
    equal(witness.complete_snapshot_except_maps,rmfield(source,'maps'))&& ...
    equal(witness.first_entry,first)&&equal(witness.last_entry,last)&& ...
    ~witness.exact_execution_prefix_restoration_claimed,'ScientificCollection:OwnerWitness','A removed owner tape lacks its exact independently checked witness.');
end
function yes=isOwner(v)
yes=isstruct(v)&&isscalar(v)&&all(isfield(v,{'schema','identity','map_attempts','map_completed','map_unfinished','maps'}));
end
function checkOwner(v)
assert(strcmp(v.schema,'shared-native-deadline-map-journal-v1')&&iscell(v.maps), ...
    'ScientificCollection:OwnerSchema','Only the exact registered native owner map schema may lose a tape.');
for name={'map_attempts','map_completed','map_unfinished'}
    a=v.(name{1});assert(isnumeric(a)&&isreal(a)&&isscalar(a)&&isfinite(a)&&a>=0&&a==fix(a), ...
        'ScientificCollection:OwnerSchema','Native owner counters must be finite nonnegative integer scalars.');
end
assert(v.map_attempts==numel(v.maps),'ScientificCollection:OwnerCounters','The attempted count differs from the exact stored tape length.');
completed=0;unfinished=0;for k=1:numel(v.maps)
    m=v.maps{k};assert(isstruct(m)&&isscalar(m)&&isequal(sort(fieldnames(m)),sort({'ticket';'start_seconds';'end_seconds';'completed'})), ...
        'ScientificCollection:OwnerTicket','A stored ticket has an unknown record schema.');
    assert(isnumeric(m.ticket)&&isreal(m.ticket)&&isscalar(m.ticket)&&isfinite(m.ticket)&&m.ticket==k&& ...
        islogical(m.completed)&&isscalar(m.completed)&& ...
        isnumeric(m.start_seconds)&&isreal(m.start_seconds)&&isscalar(m.start_seconds)&&isfinite(m.start_seconds)&&m.start_seconds>=0&& ...
        isnumeric(m.end_seconds)&&isreal(m.end_seconds)&&isscalar(m.end_seconds)&& ...
        (isnan(m.end_seconds)||(isfinite(m.end_seconds)&&m.end_seconds>=m.start_seconds))&& ...
        (~m.completed||isfinite(m.end_seconds)),'ScientificCollection:OwnerTicket', ...
        'Tickets must be sequential numeric identities with valid ordered times or a literal unfinished NaN end.');
    completed=completed+double(m.completed);unfinished=unfinished+double(~isfinite(m.end_seconds));
end
assert(completed==v.map_completed&&unfinished==v.map_unfinished,'ScientificCollection:OwnerCounters','Completed or unfinished counters disagree with the exact tape.');
end
function yes=knownJournal(rows)
yes=isstruct(rows);if yes&&~isempty(rows),yes=all(isfield(rows,{'valid','derivative_probe','kind','residual_norm'}));end
if yes&&~isempty(rows)
    for k=1:numel(rows)
        yes=yes&&islogical(rows(k).valid)&&isscalar(rows(k).valid)&&islogical(rows(k).derivative_probe)&& ...
            isscalar(rows(k).derivative_probe)&&ischar(rows(k).kind)&&isrow(rows(k).kind)&& ...
            isnumeric(rows(k).residual_norm)&&isscalar(rows(k).residual_norm);
        if yes&&rows(k).valid&&~rows(k).derivative_probe&&strcmp(rows(k).kind,'accepted-iterate')
            yes=isreal(rows(k).residual_norm)&&isfinite(rows(k).residual_norm)&&rows(k).residual_norm>=0;
        end
    end
end
end
function [indices,first,best,last]=journalEndpoints(rows)
indices=[];first=[];best=[];last=[];if isempty(rows),return,end
indices=find([rows.valid]&~[rows.derivative_probe]&strcmp({rows.kind},'accepted-iterate'));
if ~isempty(indices),first=rows(indices(1));[~,at]=min([rows(indices).residual_norm]);best=rows(indices(at));last=rows(indices(end));end
end
function at=findPath(rows,path),at=find(cellfun(@(v)isequal(v.path,path),rows));end
function path=memberPath(path,k,n),if n>1,path=[path,{k}];end,end
function value=setPath(value,path,replacement)
assert(~isempty(path));token=path{1};tail=path(2:end);
if ischar(token)
    if isempty(tail),value.(token)=replacement;else,value.(token)=setPath(value.(token),tail,replacement);end
elseif iscell(value)
    if isempty(tail),value{token}=replacement;else,value{token}=setPath(value{token},tail,replacement);end
else
    if isempty(tail),value(token)=replacement;else,value(token)=setPath(value(token),tail,replacement);end
end
end

function methods=methodSources()
names={mfilename,'V3Root_v3','V3AddPaths_v3','QuadrupedSchema_v3','ProjectNativeScientificPayload_v3','ProjectPointQualificationFacts_v3', ...
    'C1ScientificDigest_v3','RoundSHA256_v3','OrbitContentIdentity_v3','HybridOrbit_v3', ...
    'Trajectory_v3','PoincareSection_v3','HybridSimulator_v3','FiniteDifferenceJacobian_v3','ValidSidedFiniteDifferenceJacobian_v3', ...
    'BLMarkedApexReturnPolicy_v3','ReturnPolicyBase_v3', ...
    'ProjectRecordedQuadrupedModel_v3','ProjectRecordedMapCollaborator_v3','RecordedMapContextRoleRegistry_v3','Quadrupedal_Dynamics_v3', ...
    'ContinuousDynamics_v3','QuadrupedAdmissibility_v3','GuardFunctions_v3','ResetMap_v3', ...
    'ModeTransition_v3','HybridSystemBase_v3','ode45'};
methods=cellfun(@(name)identity(which(name)),names,'UniformOutput',false);methods=uniqueRefs(methods);
end
function refs=collectionMetadataRefs(closed,core)
folder=fileparts(core.path);names={'publication.mat','progress.mat'};refs=cell(1,2);
for k=1:2
    target=fullfile(folder,names{k});at=find(cellfun(@(v)strcmp(pathOf(v),target),closed.result_sources));
    assert(isscalar(at),'ScientificCollection:CollectionManifest','Every collector metadata artifact must be in the actual closed result manifest.');
    refs{k}=closed.result_sources{at};
end
end
function refs=uniqueRefs(refs)
assert(iscell(refs));if isempty(refs),refs=cell(1,0);return,end
paths=cellfun(@pathOf,refs,'UniformOutput',false);[sorted,ix]=sort(paths);out={};
for k=1:numel(ix)
    item=refs{ix(k)};
    if k>1&&strcmp(sorted{k},sorted{k-1})
        assert(historyMatches(item,out{end}));
        if ~isfield(out{end},'bytes')&&isfield(item,'bytes'),out{end}=item;end
    else
        out{end+1}=item;
    end
end
for k=1:numel(out)
    if ~isfield(out{k},'bytes')||~isfield(out{k},'path')
        historical=out{k};fresh=identity(pathOf(historical));assert(historyMatches(historical,fresh));out{k}=fresh;
    end
end
refs=out;
end
function completeMethodIdentities(refs)
assert(iscell(refs)&&all(cellfun(@(v)isstruct(v)&&isscalar(v)&&all(isfield(v,{'path','sha256','bytes'}))&& ...
    isnumeric(v.bytes)&&isscalar(v.bytes)&&isfinite(v.bytes)&&v.bytes>=0&&v.bytes==fix(v.bytes),refs)), ...
    'ScientificCollection:MethodEpoch','Method identities must already record exact byte counts; historical input normalization cannot supply missing method evidence.');
end
function value=atPath(value,path)
assert(iscell(path));for k=1:numel(path)
    token=path{k};if ischar(token),assert(isstruct(value)&&isscalar(value)&&isfield(value,token));value=value.(token);
    else,assert(isnumeric(token)&&isscalar(token)&&token==fix(token)&&token>=1&&token<=numel(value));if iscell(value),value=value{token};else,value=value(token);end,end
end
end
function text=readCode(ref)
verify(ref);assert(endsWith(ref.path,'.m')||endsWith(ref.path,'.m.txt'));
fid=fopen(ref.path,'rb');assert(fid>0);closer=onCleanup(@()fclose(fid));bytes=fread(fid,Inf,'*uint8');clear closer;
assert(~any(bytes==0));text=native2unicode(bytes.','UTF-8');assert(isequal(unicode2native(text,'UTF-8').',bytes)&& ...
    ~isempty(regexp(text,'(?m)^\s*(function|classdef)(\s|\[)','once')),'ScientificCollection:CodeText','Only exact roundtrip UTF8 MATLAB function/class source is accepted.');
end
function yes=actualClosed(v)
yes=isstruct(v)&&isscalar(v)&&isfield(v,'schema')&& ...
    ismember(v.schema,{'BG1-BE1-24h-native-closed-invocation-v1','BG1-BE1-36h-native-closed-invocation-v1'})&& ...
    v.result_manifest_complete&&v.shared_core_epoch_unchanged&&v.run_context.map_unfinished==0;
if isfield(v,'helper_source_unchanged'),yes=yes&&v.helper_source_unchanged;end
end
function yes=good(v),yes=actualClosed(v)&&isempty(fieldnames(v.failure))&&v.run_context.map_attempts==0;end
function yes=bound(v,ref),yes=any(cellfun(@(x)historyMatches(x,ref),v.result_sources));end
function yes=historyMatches(a,b)
yes=strcmp(canonical(pathOf(a)),canonical(pathOf(b)))&&strcmp(a.sha256,b.sha256);
if isfield(a,'bytes')&&isfield(b,'bytes'),yes=yes&&a.bytes==b.bytes;end
end
function yes=same(a,b),yes=strcmp(pathOf(a),pathOf(b))&&strcmp(a.sha256,b.sha256)&&a.bytes==b.bytes;end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function p=pathOf(v),if isfield(v,'path'),p=v.path;else,p=v.file;end,end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=identity(f),q=dir(f);assert(isscalar(q)&&~q.isdir);v=struct('path',canonical(f),'sha256',RoundSHA256_v3(f),'bytes',q.bytes);end
function verify(v)
f=pathOf(v);q=dir(f);assert(isscalar(q)&&~q.isdir&&strcmp(f,canonical(f))&& ...
    ~java.nio.file.Files.isSymbolicLink(java.io.File(f).toPath())&&strcmp(RoundSHA256_v3(f),v.sha256), ...
    'ScientificCollection:SourceChanged','An exact source, authority or method changed.');
if isfield(v,'bytes'),assert(q.bytes==v.bytes,'ScientificCollection:SourceChanged','An exact file byte count changed.');end
end
function guardAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
