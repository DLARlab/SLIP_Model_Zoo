function [core,audit]=SelectDiagnosticSampleTapeSegments_v3(samples,context)
% Partition exact plain layouts around the unchanged uniform value selector.
assert(isa(context,'NumericalRunContext_v3'));context.check();
assert(strcmp(builtin('class',samples),'struct')&&iscolumn(samples)&&~isempty(samples)&&numel(samples)<=20000,'TapeSegments:Input','The registered segmented-tape guard refused.');
rootFields={'time';'source';'state';'mode';'guard_values';'guard_directions';'guard_derivatives'; ...
 'guard_enabled';'physical_admissibility';'axial_forces';'energy';'diagnostic_error'};
assert(isequal(fieldnames(samples),rootFields),'TapeSegments:RootFields','The registered segmented-tape guard refused.');
N=numel(samples);nodes=1;maximumDepth=0;variants={};variantMap=containers.Map('KeyType','char','ValueType','double');
layouts={};layoutDefinitions={};layoutMap=containers.Map('KeyType','char','ValueType','double');layoutIDs=zeros(N,1,'uint16');
groups={};groupMap=containers.Map('KeyType','char','ValueType','double');groupIDs=zeros(N,1,'uint16');criticalSchema={};
for recordIndex=1:N
 context.check();[schema,nodes,observedDepth]=recordSchema(samples(recordIndex),nodes,context);maximumDepth=max(maximumDepth,observedDepth);
 checkCritical(samples(recordIndex));
 presentCritical=schema(ismember(cellfun(@(v)v.path,schema,'UniformOutput',false),criticalPaths()));
 if recordIndex==1,criticalSchema=presentCritical;else,assert(isequaln(presentCritical,criticalSchema),'TapeSegments:CriticalLayout','Critical numeric classes/shapes may not change.');end
 recordDefinitions=zeros(1,numel(schema),'uint16');
 for schemaIndex=1:numel(schema)
  definition=schema{schemaIndex};key=jsonencode(definition);
  if isKey(variantMap,key)
   at=variantMap(key);assert(isequaln(definition,variants{at}.definition));variants{at}.occurrences=variants{at}.occurrences+1;variants{at}.last_sample=recordIndex;
  else
   assert(numel(variants)<4096,'TapeSegments:Variants','The registered segmented-tape guard refused.');at=numel(variants)+1;variantMap(key)=at;
   variants{at}=struct('definition',definition,'occurrences',1,'first_sample',recordIndex,'last_sample',recordIndex);
  end
  recordDefinitions(schemaIndex)=uint16(at);
 end
 % These definitions contain only constructed labels, nonnegative builtin
 % size dimensions and a boolean/empty realness flag. Their literal equality
 % has no NaN/signed-zero ambiguity. JSON is lookup-only; compare every hit.
 key=sprintf('%u,',recordDefinitions);
 if isKey(layoutMap,key),at=layoutMap(key);assert(isequal(layoutDefinitions{at},recordDefinitions));
 else
  assert(numel(layouts)<256,'TapeSegments:Layouts','The registered segmented-tape guard refused.');at=numel(layouts)+1;layoutMap(key)=at;layoutDefinitions{at}=recordDefinitions;
  layouts{at}=struct('schema_C1',C1ScientificDigest_v3(schema),'schema',{schema});
 end
 layoutIDs(recordIndex)=uint16(at);
 grouping=groupValue(samples(recordIndex));key=C1ScientificDigest_v3(grouping);
 if isKey(groupMap,key),at=groupMap(key);assert(isequaln(groups{at}.literal_values,grouping)&&strcmp(groups{at}.C1,key));
 else
  assert(numel(groups)<256,'TapeSegments:Groups','The registered segmented-tape guard refused.');at=numel(groups)+1;groupMap(key)=at;
  groups{at}=struct('literal_values',grouping,'C1',key,'record_count',0,'first_index',recordIndex,'last_index',recordIndex);
 end
 groupIDs(recordIndex)=uint16(at);groups{at}.record_count=groups{at}.record_count+1;groups{at}.last_index=recordIndex;
end
first=[1;find(layoutIDs(2:end)~=layoutIDs(1:end-1))+1];last=[first(2:end)-1;N];
assert(numel(first)<=256,'TapeSegments:Segments','Too many maximal contiguous layouts; retain the original input.');
segments=cell(numel(first),1);selectedReason=zeros(N,1,'uint16');segmentNodes=0;derivedViewNodes=0;witnessCount=0;
for segmentIndex=1:numel(first)
 context.check();a=first(segmentIndex);b=last(segmentIndex);layoutIndex=double(layoutIDs(a));
 [uniform,observation]=SelectDiagnosticSampleTape_v3(samples(a:b),layouts{layoutIndex}.schema,context);
 segments{segmentIndex}=struct('first_index',a,'last_index',b,'layout_index',layoutIndex,'uniform_core',uniform);
 segmentNodes=segmentNodes+observation.visited_one_canonical_tape_validation_nodes-1;
 selectedReason(a-1+uniform.selected_original_indices)=bitor(selectedReason(a-1+uniform.selected_original_indices),uint16(1));
 witnessCount=witnessCount+numel(uniform.Hermite_candidate_intervals);
end
assert(segmentNodes+1==nodes&&nodes<=4000000,'TapeSegments:CanonicalCharge','Segment roots do not grant another canonical capacity.');
boundaries=cell(max(0,numel(first)-1),1);
for boundaryIndex=1:numel(boundaries)
 context.check();left=last(boundaryIndex);right=first(boundaryIndex+1);
 near=unique(max(1,min(N,[left-1,left,right,right+1])));selectedReason(near)=bitor(selectedReason(near),uint16(2));
 sameGroup=groupIDs(left)==groupIDs(right);viewSchema={};viewCore=struct();
 if sameGroup
  view=criticalView(samples([left,right]));[viewSchema,~,~]=recordSchema(view(1),1,context);
  [viewCore,viewObservation]=SelectDiagnosticSampleTape_v3(view,viewSchema,context);
  derivedViewNodes=derivedViewNodes+viewObservation.visited_one_canonical_tape_validation_nodes;
  witnessCount=witnessCount+numel(viewCore.Hermite_candidate_intervals);
 end
 boundaries{boundaryIndex}=struct('left_index',left,'right_index',right,'same_typed_group',sameGroup, ...
  'full_original_endpoint_C1',{{C1ScientificDigest_v3(samples(left)),C1ScientificDigest_v3(samples(right))}}, ...
  'critical_only_calculation_view_created',logical(sameGroup),'calculation_view_is_original_tape',false, ...
  'auxiliary_replacements',struct('physical_admissibility',struct(),'axial_forces',[],'energy',[],'diagnostic_error',''), ...
  'view_schema',{viewSchema},'view_core',viewCore);
end
assert(witnessCount<=20000,'TapeSegments:WitnessCapacity','The whole original tape shares the witness capacity.');
globalNumeric={};globalText={};paths=cellfun(@(v)v.definition.path,variants,'UniformOutput',false);
for variantIndex=1:numel(variants)
 definition=variants{variantIndex}.definition;
 if sum(strcmp(paths,definition.path))~=1||variants{variantIndex}.occurrences~=N,continue,end
 if numericClass(definition.class)
  globalNumeric{end+1}=reduceNumeric(definition,segments,groups,groupIDs,samples,first,last); %#ok<AGROW>
 elseif ismember(definition.class,{'char','string'})
  changes=0;
  for segmentIndex=1:numel(segments)
   rows=segments{segmentIndex}.uniform_core.text_leaf_change_statistics;
   at=find(cellfun(@(v)strcmp(v.path,definition.path),rows));assert(isscalar(at));changes=changes+rows{at}.change_count;
  end
  for boundaryIndex=1:numel(boundaries)
   if ~isequaln(readPath(samples(last(boundaryIndex)),definition.path),readPath(samples(first(boundaryIndex+1)),definition.path)),changes=changes+1;end
  end
  globalText{end+1}=struct('path',definition.path,'class',definition.class,'shape',definition.shape, ...
   'first_value',readPath(samples(1),definition.path),'last_value',readPath(samples(end),definition.path),'change_count',changes); %#ok<AGROW>
 end
end
[minimumReferences,minimumViewNodes]=globalMinima(segments,boundaries,groups,samples,context);
selected=find(selectedReason~=0);retained=samples(selected);digests=cell(numel(selected),1);
for retainedIndex=1:numel(selected),context.check();digests{retainedIndex}=C1ScientificDigest_v3(retained(retainedIndex));end
core=struct('schema','registered-diagnostic-sample-tape-schema-segments-v1', ...
 'original_class','struct','original_shape',size(samples),'original_field_order',{rootFields},'original_record_count',N, ...
 'original_tape_C1',C1ScientificDigest_v3(samples),'complete_schema_variants',{variants},'layouts',{layouts}, ...
 'record_layout_indices',layoutIDs,'segment_ranges',uint32([first,last]),'segments',{segments},'boundary_views',{boundaries}, ...
 'mode_source_enabled_direction_groups',{groups},'record_group_indices',groupIDs, ...
 'global_fixed_layout_numeric_statistics',{globalNumeric},'global_fixed_layout_text_statistics',{globalText}, ...
 'global_Hermite_group_minimum_references',{minimumReferences}, ...
 'global_Hermite_minimum_reference_policy',minimumPolicy(), ...
 'selected_original_indices',selected,'selected_index_reason_bits',selectedReason(selected), ...
 'reason_bit_dictionary',struct('uniform_segment_selection',1,'schema_boundary_and_neighbors',2), ...
 'selected_complete_original_records',retained,'selected_original_record_C1',{digests}, ...
 'auxiliary_shape_variants_are_not_padded_or_normalized',true,'per_layout_statistics_and_missingness_remain_explicit',true, ...
 'boundary_calculation_views_are_not_original_records',true,'original_full_boundary_records_retained',true, ...
 'full_original_tape_reconstruction_or_physical_root_certificate_claimed',false, ...
 'limits',struct('canonical_nodes',4000000,'retained_nodes',2000000,'depth',128,'records',20000, ...
 'layouts',256,'segments',256,'schema_variants',4096,'typed_groups',256,'Hermite_candidates',20000));
[retainedNodes,retainedDepth]=plainCount(core,context);assert(retainedNodes<=2000000&&retainedDepth<=128,'TapeSegments:RetainedCapacity','The registered segmented-tape guard refused.');
audit=struct('schema','segmented-diagnostic-sample-tape-selector-observation-v1','complete_original_records',N, ...
 'canonical_validation_nodes',nodes,'segment_validation_nodes_after_shared_root_charge',segmentNodes+1, ...
 'maximum_original_depth',maximumDepth,'layout_count',numel(layouts),'segment_count',numel(segments), ...
 'schema_variant_count',numel(variants),'derived_boundary_view_nodes_separate_from_original_census',derivedViewNodes, ...
 'derived_minimum_view_nodes_separate_from_original_census',minimumViewNodes, ...
 'retained_plain_nodes',retainedNodes,'retained_plain_depth',retainedDepth,'whole_tape_Hermite_candidate_count',witnessCount, ...
 'selected_original_records',numel(selected),'no_size_based_index_truncation',true,'old_uniform_selector_unchanged',true, ...
 'new_model_flow_guard_reset_map_or_root_calls',0,'independent_audit_or_retirement_inferred',false);
context.check();
end

function [rows,count,deepest]=recordSchema(record,count,c)
rows={};deepest=0;stack={struct('value',record,'path','sample_diagnostics','depth',0)};
while ~isempty(stack)
 item=stack{end};stack(end)=[];count=count+1;deepest=max(deepest,item.depth);
 assert(count<=4000000&&item.depth<=128,'TapeSegments:CanonicalCapacity','The registered segmented-tape guard refused.');if mod(count,512)==0,c.check();end
 value=item.value;cls=builtin('class',value);shape=builtin('size',value);fields={};realness=[];
 assert(numericClass(cls)||ismember(cls,{'char','string','struct','cell'}),'TapeSegments:Opaque','Unknown source values remain HOLD.');
 if numericClass(cls),assert(~issparse(value)&&isreal(value),'TapeSegments:Numeric','The registered segmented-tape guard refused.');realness=true;
 elseif strcmp(cls,'struct'),fields=fieldnames(value);end
 rows{end+1}=struct('path',item.path,'class',cls,'shape',shape,'real',realness,'field_order',{fields}); %#ok<AGROW>
 assert(numel(rows)<=4096,'TapeSegments:RecordSchema','The registered segmented-tape guard refused.');
 if strcmp(cls,'struct')
  for element=builtin('numel',value):-1:1
   for fieldIndex=numel(fields):-1:1
    name=fields{fieldIndex};stack{end+1}=struct('value',[],'path',sprintf('%s(%d).%s',item.path,element,name),'depth',item.depth+1); %#ok<AGROW>
    stack{end}.value=value(element).(name);
   end
  end
 elseif strcmp(cls,'cell')
  for element=builtin('numel',value):-1:1
   stack{end+1}=struct('value',[],'path',sprintf('%s{%d}',item.path,element),'depth',item.depth+1);stack{end}.value=value{element}; %#ok<AGROW>
  end
 end
end
assert(numel(unique(cellfun(@(v)v.path,rows,'UniformOutput',false)))==numel(rows),'TapeSegments:AmbiguousPath','The registered segmented-tape guard refused.');
end
function paths=criticalPaths()
paths=cellfun(@(n)['sample_diagnostics(1).' n],{'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'},'UniformOutput',false);
end
function checkCritical(s)
for key={'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'}
 v=s.(key{1});assert(numericClass(builtin('class',v))&&~issparse(v)&&isreal(v),'TapeSegments:CriticalClass','The registered segmented-tape guard refused.');
end
assert(isa(s.time,'double')&&isa(s.guard_values,'double')&&isa(s.guard_derivatives,'double')&&isa(s.guard_directions,'double'),'TapeSegments:CriticalDouble','The registered segmented-tape guard refused.');
assert(isscalar(s.time)&&isfinite(s.time)&&all(isfinite(s.state(:)))&&all(isfinite(s.mode(:)))&& ...
 islogical(s.guard_enabled)&&iscolumn(s.guard_enabled)&&numel(s.guard_enabled)>=1&&numel(s.guard_enabled)<=64&& ...
 isequal(size(s.guard_values),size(s.guard_derivatives),size(s.guard_directions),size(s.guard_enabled))&& ...
 all(isfinite(s.guard_directions(:)))&&all(ismember(s.guard_directions(:),[-1,1]))&& ...
 all(isfinite(s.guard_values(s.guard_enabled)))&&all(isfinite(s.guard_derivatives(s.guard_enabled)))&& ...
 ischar(s.source)&&isrow(s.source)&&ischar(s.diagnostic_error),'TapeSegments:CriticalUnknown','The registered segmented-tape guard refused.');
end
function g=groupValue(s),g=struct('mode',s.mode,'source',s.source,'guard_enabled',s.guard_enabled,'guard_directions',s.guard_directions);end
function v=criticalView(v)
for k=1:numel(v),v(k).physical_admissibility=struct();v(k).axial_forces=[];v(k).energy=[];v(k).diagnostic_error='';end
end
function out=reduceNumeric(definition,segments,groups,groupIDs,samples,first,last)
rows=segments{1}.uniform_core.numeric_leaf_statistics;at=find(cellfun(@(v)strcmp(v.path,definition.path),rows));assert(isscalar(at));seed=rows{at};K=numel(seed.finite_min);
out=struct('path',definition.path,'class',definition.class,'original_shape',definition.shape,'has_finite',false(K,1), ...
 'finite_count',zeros(K,1),'finite_min',zeros(K,1,'like',seed.finite_min),'finite_max',zeros(K,1,'like',seed.finite_max), ...
 'earliest_min_index',zeros(K,1,'uint32'),'earliest_max_index',zeros(K,1,'uint32'),'nonfinite_groups',{{}});
nf=cell(1,numel(groups));for g=1:numel(groups),nf{g}=struct('group',g,'kind_counts',zeros(K,3),'run_counts',zeros(K,3),'first_indices',zeros(K,3,'uint32'),'last_indices',zeros(K,3,'uint32'));end
for s=1:numel(segments)
 offset=segments{s}.first_index-1;u=segments{s}.uniform_core;rows=u.numeric_leaf_statistics;
 at=find(cellfun(@(v)strcmp(v.path,definition.path),rows));assert(isscalar(at));a=rows{at};
 lo=a.has_finite&(~out.has_finite|a.finite_min<out.finite_min);hi=a.has_finite&(~out.has_finite|a.finite_max>out.finite_max);
 out.finite_min(lo)=a.finite_min(lo);out.finite_max(hi)=a.finite_max(hi);
 out.earliest_min_index(lo)=a.earliest_min_index(lo)+uint32(offset);out.earliest_max_index(hi)=a.earliest_max_index(hi)+uint32(offset);
 out.has_finite=out.has_finite|a.has_finite;out.finite_count=out.finite_count+a.finite_count;
 for localGroup=1:numel(a.nonfinite_groups)
  if isempty(a.nonfinite_groups{localGroup}),continue,end
  g=find(cellfun(@(v)strcmp(v.C1,u.mode_source_enabled_direction_groups{localGroup}.C1),groups));assert(isscalar(g));x=a.nonfinite_groups{localGroup};
  nf{g}.kind_counts=nf{g}.kind_counts+x.kind_counts;nf{g}.run_counts=nf{g}.run_counts+x.run_counts;
  present=x.first_indices>0;fresh=present&nf{g}.first_indices==0;translated=x.first_indices+uint32(offset);
  nf{g}.first_indices(fresh)=translated(fresh);translated=x.last_indices+uint32(offset);nf{g}.last_indices(present)=translated(present);
 end
end
for b=1:numel(first)-1
 if groupIDs(last(b))~=groupIDs(first(b+1)),continue,end
 g=double(groupIDs(last(b)));left=kinds(readPath(samples(last(b)),definition.path));right=kinds(readPath(samples(first(b+1)),definition.path));
 for kind=1:3,nf{g}.run_counts(:,kind)=nf{g}.run_counts(:,kind)-double(left==kind&right==kind);end
end
assert(all(cellfun(@(v)all(v.run_counts(:)>=0),nf)));out.nonfinite_groups=nf;
end
function out=kinds(v),v=v(:);out=zeros(numel(v),1,'uint8');out(isnan(v))=1;out(isinf(v)&v>0)=2;out(isinf(v)&v<0)=3;end
function [refs,derivedNodes]=globalMinima(segments,boundaries,groups,samples,c)
candidates={};derivedNodes=0;
for s=1:numel(segments)
 u=segments{s}.uniform_core;rows=u.minimum_Hermite_interval_per_guard_group;
 for w=1:numel(rows)
  x=rows{w};g=find(cellfun(@(v)strcmp(v.C1,u.mode_source_enabled_direction_groups{x.group}.C1),groups));assert(isscalar(g));
  candidates{end+1}=minRef(x,g,'segment',s,w,segments{s}.first_index-1); %#ok<AGROW>
 end
end
for b=1:numel(boundaries)
 if ~boundaries{b}.same_typed_group,continue,end
 u=boundaries{b}.view_core;rows=u.minimum_Hermite_interval_per_guard_group;
 for w=1:numel(rows)
  x=rows{w};g=find(cellfun(@(v)strcmp(v.C1,u.mode_source_enabled_direction_groups{x.group}.C1),groups));assert(isscalar(g));
  candidates{end+1}=minRef(x,g,'boundary_view',b,w,boundaries{b}.left_index-1); %#ok<AGROW>
 end
end
refs={};assert(numel(candidates)<=20000,'TapeSegments:MinimumCapacity','The registered segmented-tape guard refused.');if isempty(candidates),return,end
[~,order]=sort(cellfun(@(v)v.left_index,candidates));candidates=candidates(order);
for candidateIndex=1:numel(candidates)
 row=candidates{candidateIndex};view=criticalView(samples([row.left_index,row.right_index]));
 [schema,~,~]=recordSchema(view(1),1,c);[fresh,observed]=SelectDiagnosticSampleTape_v3(view,schema,c);
 derivedNodes=derivedNodes+observed.visited_one_canonical_tape_validation_nodes;
 at=find(cellfun(@(v)v.guard==row.guard,fresh.minimum_Hermite_interval_per_guard_group));assert(isscalar(at));
 m=fresh.minimum_Hermite_interval_per_guard_group{at}.minimum_value;
 left=samples(row.left_index);right=samples(row.right_index);h=right.time-left.time;d=right.guard_directions(row.guard);
 c0=-d*left.guard_values(row.guard);c1=-d*right.guard_values(row.guard);
 d0=-d*left.guard_derivatives(row.guard);d1=-d*right.guard_derivatives(row.guard);
 coefficients=[2*(c0-c1)+h*(d0+d1),3*(c1-c0)-h*(2*d0+d1),h*d0,c0];
 assert(all(isfinite(coefficients)));b=4096*eps(max(1,max(abs(coefficients))));
 candidates{candidateIndex}.envelope_lower=m-b;candidates{candidateIndex}.envelope_upper=m+b;
end
for g=1:numel(groups)
 for guard=1:numel(groups{g}.literal_values.guard_enabled)
  at=find(cellfun(@(v)v.group==g&&v.guard==guard,candidates));if isempty(at),continue,end
  upper=min(cellfun(@(v)v.envelope_upper,candidates(at)));
  eligible=at(cellfun(@(v)v.envelope_lower<=upper,candidates(at)));assert(~isempty(eligible));chosen=eligible(1);
  refs{end+1}=rmfield(candidates{chosen},{'envelope_lower','envelope_upper'}); %#ok<AGROW>
 end
end
end
function p=minimumPolicy()
p=struct('schema','original-endpoint-rounding-envelope-earliest-reference-v1','coefficient_epsilon_factor',4096, ...
 'equivalence_rule','candidate_lower_bound_le_minimum_upper_bound','tie_break','earliest_global_left_index', ...
 'selected_minimum_value_is_literal_embedded_witness',true,'strict_physical_minimum_ordering_claimed',false);
end
function v=minRef(w,g,kind,index,local,offset)
v=struct('group',g,'guard',w.guard,'left_index',w.left_index+offset,'right_index',w.right_index+offset, ...
 'minimum_value',w.minimum_value,'origin_kind',kind,'origin_index',index,'local_witness_index',local);
end
function value=readPath(value,path)
assert(startsWith(path,'sample_diagnostics'));tail=path(numel('sample_diagnostics')+1:end);
tokens=regexp(tail,'\.[A-Za-z][A-Za-z0-9_]*|\([1-9][0-9]*\)|\{[1-9][0-9]*\}','match');
assert(strcmp(strjoin(tokens,''),tail),'TapeSegments:PathGrammar','An unregistered nested field-path grammar stays HOLD.');
for k=1:numel(tokens),token=tokens{k};if token(1)=='.',value=value.(token(2:end));elseif token(1)=='(',value=value(str2double(token(2:end-1)));else,value=value{str2double(token(2:end-1))};end,end
end
function [nodes,depth]=plainCount(v,c)
stack={struct('value',[],'depth',0)};stack{1}.value=v;nodes=0;depth=0;
while ~isempty(stack)
 x=stack{end};stack(end)=[];nodes=nodes+1;depth=max(depth,x.depth);assert(nodes<=2000000&&x.depth<=128,'TapeSegments:RetainedCapacity','The registered segmented-tape guard refused.');if mod(nodes,512)==0,c.check();end
 cls=builtin('class',x.value);assert(numericClass(cls)||ismember(cls,{'char','string','struct','cell'}),'TapeSegments:RetainedOpaque','The registered segmented-tape guard refused.');
 if strcmp(cls,'struct'),names=fieldnames(x.value);for i=1:builtin('numel',x.value),for j=1:numel(names),stack{end+1}=struct('value',[],'depth',x.depth+1);stack{end}.value=x.value(i).(names{j});end,end %#ok<AGROW>
 elseif strcmp(cls,'cell'),for i=1:builtin('numel',x.value),stack{end+1}=struct('value',[],'depth',x.depth+1);stack{end}.value=x.value{i};end,end %#ok<AGROW>
end
end
function yes=numericClass(cls),yes=ismember(cls,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'});end
