function audit=ObserveScientificPayloadTypes_v3(o)
% Finite loaded-payload type/path census. Opaque values are never inspected.
required={'RunContext','Sources','Variables','AuthoritySources','MethodSources','SourceFiles', ...
 'MaximumDecodedBytes','MaximumNodes','MaximumDepth','MaximumOpaqueRows','MaximumMetadataBytes','OutputFolder'};
assert(isstruct(o)&&isscalar(o)&&isequal(sort(fieldnames(o)),sort(required(:))));
c=o.RunContext;c.check();
assert(iscell(o.Sources)&&isvector(o.Sources)&&~isempty(o.Sources)&&iscell(o.Variables)&&numel(o.Variables)==numel(o.Sources)&& ...
 iscell(o.AuthoritySources)&&iscell(o.MethodSources)&&o.MaximumDecodedBytes==1536*1024^2&& ...
 o.MaximumNodes==2000000&&o.MaximumDepth==128&&o.MaximumOpaqueRows==20000&& ...
 o.MaximumMetadataBytes==8*1024^2&&~isfolder(o.OutputFolder));
methods=cellfun(@(n)identity(which(n)),{mfilename,'C1ScientificDigest_v3','RoundSHA256_v3','NumericalRunContext_v3'},'UniformOutput',false);
refs=uniqueRefs([reshape(o.Sources,1,[]),reshape(o.AuthoritySources,1,[]),reshape(o.MethodSources,1,[]),methods]);
assert(equal(uniqueRefs(o.SourceFiles),refs));for refIndex=1:numel(refs),verify(refs{refIndex});end
audit=struct('schema','finite-whole-loaded-payload-opaque-type-and-path-census-v1', ...
 'sources',{o.Sources},'declared_variables',{o.Variables},'authority_sources',{o.AuthoritySources}, ...
 'declared_method_epoch',{o.MethodSources},'methods',{methods},'rows',{cell(numel(o.Sources),1)}, ...
 'maximum_decoded_bytes',o.MaximumDecodedBytes,'decoded_bytes_are_WHOS_estimates_not_peak_RSS',true, ...
 'maximum_total_input_nodes_across_all_sources',o.MaximumNodes,'maximum_depth',o.MaximumDepth, ...
 'maximum_opaque_rows',o.MaximumOpaqueRows,'total_visited_input_nodes',0,'opaque_row_count',0, ...
 'explicit_object_property_getter_factory_function_metadata_or_workspace_inspection',false, ...
 'object_load_hooks_instrumented',false,'complete_native_object_property_census_claimed',false, ...
 'explicit_simulation_flow_guard_reset_root_or_map_calls',0, ...
 'scientific_payloads_loaded',false,'scientific_value_C1_custody_qualification_or_retirement_claimed',false, ...
 'all_declared_plain_container_surfaces_traversed',false,'all_sources_warning_free_and_complete',false, ...
 'failure',struct(),'run_context',c.snapshot());
mkdir(o.OutputFolder);store();currentRow=struct();lastStoredNodeCount=0;
for sourceIndex=1:numel(o.Sources)
 source=o.Sources{sourceIndex};variables=o.Variables{sourceIndex};verify(source);c.check();
 assert(iscellstr(variables)&&isvector(variables)&&~isempty(variables)&&numel(variables)<=16&&numel(unique(variables))==numel(variables));
 header=whos('-file',source.path);assert(isequal(sort({header.name}),sort(reshape(variables,1,[]))));
 row=struct('source',source,'declared_variables',{variables},'whole_native_headers',header, ...
  'decoded_WHOS_bytes',sum([header.bytes]),'payload_loaded',false,'literal_enabled_warning_load_messages','', ...
  'status','preload_metadata','complete_plain_container_surface_walk',false,'visited_input_nodes',0,'maximum_observed_depth',0, ...
  'primitive_or_container_class_counts',{{}},'opaque_rows',{{}},'last_entered_path','', ...
  'failure',struct(),'runtime_load_hooks_or_original_serialized_class_identity_certified',false);
 audit.rows{sourceIndex}=row;store();currentRow=row;
 if row.decoded_WHOS_bytes>o.MaximumDecodedBytes
  row.status='decoded_allocation_HOLD_no_load';audit.rows{sourceIndex}=row;store();break
 end
 loaded=[];problem=[];beforeNodes=audit.total_visited_input_nodes;
 settings=warning('query','all');[priorMessage,priorID]=lastwarn;
 cleanup=onCleanup(@()restoreWarnings(settings,priorMessage,priorID));warning('on','all');lastwarn('');
 try
  messages=evalc('loaded=load(source.path,variables{:});');clear cleanup;
  row.payload_loaded=true;audit.scientific_payloads_loaded=true;row.literal_enabled_warning_load_messages=messages;
  row.status='loaded_type_path_walk_running';currentRow=row;audit.rows{sourceIndex}=row;store();
  walk(loaded,'payload',0);row=currentRow;row.complete_plain_container_surface_walk=true;
  if isempty(messages),row.status='complete_loaded_type_path_census_only';else,row.status='complete_loaded_census_with_literal_load_messages_HOLD';end
 catch problem
  clear cleanup;row=currentRow;row.status='partial_type_path_census_HOLD';row.failure=failure(problem);audit.failure=row.failure;
 end
 row.visited_input_nodes=audit.total_visited_input_nodes-beforeNodes;audit.rows{sourceIndex}=row;
 audit.run_context=c.snapshot();store();clear loaded;
 verify(source);
 if ~row.complete_plain_container_surface_walk,break,end
end
audit.all_declared_plain_container_surfaces_traversed=all(cellfun(@(v)isstruct(v)&&isscalar(v)&& ...
 isfield(v,'complete_plain_container_surface_walk')&&v.complete_plain_container_surface_walk,audit.rows));
audit.all_sources_warning_free_and_complete=audit.all_declared_plain_container_surfaces_traversed&& ...
 all(cellfun(@(v)isempty(v.literal_enabled_warning_load_messages),audit.rows));
for refIndex=1:numel(refs),verify(refs{refIndex});end
audit.run_context=c.snapshot();store();
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('WHOLE_LOADED_TYPE_PATH_CENSUS_CLOSED sources%d complete%d nodes%d opaque%d maps0 explicitPhysics0\n', ...
 numel(o.Sources),audit.all_declared_plain_container_surfaces_traversed,audit.total_visited_input_nodes,audit.opaque_row_count);
    function walk(walkValue,walkPath,walkDepth)
        currentRow.last_entered_path=walkPath;
        assert(audit.total_visited_input_nodes<o.MaximumNodes&&walkDepth<=o.MaximumDepth, ...
         'PayloadTypes:Structure','The unchanged global two-million-node/depth128 budget is binding.');
        audit.total_visited_input_nodes=audit.total_visited_input_nodes+1;
        currentRow.maximum_observed_depth=max(currentRow.maximum_observed_depth,walkDepth);
        if mod(audit.total_visited_input_nodes,256)==1,c.check();end
        walkClass=builtin('class',walkValue);
        primitives={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical','char','string'};
        if ismember(walkClass,[primitives,{'struct','cell'}])
            names=cellfun(@(v)v.class,currentRow.primitive_or_container_class_counts,'UniformOutput',false);at=find(strcmp(names,walkClass));
            if isempty(at),currentRow.primitive_or_container_class_counts{end+1}=struct('class',walkClass,'visited_node_count',1);
            else,currentRow.primitive_or_container_class_counts{at}.visited_node_count=currentRow.primitive_or_container_class_counts{at}.visited_node_count+1;end
        end
        if ismember(walkClass,primitives),checkpointPartial();return,end
        if strcmp(walkClass,'cell')
            for walkCellIndex=1:builtin('numel',walkValue)
                walk(walkValue{walkCellIndex},sprintf('%s{%d}',walkPath,walkCellIndex),walkDepth+1);
            end
        elseif strcmp(walkClass,'struct')
            walkFields=fieldnames(walkValue);
            for walkStructIndex=1:builtin('numel',walkValue)
                for walkFieldIndex=1:numel(walkFields)
                    walkName=walkFields{walkFieldIndex};
                    walk(walkValue(walkStructIndex).(walkName),sprintf('%s(%d).%s',walkPath,walkStructIndex,walkName),walkDepth+1);
                end
            end
        else
            assert(audit.opaque_row_count<o.MaximumOpaqueRows,'PayloadTypes:OpaqueCap','Keep partial metadata on the finite opaque-row frontier.');
            audit.opaque_row_count=audit.opaque_row_count+1;
            currentRow.opaque_rows{end+1,1}=struct('path',walkPath,'class',walkClass,'shape',builtin('size',walkValue), ...
                'depth',walkDepth,'function_handle',strcmp(walkClass,'function_handle'), ...
                'properties_getters_functions_or_workspace_inspected',false);
        end
        checkpointPartial();
    end
    function checkpointPartial()
        if audit.total_visited_input_nodes-lastStoredNodeCount>=25000
            lastStoredNodeCount=audit.total_visited_input_nodes;
            currentRow.visited_input_nodes=audit.total_visited_input_nodes-beforeNodes;
            audit.rows{sourceIndex}=currentRow;audit.run_context=c.snapshot();store();
        end
    end
    function store()
        matFile=fullfile(o.OutputFolder,'types.mat');save(matFile,'audit','-v7');
        for readback=1:2,z=load(matFile,'audit');assert(equal(z.audit,audit));end
        js=fullfile(o.OutputFolder,'types.json');f=fopen(js,'w');assert(f>0);closer=onCleanup(@()fclose(f));fprintf(f,'%s\n',jsonencode(audit,PrettyPrint=true));clear closer;
        assert(identity(matFile).bytes+identity(js).bytes+256*1024<=o.MaximumMetadataBytes, ...
         'PayloadTypes:MetadataCap','Actual type metadata plus the explicit future closure reserve must fit.');
    end
end
function out=failure(err),out=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
function restoreWarnings(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function yes=same(a,b),yes=strcmp(a.path,b.path)&&strcmp(a.sha256,b.sha256)&&a.bytes==b.bytes;end
function v=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(isequal(identity(v.path),v),'PayloadTypes:Changed','An exact source or method changed.');end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(order);out={};for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(same(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end;end
