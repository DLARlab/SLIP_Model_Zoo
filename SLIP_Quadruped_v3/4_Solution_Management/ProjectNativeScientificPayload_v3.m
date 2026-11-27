function [plain,audit]=ProjectNativeScientificPayload_v3(value,context,varargin)
%PROJECTNATIVESCIENTIFICPAYLOAD_V3 Data-only projection with explicit losses.
% Retain every plain numeric/text/container member and every registered
% native orbit property. Only dense Trajectory time/state/mode samples are
% omitted, after checking their entire array/container types. Events and
% termination metadata remain literal. Unknown objects/callbacks refuse.
% Optional exact char enum 'full-native-v2' retains all registered native
% properties, including every dense Trajectory array. The two-input default
% keeps its original value and audit contract. Unknown retention modes refuse.
% BL-marked return policies retain only their six stored property values,
% after a complete metaclass check excludes hidden state and accessors.
assert(isa(context,'NumericalRunContext_v3'));context.check();
assert(numel(varargin)<=1,'NativeFacts:Arity','Only one optional exact retention enum is supported.');
fullNative=false;
if ~isempty(varargin)
 mode=varargin{1};assert(ischar(mode)&&isrow(mode)&&strcmp(mode,'full-native-v2'), ...
  'NativeFacts:RetentionMode','Only the exact char enum full-native-v2 is supported.');
 fullNative=true;
end
state=struct('nodes',0,'literal_elements',0,'omissions',{{}},'object_descriptors',{{}});
[plain,state]=visit(value,'payload',0,state,context,fullNative);
audit=state;audit.schema='native-scientific-payload-explicit-trajectory-projection-v1';
audit.all_members_traversed_without_size_filter=true;audit.new_maps=0;audit.new_ODE=0;audit.new_model_evaluations=0;
if fullNative
 assert(isempty(audit.omissions),'NativeFacts:FullRetentionOmission','Full retention must not omit registered dense arrays.');
 audit.schema='native-scientific-payload-full-native-v2';
 audit.all_registered_native_dense_arrays_retained=true;audit.dense_trajectory_omission_count=0;
end
end

function [out,s]=visit(v,path,depth,s,ctx,fullNative)
s.nodes=s.nodes+1;assert(depth<=128&&s.nodes<=2000000,'NativeFacts:StructuralHold','Excessive unknown structure remains HOLD.');
if mod(s.nodes,512)==0,ctx.check();end
if isnumeric(v)||islogical(v)||ischar(v)||isstring(v),assert(~issparse(v),'NativeFacts:SparseHold');s.literal_elements=s.literal_elements+numel(v);out=v;return,end
if iscell(v)
 out=cell(size(v));for k=1:numel(v),[out{k},s]=visit(v{k},sprintf('%s{%d}',path,k),depth+1,s,ctx,fullNative);end;return
end
if isstruct(v)
 out=v;keys=fieldnames(v);for k=1:numel(v),for j=1:numel(keys),n=keys{j};[out(k).(n),s]=visit(v(k).(n),sprintf('%s(%d).%s',path,k,n),depth+1,s,ctx,fullNative);end,end;return
end
if isa(v,'function_handle')||ismember(class(v),{'FiniteDifferenceJacobian_v3','ValidSidedFiniteDifferenceJacobian_v3'})
 [out,rows]=ProjectPointQualificationFacts_v3(v,path);s.object_descriptors=[s.object_descriptors;rows];return
end
if strcmp(class(v),'BLMarkedApexReturnPolicy_v3')
 [out,s]=policyMetadata(v,path,depth,s,ctx,fullNative);return
end
if ismember(class(v),{'Quadrupedal_Dynamics_v3','PoincareSection_v3','HybridSimulator_v3'})
 % The helper permits only its observed exact path/class and complete
 % property schema. Its root was already charged by this visitor.
 limits=struct('maximum_nodes',2000000-s.nodes+1,'maximum_depth',128-depth);
 if strcmp(class(v),'Quadrupedal_Dynamics_v3')
  [out,proof]=ProjectRecordedQuadrupedModel_v3(v,path,ctx,limits);
  literalElements=proof.source_literal_elements;
 else
  [out,proof]=ProjectRecordedMapCollaborator_v3(v,path,ctx,limits);
  literalElements=proof.source_input_literal_element_count;
 end
 assert(proof.source_input_node_count>=1&&proof.source_input_node_count==fix(proof.source_input_node_count));
 s.nodes=s.nodes+proof.source_input_node_count-1;
 s.literal_elements=s.literal_elements+literalElements;
 assert(s.nodes<=2000000,'NativeFacts:StructuralHold','The unchanged complete input-node budget is binding.');
 s.object_descriptors{end+1,1}=struct('field_path',path,'original_class',class(v), ...
  'action','complete_role_bound_loaded_property_metadata_and_separate_current_factory_witness', ...
  'complete_metadata_proof',proof);
 return
end
if strcmp(class(v),'HybridOrbit_v3')
 keys={'initial_state','initial_mode','period','parameter','event_history','mode_history','poincare_state','floquet_multiplier','stability','trajectory','stride_displacement','return_policy','return_policy_name','return_multiplicity','candidate_section_count','candidate_apex_count','accepted_crossing_index','accepted_apex_index','section_relative_event_signature','cyclic_event_signature','event_cluster_report','event_clusters','event_cluster_count','event_cluster_signature','cyclic_event_cluster_signature','event_cluster_members','event_cluster_names','event_cluster_center_times','maximum_intra_cluster_spread','minimum_intercluster_gap','cluster_relative_phase','section_cluster_coincidence','section_coincident_cluster_indices','event_cluster_split_merge_diagnostics','event_counts','event_counts_per_leg','guard_transversality_margins','minimum_guard_transversality','section_transversality','topology_margins','minimum_stance_admissibility_margin','minimum_physical_margin','minimum_physical_margins','initial_section_admissibility','section_return_admissibility','section_coincident_events','cycle_completion_diagnostics','schema_metadata','section_chart','primitive_cycle','gait_identification'};
elseif strcmp(class(v),'Trajectory_v3')
 keys={'time','state','mode','event_type','event_time','event_history','event_batches','termination_reason','termination_time','termination_state','termination_mode','termination_metadata','termination','metadata'};
else,error('NativeFacts:UnknownClass','Unknown class %s at %s remains HOLD.',class(v),path);
end
assert(isscalar(v)&&isequal(sort(properties(v)),sort(keys(:))),'NativeFacts:UnknownNativeProperties','Changed native schema at %s requires explicit review.',path);
p=struct();
for k=1:numel(keys)
 key=keys{k};a=v.(key);here=[path '.' key];
 if strcmp(class(v),'Trajectory_v3')&&ismember(key,{'time','state','mode'})
  assert(isnumeric(a)||islogical(a)||iscell(a),'NativeFacts:DenseClass','Unknown dense trajectory class.');
  if iscell(a)
   assert(strcmp(key,'mode'),'NativeFacts:DenseCell','Only a native mode array may be a cell container.');
   for j=1:numel(a),if mod(j,512)==0,ctx.check();end;assert((isnumeric(a{j})||islogical(a{j}))&&~issparse(a{j}),'NativeFacts:DenseCell','Unknown omitted mode-cell content at %s{%d}.',here,j);end
  else,assert(~issparse(a),'NativeFacts:SparseHold');end
  if fullNative
   [p.(key),s]=visit(a,here,depth+1,s,ctx,fullNative);
  else
  descriptor=struct('kind','omitted-native-dense-trajectory-array','source_class',class(a),'source_size',size(a),'source_numel',numel(a),'first_row',[],'last_row',[],'requires_fresh_replay',true);
  if ~isempty(a),descriptor.first_row=a(1,:);descriptor.last_row=a(end,:);end
  p.(key)=descriptor;s.omissions{end+1,1}=struct('path',here,'class',class(a),'size',size(a),'numel',numel(a),'dense_array_retained',false);
  end
 else,[p.(key),s]=visit(a,here,depth+1,s,ctx,fullNative);end
end
out=struct('source_class',class(v),'properties',p,'requires_runtime_reconstruction',true);
action='all_registered_native_properties_retained_except_declared_dense_trajectory_arrays';
if fullNative,action='all_registered_native_properties_and_dense_trajectory_arrays_retained';end
s.object_descriptors{end+1,1}=struct('field_path',path,'original_class',class(v),'action',action);
end

function [out,s]=policyMetadata(v,path,depth,s,ctx,fullNative)
assert(isscalar(v),'NativeFacts:PolicyShape','Only a scalar BL policy has a registered metadata schema.');
keys={'Name','BLTouchdownsPerReturn','RequireModeClosure','LookaheadMaxTime','LookaheadMaxEvents','TimeTolerance'};
mc=metaclass(v);listed=mc.PropertyList;
if iscell(listed),members=reshape(listed,[],1);else
 members=cell(numel(listed),1);for k=1:numel(listed),members{k}=listed(k);end
end
names=cellfun(@(p)p.Name,members,'UniformOutput',false);
assert(isequal(sort(names(:)),sort(keys(:)))&&isequal(sort(properties(v)),sort(keys(:))), ...
 'NativeFacts:PolicySchema','Every stored public/private BL policy property must be registered.');
witness=cell(numel(keys),1);
% Check ALL metadata before reading ANY policy value. An unavailable
% accessor description or any additional/hidden/dependent state stays HOLD.
for k=1:numel(keys)
 at=find(strcmp(names,keys{k}));assert(isscalar(at));p=members{at};
 assert(isprop(p,'GetMethod')&&isprop(p,'SetMethod'), ...
  'NativeFacts:PolicyAccessorMetadata','Accessor metadata is unavailable; policy remains HOLD.');
 expectedClass='BLMarkedApexReturnPolicy_v3';expectedSet='public';
 if strcmp(keys{k},'Name'),expectedClass='ReturnPolicyBase_v3';expectedSet='protected';end
 assert(~p.Hidden&&~p.Dependent&&~p.Transient&&~p.Constant&&~p.Abstract&& ...
  ischar(p.GetAccess)&&strcmp(p.GetAccess,'public')&& ...
  ischar(p.SetAccess)&&strcmp(p.SetAccess,expectedSet)&& ...
  strcmp(p.DefiningClass.Name,expectedClass)&&isempty(p.GetMethod)&&isempty(p.SetMethod), ...
  'NativeFacts:PolicyAccessorOrState','Changed policy storage/accessor metadata stays HOLD.');
 witness{k}=struct('name',p.Name,'defining_class',p.DefiningClass.Name, ...
  'get_access',p.GetAccess,'set_access',p.SetAccess,'hidden',p.Hidden, ...
  'dependent',p.Dependent,'transient',p.Transient,'constant',p.Constant, ...
  'abstract',p.Abstract,'get_method_metadata_available',true, ...
  'set_method_metadata_available',true,'get_method_empty',isempty(p.GetMethod), ...
  'set_method_empty',isempty(p.SetMethod));
end
settings=struct();
for k=1:numel(keys)
 key=keys{k};[settings.(key),s]=visit(v.(key),[path '.' key],depth+1,s,ctx,fullNative);
end
out=struct('diagnostic_kind','runtime-object-descriptor','source_class',class(v), ...
 'source_size',size(v),'settings',settings, ...
 'property_schema',struct('all_metaclass_property_names',{names(:)}, ...
 'registered_property_count',numel(keys),'complete_property_witness',{witness}), ...
 'scope','Complete literal loaded BL policy settings only; no policy execution or physical equivalence claim.', ...
 'runtime_callable_retained',false,'policy_or_factory_executed',false, ...
 'requires_runtime_reconstruction',true);
s.object_descriptors{end+1,1}=struct('field_path',path,'original_class',class(v), ...
 'action','all_six_BL_policy_stored_properties_retained_after_complete_metaclass_accessor_check');
end
