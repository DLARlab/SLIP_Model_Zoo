function [descriptor,audit]=ProjectRecordedMapCollaborator_v3(value,fieldPath,context,limits)
% Data-only, role-bound capture of a loaded apex4 section or simulator.
% Factories witness current metadata only. Saved values are never defaulted.
assert(isa(context,'NumericalRunContext_v3'));context.check();
assert(isstruct(limits)&&isscalar(limits)&&isequal(sort(fieldnames(limits)),sort({'maximum_nodes';'maximum_depth'})));
assert(isnumeric(limits.maximum_nodes)&&isreal(limits.maximum_nodes)&&isscalar(limits.maximum_nodes)&&isfinite(limits.maximum_nodes)&&limits.maximum_nodes>=1&&limits.maximum_nodes<=2000000&&fix(limits.maximum_nodes)==limits.maximum_nodes);
assert(isnumeric(limits.maximum_depth)&&isreal(limits.maximum_depth)&&isscalar(limits.maximum_depth)&&isfinite(limits.maximum_depth)&&limits.maximum_depth>=0&&limits.maximum_depth<=128&&fix(limits.maximum_depth)==limits.maximum_depth);
registry=RecordedMapContextRoleRegistry_v3();base=registry.context_prefixes;
cls=builtin('class',value);isSection=strcmp(cls,'PoincareSection_v3');
assert(builtin('numel',value)==1&&((isSection&&ismember(fieldPath,strcat(base,'.section')))|| ...
    (strcmp(cls,'HybridSimulator_v3')&&ismember(fieldPath,strcat(base,'.simulator')))), ...
    'RecordedCollaborator:Role','Unknown classes, subclasses, nonscalars and roles remain HOLD.');
methodNames={mfilename,'RecordedMapContextRoleRegistry_v3','PoincareSection_v3','HybridSimulator_v3','C1ScientificDigest_v3','RoundSHA256_v3','ode45'};
methods=cellfun(@(n)identity(which(n)),methodNames,'UniformOutput',false);
for k=1:numel(methods),verify(methods{k});end
if isSection
    names={'Name';'ValueFunction';'DerivativeFunction';'ProjectionFunction';'Direction';'ValueTolerance'; ...
        'DerivativeTolerance';'MaxProjectionIterations';'RestartBuiltinValueFunction';'RestartBuiltinStateDependencies'};
else,names={'Options'};end
witness=propertyCensus(value,names,isSection);raw=serialized(value);
assert(isequal(sort(fieldnames(raw)),sort(names)),'RecordedCollaborator:SerializedSchema','Changed loaded serialized fields remain HOLD.');
sourceCount=1;sourceMaxDepth=0;literalElements=0;factoryCounts=zeros(1,2);
if isSection
    scalarNames={'Name','Direction','ValueTolerance','DerivativeTolerance','MaxProjectionIterations'};
    options=struct();for k=1:numel(scalarNames),n=scalarNames{k};options.(n)=raw.(n);end
    assert((ischar(options.Name)&&isrow(options.Name))||(isstring(options.Name)&&isscalar(options.Name)));
    assert(isnumeric(options.Direction)&&isscalar(options.Direction)&&ismember(options.Direction,[-1 1]));
    for n={'ValueTolerance','DerivativeTolerance','MaxProjectionIterations'}
        v=options.(n{1});assert(isnumeric(v)&&isscalar(v)&&~issparse(v)&&isreal(v)&&isfinite(v)&&v>0);
    end
    assert(fix(options.MaxProjectionIterations)==options.MaxProjectionIterations);
    first=PoincareSection_v3.apex(4,options);second=PoincareSection_v3.apex(4,options);
    oneRaw=serializedAfterCensus(first,names,true);twoRaw=serializedAfterCensus(second,names,true);
    templates=struct('ValueFunction',oneRaw.ValueFunction,'DerivativeFunction',oneRaw.DerivativeFunction, ...
        'ProjectionFunction',oneRaw.ProjectionFunction,'RestartBuiltinValueFunction',oneRaw.ValueFunction);
    loaded=snapshot(raw,true,templates);sourceNodes=sourceCount;sourceDepth=sourceMaxDepth;sourceElements=literalElements;
    sourceCount=1;sourceMaxDepth=0;literalElements=0;current=snapshot(oneRaw,true,templates);factoryCounts(1)=sourceCount;
    sourceCount=1;sourceMaxDepth=0;literalElements=0;other=snapshot(twoRaw,true,templates);factoryCounts(2)=sourceCount;
    assert(equal(current,other),'RecordedCollaborator:Factory','Independent current apex4 metadata factories differ.');
    differences={};for k=1:numel(names),n=names{k};if ~equal(loaded.(n),current.(n)),differences{end+1,1}=struct('field',n,'literal_loaded_value',loaded.(n),'current_factory_value',current.(n));end,end
    changed=cellfun(@(v)v.field,differences,'UniformOutput',false);
    assert(all(ismember(changed,{'RestartBuiltinValueFunction','RestartBuiltinStateDependencies'})), ...
        'RecordedCollaborator:FactoryDifference','A saved scalar or apex callback differs from the registered current factory.');
    if ~isempty(differences),assert(isempty(raw.RestartBuiltinValueFunction)&&isempty(raw.RestartBuiltinStateDependencies), ...
            'RecordedCollaborator:RestartMemory','Only literal empty saved restart fields are registered differences.');end
    descriptor=struct('kind','recorded-apex4-complete-loaded-properties-v1','source_class',cls,'source_size',builtin('size',value), ...
        'literal_loaded_serialized_fields',loaded,'current_factory_serialized_fields',current, ...
        'literal_loaded_vs_current_factory_differences',{differences},'loaded_whole_factory_equal',isempty(differences), ...
        'two_current_metadata_factory_snapshots_C1_equal',true,'source_time_defaults_inserted',false, ...
        'source_time_MCOS_or_private_execution_restored',false,'physical_behavior_or_admission_revalidated',false,'callable_retained',false);
else
    loaded=snapshot(raw,false,struct());sourceNodes=sourceCount;sourceDepth=sourceMaxDepth;sourceElements=literalElements;
    assert(isstruct(raw.Options)&&isscalar(raw.Options),'RecordedCollaborator:Options','Only scalar stored simulator Options are registered.');
    first=HybridSimulator_v3(raw.Options);second=HybridSimulator_v3(raw.Options);
    oneRaw=serializedAfterCensus(first,names,false);twoRaw=serializedAfterCensus(second,names,false);
    sourceCount=1;sourceMaxDepth=0;literalElements=0;current=snapshot(oneRaw,false,struct());factoryCounts(1)=sourceCount;
    sourceCount=1;sourceMaxDepth=0;literalElements=0;other=snapshot(twoRaw,false,struct());factoryCounts(2)=sourceCount;
    assert(equal(current,other),'RecordedCollaborator:Factory','Independent simulator metadata factories differ.');
    keys=fieldnames(loaded.Options);for k=1:numel(keys),n=keys{k};assert(isfield(current.Options,n)&&equal(loaded.Options.(n),current.Options.(n)), ...
            'RecordedCollaborator:ChangedOption','A stored effective simulator option changed in the current factory.');end
    added=setdiff(fieldnames(current.Options),keys,'stable');additions=struct();for k=1:numel(added),n=added{k};additions.(n)=current.Options.(n);end
    descriptor=struct('kind','recorded-simulator-complete-loaded-options-v1','source_class',cls,'source_size',builtin('size',value), ...
        'literal_loaded_serialized_options',loaded.Options,'current_factory_options',current.Options, ...
        'current_factory_additions_not_inserted_in_source',additions,'loaded_whole_factory_equal',isempty(added), ...
        'two_current_metadata_factory_snapshots_C1_equal',true,'source_time_defaults_inserted',false, ...
        'serialized_execution_memory_member_present',false,'source_time_MCOS_or_private_execution_restored',false,'callable_retained',false);
end
audit=struct('schema','recorded-map-collaborator-complete-stored-property-capture-v1','field_path',fieldPath, ...
    'source_class',cls,'complete_metaclass_property_witness',{witness},'serialized_property_names',{fieldnames(raw)}, ...
    'all_metaclass_and_serialized_properties_censused_before_value_walk',true, ...
    'source_input_node_count',sourceNodes,'source_input_maximum_relative_depth',sourceDepth, ...
    'source_input_literal_element_count',sourceElements,'source_node_count_includes_root_object',true, ...
    'factory_input_node_counts',factoryCounts,'metadata_factory_count',2,'factory_nodes_not_charged_to_original_source',true, ...
    'source_node_charge_rule','Root object once; each actual stored-property value and original callback-workspace container/value once in a complete logical walk. Derived function metadata, metaclass witnesses and factory snapshots are not source-input nodes.', ...
    'explicit_flow_guard_reset_solver_map_or_section_value_calls',0,'new_maps',0,'new_ODE',0, ...
    'original_constructor_or_execution_epoch_inferred',false,'private_runtime_or_handle_identity_restoration_claimed',false, ...
    'methods',{methods},'physical_behavior_or_qualification_revalidated',false);
for k=1:numel(methods),verify(methods{k});end;context.check();
    function snapshotOut=snapshot(snapshotValue,snapshotIsSection,snapshotTemplates)
        snapshotOut=snapshotValue;snapshotKeys=fieldnames(snapshotValue);
        for snapshotIndex=1:numel(snapshotKeys)
            snapshotKey=snapshotKeys{snapshotIndex};
            snapshotOut.(snapshotKey)=walk(snapshotValue.(snapshotKey),{snapshotKey},1,snapshotIsSection,snapshotTemplates);
        end
    end
    function walkOut=walk(walkValue,walkPath,walkDepth,walkIsSection,walkTemplates)
        sourceCount=sourceCount+1;sourceMaxDepth=max(sourceMaxDepth,walkDepth);
        assert(sourceCount<=limits.maximum_nodes&&walkDepth<=limits.maximum_depth,'RecordedCollaborator:Budget','Complete stored values exceed the remaining unchanged visitor budget.');
        if mod(sourceCount,256)==0,context.check();end
        walkClass=builtin('class',walkValue);
        if ismember(walkClass,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical','char','string'})
            assert(~issparse(walkValue),'RecordedCollaborator:Sparse','Sparse stored values remain HOLD.');
            literalElements=literalElements+builtin('numel',walkValue);walkOut=walkValue;return
        end
        if strcmp(walkClass,'cell')
            walkOut=cell(size(walkValue));
            for walkCellIndex=1:builtin('numel',walkValue)
                walkOut{walkCellIndex}=walk(walkValue{walkCellIndex},[walkPath,{walkCellIndex}],walkDepth+1,walkIsSection,walkTemplates);
            end
            return
        end
        if strcmp(walkClass,'struct')
            walkOut=walkValue;walkFieldNames=fieldnames(walkValue);
            for walkStructIndex=1:builtin('numel',walkValue)
                for walkFieldIndex=1:numel(walkFieldNames)
                    walkKey=walkFieldNames{walkFieldIndex};
                    walkOut(walkStructIndex).(walkKey)=walk(walkValue(walkStructIndex).(walkKey), ...
                        [walkPath,{walkStructIndex,walkKey}],walkDepth+1,walkIsSection,walkTemplates);
                end
            end
            return
        end
        assert(strcmp(walkClass,'function_handle')&&builtin('numel',walkValue)==1,'RecordedCollaborator:UnknownClass','Unknown nested stored classes or callback arrays remain HOLD.');
        walkFunction=functions(walkValue);
        if walkIsSection&&numel(walkPath)==1&&isfield(walkTemplates,walkPath{1})
            assert(strcmp(walkFunction.type,'anonymous')&&strcmp(walkFunction.file,which('PoincareSection_v3'))&& ...
                strcmp(func2str(walkValue),func2str(walkTemplates.(walkPath{1})))&&isfield(walkFunction,'workspace')&&iscell(walkFunction.workspace)&& ...
                numel(walkFunction.workspace)==1&&isstruct(walkFunction.workspace{1})&&isscalar(walkFunction.workspace{1})&& ...
                isequal(fieldnames(walkFunction.workspace{1}),{'verticalVelocityIndex'})&&isequal(walkFunction.workspace{1}.verticalVelocityIndex,4), ...
                'RecordedCollaborator:Callback','Only the exact source-bound apex4 callback and one-field capture are registered.');
            walkFunction.workspace=walk(walkFunction.workspace,[walkPath,{'workspace'}],walkDepth+1,false,struct());
        else
            assert(~walkIsSection&&isequal(walkPath,{'Options',1,'ODESolver'})&&ismember(walkFunction.type,{'simple','classsimple'})&& ...
                strcmp(func2str(walkValue),'ode45')&&strcmp(walkFunction.function,'ode45')&&strcmp(walkFunction.file,which('ode45'))&& ...
                (~isfield(walkFunction,'workspace')||isempty(walkFunction.workspace)), ...
                'RecordedCollaborator:Callback','Only the named ode45 handle at Options.ODESolver is registered.');
            if strcmp(walkFunction.type,'classsimple'),assert(isfield(walkFunction,'class')&&strcmp(walkFunction.class,'HybridSimulator_v3'),'RecordedCollaborator:CallbackClass','Unknown named callback lexical scope remains HOLD.');end
        end
        walkOut=struct('source_class','function_handle','signature',func2str(walkValue),'literal_function_metadata',walkFunction,'callable_retained',false);
    end
end
function rows=propertyCensus(v,names,section)
mc=metaclass(v);list=mc.PropertyList;rows=cell(numel(list),1);actual=cell(numel(list),1);
methodList=mc.MethodList;
for k=1:numel(methodList)
    if iscell(methodList),method=methodList{k};else,method=methodList(k);end
    assert(~ismember(method.Name,{'struct','saveobj','loadobj'}),'RecordedCollaborator:SerializationHook','Custom conversion/save/load hooks remain HOLD.');
end
for k=1:numel(list)
    if iscell(list),p=list{k};else,p=list(k);end
    actual{k}=p.Name;private=section&&ismember(p.Name,{'RestartBuiltinValueFunction','RestartBuiltinStateDependencies'});
    expectedGet='public';expectedSet='private';if private,expectedGet='private';elseif section,expectedSet='public';end
    assert(isprop(p,'GetMethod')&&isprop(p,'SetMethod')&& ...
        ~p.Dependent&&~p.Transient&&~p.Hidden&&~p.Constant&&~p.Abstract&&~p.GetObservable&&~p.SetObservable&& ...
        isempty(p.GetMethod)&&isempty(p.SetMethod)&&ischar(p.GetAccess)&&strcmp(p.GetAccess,expectedGet)&& ...
        ischar(p.SetAccess)&&strcmp(p.SetAccess,expectedSet)&&strcmp(p.DefiningClass.Name,builtin('class',v)), ...
        'RecordedCollaborator:Accessor','Unknown accessors, hidden/transient/dependent/constant properties or inherited schemas remain HOLD.');
    rows{k}=struct('name',p.Name,'defining_class',p.DefiningClass.Name,'get_access',p.GetAccess, ...
        'set_access',p.SetAccess,'dependent',p.Dependent,'transient',p.Transient,'hidden',p.Hidden,'constant',p.Constant, ...
        'abstract',p.Abstract,'get_observable',p.GetObservable,'set_observable',p.SetObservable, ...
        'get_method_metadata_available',true,'set_method_metadata_available',true,'get_method_empty',true,'set_method_empty',true);
end
assert(isequal(sort(actual),sort(names)),'RecordedCollaborator:MetaclassSchema','Unknown or missing stored properties remain HOLD.');
end
function out=serializedAfterCensus(v,names,section),propertyCensus(v,names,section);out=serialized(v);assert(isequal(sort(fieldnames(out)),sort(names)));end
function out=serialized(v),settings=warning('query','all');[m,i]=lastwarn;cleanup=onCleanup(@()restore(settings,m,i));warning('off','MATLAB:structOnObject');out=struct(v);clear cleanup;end
function restore(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function v=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),d=dir(v.path);assert(isscalar(d)&&~d.isdir&&d.bytes==v.bytes&&strcmp(RoundSHA256_v3(v.path),v.sha256),'RecordedCollaborator:Changed','A descriptor/kernel code source changed.');end
