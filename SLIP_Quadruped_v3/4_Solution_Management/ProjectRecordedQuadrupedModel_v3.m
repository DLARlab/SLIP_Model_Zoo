function [descriptor,audit]=ProjectRecordedQuadrupedModel_v3(value,fieldPath,context,limits)
%PROJECTRECORDEDQUADRUPEDMODEL_V3 Loaded model settings at one observed role.
% No model behavior is evaluated. Unknown state, callbacks, subclasses,
% accessors and roles refuse. Source and factory snapshots include every
% stored public/protected/private property and any emitted known metadata
% getter values; this is not an original MAT/runtime reconstruction.
assert(isa(context,'NumericalRunContext_v3'));context.check();
registry=RecordedMapContextRoleRegistry_v3();expected=strcat(registry.context_prefixes,'.system');
assert(strcmp(class(value),'Quadrupedal_Dynamics_v3')&&builtin('numel',value)==1&&ismember(fieldPath,expected), ...
 'RecordedModel:Role','Only the exact model class and four observed context roles are registered.');
assert(isstruct(limits)&&isscalar(limits)&&isequal(sort(fieldnames(limits)),{'maximum_depth';'maximum_nodes'}));
assert(isnumeric(limits.maximum_nodes)&&isreal(limits.maximum_nodes)&&isscalar(limits.maximum_nodes)&& ...
 isfinite(limits.maximum_nodes)&&limits.maximum_nodes>=1&&limits.maximum_nodes<=2000000&&limits.maximum_nodes==fix(limits.maximum_nodes)&& ...
 isnumeric(limits.maximum_depth)&&isreal(limits.maximum_depth)&&isscalar(limits.maximum_depth)&& ...
 isfinite(limits.maximum_depth)&&limits.maximum_depth>=0&&limits.maximum_depth<=128&&limits.maximum_depth==fix(limits.maximum_depth));
classes={'QuadrupedSchema_v3','Quadrupedal_Dynamics_v3','ContinuousDynamics_v3','QuadrupedAdmissibility_v3', ...
 'GuardFunctions_v3','ResetMap_v3','ModeTransition_v3','HybridSystemBase_v3'};
methods=cellfun(@(n)identity(which(n)),[{mfilename,'RecordedMapContextRoleRegistry_v3','C1ScientificDigest_v3','RoundSHA256_v3'},classes],'UniformOutput',false);
for k=1:numel(methods),verify(methods{k});end
empty=struct('nodes',0,'literal_elements',0,'objects',{{}});
[original,sourceState]=snapshot(value,fieldPath,0,empty,limits,context);
first=factory(value);second=factory(value);
[one,firstState]=snapshot(first,fieldPath,0,empty,limits,context);
[two,secondState]=snapshot(second,fieldPath,0,empty,limits,context);
assert(equal(original,one)&&equal(original,two),'RecordedModel:FactoryMismatch', ...
 'Complete loaded model settings differ from current factories; retain the literal source under HOLD.');
assert(~(first==second)&&~(value==first)&&~(value==second),'RecordedModel:FactoryAlias','Two independent model handles are required.');
descriptor=struct('diagnostic_kind','registered-loaded-quadruped-model-metadata', ...
 'source_class',class(value),'source_size',builtin('size',value),'complete_loaded_property_snapshot',original, ...
 'registered_original_field_path',fieldPath,'native_factory_sources',{methods}, ...
 'two_independent_factory_property_roundtrips_C1_equal',true, ...
 'runtime_callable_retained',false,'original_handle_aliases_restorable',false, ...
 'raw_MAT_or_source_time_serialization_restoration_claimed',false, ...
 'physical_behavior_admission_or_numerical_equivalence_certified',false, ...
 'scope','Complete loaded settings and explicit metaclass/serialized-field witnesses at the registered role only. Known schema/transition metadata getters may run; no flow, guard, reset, energy or admissibility evaluation is called.');
audit=struct('schema','complete-loaded-quadruped-model-property-census-and-two-factory-proof-v1', ...
 'source_input_node_count',sourceState.nodes,'source_literal_elements',sourceState.literal_elements, ...
 'source_object_census',{sourceState.objects},'first_factory_node_count',firstState.nodes, ...
 'second_factory_node_count',secondState.nodes,'complete_loaded_snapshot_C1',C1ScientificDigest_v3(original), ...
 'two_independent_factory_snapshots_isequaln_and_C1_equal',true,'methods',{methods}, ...
 'physical_flow_guard_reset_energy_admissibility_evaluations',0,'new_maps',0,'new_ODE',0);
context.check();for k=1:numel(methods),verify(methods{k});end
end

function [out,state]=snapshot(value,path,depth,state,limits,c)
state.nodes=state.nodes+1;
assert(depth<=limits.maximum_depth&&state.nodes<=limits.maximum_nodes,'RecordedModel:Structure', ...
 'The existing caller node/depth budget is binding.');
if mod(state.nodes,256)==1,c.check();end
cls=class(value);
plain={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical','char','string'};
if ismember(cls,plain),assert(~issparse(value),'RecordedModel:Sparse');out=value;state.literal_elements=state.literal_elements+numel(value);return,end
if strcmp(cls,'cell')
 out=cell(size(value));for k=1:numel(value),[out{k},state]=snapshot(value{k},sprintf('%s{%d}',path,k),depth+1,state,limits,c);end;return
end
if strcmp(cls,'struct')
 out=value;names=fieldnames(value);
 for k=1:numel(value),for j=1:numel(names),key=names{j};[out(k).(key),state]=snapshot(value(k).(key),sprintf('%s(%d).%s',path,k,key),depth+1,state,limits,c);end,end;return
end
allowed={'Quadrupedal_Dynamics_v3','QuadrupedSchema_v3','ContinuousDynamics_v3','QuadrupedAdmissibility_v3','GuardFunctions_v3','ResetMap_v3','ModeTransition_v3'};
assert(ismember(cls,allowed)&&builtin('numel',value)==1,'RecordedModel:UnknownValue', ...
 'Unknown serialized class/callback/subclass %s at %s stays HOLD.',cls,path);
[witness,stored,dependent]=propertyWitness(value);
full=serialized(value);keys=fieldnames(full);
assert(all(ismember(stored,keys))&&all(ismember(keys,[stored;dependent])), ...
 'RecordedModel:SerializedFields','Every stored property and no extra serialized member is required.');
body=full;
for k=1:numel(keys),key=keys{k};[body.(key),state]=snapshot(full.(key),[path '.' key],depth+1,state,limits,c);end
out=struct('runtime_class',cls,'source_size',builtin('size',value),'serialized_field_order',{keys}, ...
 'complete_loaded_serialized_properties',body,'complete_metaclass_property_witness',{witness}, ...
 'stored_property_names',{stored},'derived_metadata_getter_names',{dependent}, ...
 'derived_metadata_fields_emitted_by_native_struct',{keys(ismember(keys,dependent))});
state.objects{end+1,1}=struct('original_path',path,'source_class',cls, ...
 'stored_property_names',{stored},'derived_metadata_getter_names',{dependent}, ...
 'actual_serialized_field_order',{keys},'every_stored_property_present',true, ...
 'private_and_protected_properties_included',true,'unknown_accessor_or_callback_accepted',false);
end

function [rows,stored,dependent]=propertyWitness(value)
cls=class(value);[stored,dependent]=specification(cls);expected=[stored;dependent];
mc=metaclass(value);listed=mc.PropertyList;members=cell(numel(listed),1);
methodList=mc.MethodList;
for k=1:numel(methodList)
 if iscell(methodList),method=methodList{k};else,method=methodList(k);end
 assert(~ismember(method.Name,{'struct','saveobj','loadobj'}), ...
  'RecordedModel:SerializationHook','Custom conversion/save/load hooks remain HOLD.');
 if ismember(method.Name,{'eq','ne'})
  assert(strcmp(method.DefiningClass.Name,'handle'),'RecordedModel:EqualityHook','Unknown handle equality overrides remain HOLD.');
 end
end
for k=1:numel(listed),if iscell(listed),members{k}=listed{k};else,members{k}=listed(k);end,end
names=cellfun(@(p)p.Name,members,'UniformOutput',false);
assert(isequal(sort(names(:)),sort(expected)),'RecordedModel:PropertySchema', ...
 'Unknown or missing metaclass properties remain HOLD before serialization.');
rows=cell(numel(members),1);
basePublic={'StateDimension','ParameterDimension','ModeSet','StateNames','ParameterNames','TranslationIndex','PhaseIndex','DefaultUnknownIndices','DefaultPeriodicIndices','DefaultTangentIndices'};
baseProtected={'FlowFunction','ActiveGuardsFunction','ResetFunction','TransitionFunction','CanonicalizeFunction','StateValidator','ParameterValidator','ModeValidator','ModeCandidatesFunction'};
for k=1:numel(members)
 p=members{k};key=p.Name;derived=ismember(key,dependent);defining=cls;getAccess='public';setAccess='private';
 if strcmp(cls,'Quadrupedal_Dynamics_v3')&&ismember(key,[basePublic,baseProtected])
  defining='HybridSystemBase_v3';setAccess='protected';if ismember(key,baseProtected),getAccess='protected';end
 end
 assert(isprop(p,'GetMethod')&&isprop(p,'SetMethod')&& ...
  strcmp(p.DefiningClass.Name,defining)&&ischar(p.GetAccess)&&strcmp(p.GetAccess,getAccess)&& ...
  ischar(p.SetAccess)&&strcmp(p.SetAccess,setAccess)&&~p.Hidden&&~p.Transient&&~p.Constant&&~p.Abstract&& ...
  ~p.GetObservable&&~p.SetObservable&&isequal(p.Dependent,derived)&&isempty(p.SetMethod), ...
  'RecordedModel:AccessorSchema','Unknown property state, access, observability or setter stays HOLD.');
 getter=[];
 if derived
  assert(ismember(cls,{'QuadrupedSchema_v3','ModeTransition_v3'})&&isa(p.GetMethod,'function_handle'), ...
   'RecordedModel:Getter','Only declared metadata getters may be evaluated by native struct.');
  getter=knownMetadataGetter(p,cls,key);
 else,assert(isempty(p.GetMethod),'RecordedModel:Getter','A stored-property getter remains HOLD.');end
 rows{k}=struct('name',key,'defining_class',p.DefiningClass.Name,'get_access',p.GetAccess, ...
  'set_access',p.SetAccess,'dependent',p.Dependent,'hidden',p.Hidden,'transient',p.Transient, ...
  'constant',p.Constant,'abstract',p.Abstract,'get_observable',p.GetObservable,'set_observable',p.SetObservable, ...
  'get_method_metadata_available',true,'set_method_metadata_available',true, ...
  'get_method_empty',isempty(p.GetMethod),'set_method_empty',isempty(p.SetMethod), ...
  'known_metadata_getter_witness',getter);
end
end

function witness=knownMetadataGetter(property,cls,key)
% R2025b GetMethod intrinsic handles have a source-qualified func2str
% signature, while functions(handle) throws MATLAB:unassignedOutputs.
% Verify that exact native signature AND the finite one-assignment metadata
% getter definition. A getter with additional behavior is never accepted.
source=identity(which(cls));signature=func2str(property.GetMethod);
assert(strcmp(signature,[source.path '>' cls '.get.' key]), ...
 'RecordedModel:Getter','An unknown getter signature/source remains HOLD.');
output='value';expression='';
if strcmp(cls,'QuadrupedSchema_v3')
 keys={'StateNames','ParameterNames','LegNames','EventNames','StateDimension','ParameterDimension', ...
  'TranslationIndex','PhaseIndex','DefaultUnknownIndices','DefaultPeriodicIndices','DefaultTangentIndices'};
 paths={'State.Names','Parameter.Names','Leg.Names','Event.Names','State.Dimension','Parameter.Dimension', ...
  'Root.TranslationIndex','Root.PhaseIndex','Root.UnknownIndices','Root.PeriodicIndices','Root.TangentIndices'};
 at=find(strcmp(keys,key));assert(isscalar(at),'RecordedModel:Getter');expression=paths{at};
 if at<=4,output='names';end
elseif strcmp(cls,'ModeTransition_v3')
 assert(ismember(key,{'LegNames','EventNames'}),'RecordedModel:Getter');output='names';
 if strcmp(key,'LegNames'),expression='Schema.Leg.Names';else,expression='Schema.Event.Names';end
else,error('RecordedModel:Getter','Unknown metadata getter owner remains HOLD.');end
text=fileread(source.path);
pattern=['(?m)^[ \t]*function[^\r\n]*get\.' regexptranslate('escape',key) ...
 '[ \t]*\([ \t]*obj[ \t]*\)[ \t]*\r?\n[\s\S]*?^[ \t]*end[ \t]*$'];
blocks=regexp(text,pattern,'match');
expected=['function' output '=get.' key '(obj)' output '=obj.' expression ';end'];
assert(numel(blocks)==1&&strcmp(regexprep(blocks{1},'\s',''),expected), ...
 'RecordedModel:GetterDefinition','Only the registered direct metadata assignment is permitted.');
witness=struct('source_class',cls,'property_name',key,'source',source, ...
 'literal_native_GetMethod_signature',signature,'registered_direct_metadata_expression',['obj.' expression], ...
 'literal_source_defined_getter_block',blocks{1},'exact_registered_one_assignment_definition_verified',true, ...
 'GetMethod_functions_introspection_used',false,'callback_workspace_or_runtime_reconstruction_claimed',false);
end

function [stored,dependent]=specification(cls)
dependent=cell(0,1);
switch cls
 case 'Quadrupedal_Dynamics_v3'
  stored={'Schema';'ContinuousDynamicsComponent';'GuardFunctionsComponent';'ResetMapComponent';'ModeTransitionComponent'; ...
   'StateDimension';'ParameterDimension';'ModeSet';'StateNames';'ParameterNames';'TranslationIndex';'PhaseIndex'; ...
   'DefaultUnknownIndices';'DefaultPeriodicIndices';'DefaultTangentIndices';'FlowFunction';'ActiveGuardsFunction'; ...
   'ResetFunction';'TransitionFunction';'CanonicalizeFunction';'StateValidator';'ParameterValidator';'ModeValidator';'ModeCandidatesFunction'};
 case 'QuadrupedSchema_v3'
  stored={'SchemaVersion';'StateSchemaVersion';'ParameterSchemaVersion';'State';'Parameter';'Leg';'Event';'Root'};
  dependent={'StateNames';'ParameterNames';'LegNames';'EventNames';'StateDimension';'ParameterDimension';'TranslationIndex';'PhaseIndex';'DefaultUnknownIndices';'DefaultPeriodicIndices';'DefaultTangentIndices'};
 case 'ContinuousDynamics_v3',stored={'Schema';'AdmissibilityComponent';'GeometryTolerance';'AdmissibilityTolerance'};
 case 'QuadrupedAdmissibility_v3'
  stored={'Schema';'SwingPenetrationTolerance';'StanceTensionTolerance';'MinimumLegLength';'MinimumBackHipHeight'; ...
   'MinimumFrontHipHeight';'MinimumTorsoClearance';'ComplementarityTolerance';'PostResetGuardTolerance'; ...
   'GeometryTolerance';'MinimumDownwardCosine';'ODEStageSurfaceTolerance';'CheckBackHipClearance'; ...
   'CheckFrontHipClearance';'CheckTorsoGroundIntersection';'CheckFiniteGeometry';'CheckPostResetGuardConsistency'; ...
   'CheckModeGuardComplementarity';'CheckDownwardLegOrientation'};
 case 'GuardFunctions_v3',stored={'Schema'};
 case 'ResetMap_v3',stored={'Schema';'SingularityTolerance'};
 case 'ModeTransition_v3',stored={'Schema'};dependent={'LegNames';'EventNames'};
 otherwise,error('RecordedModel:UnknownClass','Unregistered runtime model class remains HOLD.');
end
end

function out=factory(value)
cls=class(value);full=serialized(value);
switch cls
 case 'QuadrupedSchema_v3',out=QuadrupedSchema_v3();
 case 'QuadrupedAdmissibility_v3',out=QuadrupedAdmissibility_v3(factory(full.Schema),rmfield(full,'Schema'));
 case 'ContinuousDynamics_v3'
  admission=serialized(full.AdmissibilityComponent);
  options=struct('GeometryTolerance',full.GeometryTolerance,'AdmissibilityTolerance',full.AdmissibilityTolerance, ...
   'AdmissibilityOptions',rmfield(admission,'Schema'));
  out=ContinuousDynamics_v3(factory(full.Schema),options);
 case 'GuardFunctions_v3',out=GuardFunctions_v3(factory(full.Schema));
 case 'ResetMap_v3',out=ResetMap_v3(factory(full.Schema),struct('SingularityTolerance',full.SingularityTolerance));
 case 'ModeTransition_v3',out=ModeTransition_v3(factory(full.Schema));
 case 'Quadrupedal_Dynamics_v3'
  keys={'ContinuousDynamicsComponent','GuardFunctionsComponent','ResetMapComponent','ModeTransitionComponent'};parts=struct();
  for k=1:numel(keys),parts.(keys{k})=factory(full.(keys{k}));end
  out=Quadrupedal_Dynamics_v3(parts);
 otherwise,error('RecordedModel:FactoryClass','No constructor exists for an unknown model class.');
end
end
function full=serialized(value)
prior=warning('query','all');[message,identifier]=lastwarn;guard=onCleanup(@()restoreWarnings(prior,message,identifier));
warning('off','MATLAB:structOnObject');full=struct(value);clear guard;
end
function restoreWarnings(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),d=dir(v.path);assert(isscalar(d)&&~d.isdir&&d.bytes==v.bytes&&strcmp(RoundSHA256_v3(v.path),v.sha256),'RecordedModel:Changed','A metadata codec, schema, component or base-class source changed.');end
