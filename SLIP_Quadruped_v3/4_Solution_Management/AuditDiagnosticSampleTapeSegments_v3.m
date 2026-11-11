function audit=AuditDiagnosticSampleTapeSegments_v3(samples,core,context)
% Derive the partition/statistics from originals; call no selector or its helpers.
assert(isa(context,'NumericalRunContext_v3'));context.check();plain(core,2000000,context);
assert(strcmp(builtin('class',samples),'struct')&&iscolumn(samples)&&~isempty(samples)&&numel(samples)<=20000,'SegmentAudit:Input','An independent segmented audit constraint refused.');
fields={'time';'source';'state';'mode';'guard_values';'guard_directions';'guard_derivatives';'guard_enabled'; ...
 'physical_admissibility';'axial_forces';'energy';'diagnostic_error'};
assert(isequal(fieldnames(samples),fields),'SegmentAudit:Fields','An independent segmented audit constraint refused.');
names={'schema','original_class','original_shape','original_field_order','original_record_count','original_tape_C1', ...
 'complete_schema_variants','layouts','record_layout_indices','segment_ranges','segments','boundary_views', ...
 'mode_source_enabled_direction_groups','record_group_indices','global_fixed_layout_numeric_statistics', ...
 'global_fixed_layout_text_statistics','global_Hermite_group_minimum_references','global_Hermite_minimum_reference_policy','selected_original_indices', ...
 'selected_index_reason_bits','reason_bit_dictionary','selected_complete_original_records','selected_original_record_C1', ...
 'auxiliary_shape_variants_are_not_padded_or_normalized','per_layout_statistics_and_missingness_remain_explicit', ...
 'boundary_calculation_views_are_not_original_records','original_full_boundary_records_retained', ...
 'full_original_tape_reconstruction_or_physical_root_certificate_claimed','limits'};
assert(strcmp(builtin('class',core),'struct')&&isscalar(core)&&isequal(sort(fieldnames(core)),sort(names(:)))&& ...
 strcmp(core.schema,'registered-diagnostic-sample-tape-schema-segments-v1'),'SegmentAudit:CoreSchema','An independent segmented audit constraint refused.');
N=numel(samples);nodes=1;deepest=0;variants={};variantPaths={};layouts={};ids=zeros(N,1,'uint16');
groups={};groupHashes={};groupIDs=zeros(N,1,'uint16');critical={};
criticalNames={'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'};
criticalPaths=cellfun(@(v)['sample_diagnostics(1).' v],criticalNames,'UniformOutput',false);
for i=1:N
 context.check();validateCritical(samples(i));[schema,count,depth]=inspect(samples(i),'sample_diagnostics',0,context,nodes);
 nodes=nodes+count;deepest=max(deepest,depth);assert(nodes<=4000000,'SegmentAudit:CanonicalCapacity','An independent segmented audit constraint refused.');
 schemaPaths=cellfun(@(v)v.path,schema,'UniformOutput',false);
 assert(numel(unique(schemaPaths))==numel(schemaPaths)&&numel(schema)<=4096,'SegmentAudit:Schema','An independent segmented audit constraint refused.');
 present=schema(ismember(schemaPaths,criticalPaths));
 if i==1,critical=present;else,mustEqual(present,critical,'SegmentAudit:CriticalLayout');end
 for j=1:numel(schema)
  definition=schema{j};possible=find(strcmp(variantPaths,definition.path));at=[];
  for q=reshape(possible,1,[]),if isequaln(definition,variants{q}.definition),at=q;break,end,end
  if isempty(at)
   assert(numel(variants)<4096,'SegmentAudit:Variants','An independent segmented audit constraint refused.');at=numel(variants)+1;variantPaths{at}=definition.path;
   variants{at}=struct('definition',definition,'occurrences',0,'first_sample',i,'last_sample',i);
  end
  variants{at}.occurrences=variants{at}.occurrences+1;variants{at}.last_sample=i;
 end
 at=[];for j=1:numel(layouts),if isequaln(schema,layouts{j}.schema),at=j;break,end,end
 if isempty(at)
  assert(numel(layouts)<256,'SegmentAudit:Layouts','An independent segmented audit constraint refused.');at=numel(layouts)+1;
  layouts{at}=struct('schema_C1',C1ScientificDigest_v3(schema),'schema',{schema});
 end
 ids(i)=uint16(at);
 value=struct('mode',samples(i).mode,'source',samples(i).source,'guard_enabled',samples(i).guard_enabled,'guard_directions',samples(i).guard_directions);
 digest=C1ScientificDigest_v3(value);at=find(strcmp(groupHashes,digest));
 if isempty(at)
  assert(numel(groups)<256,'SegmentAudit:Groups','An independent segmented audit constraint refused.');at=numel(groups)+1;groupHashes{at}=digest;
  groups{at}=struct('literal_values',value,'C1',digest,'record_count',0,'first_index',i,'last_index',i);
 else,assert(isscalar(at));mustEqual(groups{at}.literal_values,value,'SegmentAudit:Groups');end
 groupIDs(i)=uint16(at);groups{at}.record_count=groups{at}.record_count+1;groups{at}.last_index=i;
end
starts=find([true;diff(double(ids))~=0]);ends=[starts(2:end)-1;N];S=numel(starts);assert(S<=256,'SegmentAudit:Segments','An independent segmented audit constraint refused.');
mustEqual(core.complete_schema_variants,variants,'SegmentAudit:Variants');mustEqual(core.layouts,layouts,'SegmentAudit:Layouts');
mustEqual(core.record_layout_indices,ids,'SegmentAudit:Layouts');mustEqual(core.segment_ranges,uint32([starts,ends]),'SegmentAudit:Partition');
mustEqual(core.mode_source_enabled_direction_groups,groups,'SegmentAudit:Groups');mustEqual(core.record_group_indices,groupIDs,'SegmentAudit:Groups');
assert(iscell(core.segments)&&isequal(size(core.segments),[S,1])&&iscell(core.boundary_views)&&isequal(size(core.boundary_views),[max(0,S-1),1]),'SegmentAudit:Partition','An independent segmented audit constraint refused.');
reasons=zeros(N,1,'uint16');segmentChecks=cell(S,1);segmentNodes=1;candidateCount=0;minimumCandidates={};
for s=1:S
 context.check();entry=core.segments{s};assert(isstruct(entry)&&isscalar(entry)&& ...
  isequal(fieldnames(entry),{'first_index';'last_index';'layout_index';'uniform_core'}),'SegmentAudit:SegmentSchema','An independent segmented audit constraint refused.');
 mustEqual(entry.first_index,starts(s),'SegmentAudit:Partition');mustEqual(entry.last_index,ends(s),'SegmentAudit:Partition');
 mustEqual(entry.layout_index,double(ids(starts(s))),'SegmentAudit:Partition');
 checked=AuditDiagnosticSampleTape_v3(samples(starts(s):ends(s)),entry.uniform_core,layouts{double(ids(starts(s)))}.schema,context);
 segmentChecks{s}=checked;segmentNodes=segmentNodes+checked.independent_schema_nodes-1;
 original=starts(s)-1+entry.uniform_core.selected_original_indices;reasons(original)=bitor(reasons(original),uint16(1));
 candidateCount=candidateCount+numel(entry.uniform_core.Hermite_candidate_intervals);
 minimumCandidates=appendMinimums(minimumCandidates,entry.uniform_core,groups,'segment',s,starts(s)-1,samples,context);
end
assert(segmentNodes==nodes&&nodes<=4000000,'SegmentAudit:CanonicalCapacity','An independent segmented audit constraint refused.');
boundaryChecks=cell(max(0,S-1),1);derivedNodes=0;
for b=1:S-1
 context.check();left=ends(b);right=starts(b+1);entry=core.boundary_views{b};sameGroup=groupIDs(left)==groupIDs(right);
 expectedNames={'left_index';'right_index';'same_typed_group';'full_original_endpoint_C1';'critical_only_calculation_view_created'; ...
  'calculation_view_is_original_tape';'auxiliary_replacements';'view_schema';'view_core'};
 assert(isstruct(entry)&&isscalar(entry)&&isequal(fieldnames(entry),expectedNames),'SegmentAudit:BoundarySchema','An independent segmented audit constraint refused.');
 mustEqual(entry.left_index,left,'SegmentAudit:Boundary');mustEqual(entry.right_index,right,'SegmentAudit:Boundary');
 mustEqual(entry.same_typed_group,sameGroup,'SegmentAudit:Boundary');
 endpoints={C1ScientificDigest_v3(samples(left)),C1ScientificDigest_v3(samples(right))};
 mustEqual(entry.full_original_endpoint_C1,endpoints,'SegmentAudit:Boundary');
 mustEqual(entry.critical_only_calculation_view_created,logical(sameGroup),'SegmentAudit:Boundary');
 mustEqual(entry.calculation_view_is_original_tape,false,'SegmentAudit:Boundary');
 replacements=struct('physical_admissibility',struct(),'axial_forces',[],'energy',[],'diagnostic_error','');
 mustEqual(entry.auxiliary_replacements,replacements,'SegmentAudit:Boundary');
 neighbors=unique([left-1;left;right;right+1]);neighbors=neighbors(neighbors>=1&neighbors<=N);reasons(neighbors)=bitor(reasons(neighbors),uint16(2));
 if sameGroup
  calculation=samples([left,right]);
  for j=1:2
   calculation(j).physical_admissibility=struct();calculation(j).axial_forces=[];
   calculation(j).energy=[];calculation(j).diagnostic_error='';
  end
  [schema,~,~]=inspect(calculation(1),'sample_diagnostics',0,context);
  mustEqual(entry.view_schema,schema,'SegmentAudit:Boundary');
  checked=AuditDiagnosticSampleTape_v3(calculation,entry.view_core,schema,context);derivedNodes=derivedNodes+checked.independent_schema_nodes;
  boundaryChecks{b}=checked;candidateCount=candidateCount+numel(entry.view_core.Hermite_candidate_intervals);
  minimumCandidates=appendMinimums(minimumCandidates,entry.view_core,groups,'boundary_view',b,left-1,samples,context);
 else
  mustEqual(entry.view_schema,{},'SegmentAudit:Boundary');mustEqual(entry.view_core,struct(),'SegmentAudit:Boundary');
  boundaryChecks{b}=struct('different_original_typed_groups',true,'calculation_view_checked_absent',true);
 end
end
assert(candidateCount<=20000,'SegmentAudit:HermiteCapacity','An independent segmented audit constraint refused.');
% Derive complete fixed-layout statistics directly from all original records.
numeric={};text={};paths=cellfun(@(v)v.definition.path,variants,'UniformOutput',false);
for j=1:numel(variants)
 context.check();definition=variants{j}.definition;
 if variants{j}.occurrences~=N||sum(strcmp(paths,definition.path))~=1,continue,end
 if numericClass(definition.class)
  numeric{end+1}=batchNumeric(samples,definition,groupIDs,numel(groups),context); %#ok<AGROW>
 elseif ismember(definition.class,{'char','string'})
  values=cell(N,1);for i=1:N,values{i}=readOriginalPath(samples(i),definition.path);end
  changes=0;for i=2:N,changes=changes+~isequaln(values{i},values{i-1});end
  text{end+1}=struct('path',definition.path,'class',definition.class,'shape',definition.shape, ...
   'first_value',values{1},'last_value',values{end},'change_count',changes); %#ok<AGROW>
 end
end
mustEqual(core.global_fixed_layout_numeric_statistics,numeric,'SegmentAudit:GlobalNumeric');
mustEqual(core.global_fixed_layout_text_statistics,text,'SegmentAudit:GlobalText');
minimums=chooseMinimums(minimumCandidates,groups);mustEqual(core.global_Hermite_group_minimum_references,minimums,'SegmentAudit:GlobalHermite');
policy=struct('schema','original-endpoint-rounding-envelope-earliest-reference-v1','coefficient_epsilon_factor',4096, ...
 'equivalence_rule','candidate_lower_bound_le_minimum_upper_bound','tie_break','earliest_global_left_index', ...
 'selected_minimum_value_is_literal_embedded_witness',true,'strict_physical_minimum_ordering_claimed',false);
mustEqual(core.global_Hermite_minimum_reference_policy,policy,'SegmentAudit:GlobalHermitePolicy');
selected=find(reasons~=0);mustEqual(core.selected_original_indices,selected,'SegmentAudit:Selection');
mustEqual(core.selected_index_reason_bits,reasons(selected),'SegmentAudit:Selection');
mustEqual(core.reason_bit_dictionary,struct('uniform_segment_selection',1,'schema_boundary_and_neighbors',2),'SegmentAudit:Selection');
mustEqual(core.selected_complete_original_records,samples(selected),'SegmentAudit:OriginalRecords');
digests=cell(numel(selected),1);for i=1:numel(selected),context.check();digests{i}=C1ScientificDigest_v3(samples(selected(i)));end
mustEqual(core.selected_original_record_C1,digests,'SegmentAudit:OriginalRecords');
mustEqual(core.original_class,'struct','SegmentAudit:Identity');mustEqual(core.original_shape,size(samples),'SegmentAudit:Identity');
mustEqual(core.original_field_order,fields,'SegmentAudit:Identity');mustEqual(core.original_record_count,N,'SegmentAudit:Identity');
whole=C1ScientificDigest_v3(samples);mustEqual(core.original_tape_C1,whole,'SegmentAudit:Identity');
for name={'auxiliary_shape_variants_are_not_padded_or_normalized','per_layout_statistics_and_missingness_remain_explicit', ...
 'boundary_calculation_views_are_not_original_records','original_full_boundary_records_retained'}
 mustEqual(core.(name{1}),true,'SegmentAudit:Claims');
end
mustEqual(core.full_original_tape_reconstruction_or_physical_root_certificate_claimed,false,'SegmentAudit:Claims');
limits=struct('canonical_nodes',4000000,'retained_nodes',2000000,'depth',128,'records',20000, ...
 'layouts',256,'segments',256,'schema_variants',4096,'typed_groups',256,'Hermite_candidates',20000);
mustEqual(core.limits,limits,'SegmentAudit:Limits');
audit=struct('schema','independent-diagnostic-sample-tape-schema-segments-audit-v1','passed',true, ...
 'complete_original_record_count',N,'original_tape_C1',whole,'selected_core_C1',C1ScientificDigest_v3(core), ...
 'layout_count',numel(layouts),'segment_count',S,'schema_variant_count',numel(variants), ...
 'independent_canonical_nodes',nodes,'segment_validation_nodes_after_shared_root_charge',segmentNodes, ...
 'maximum_original_depth',deepest,'derived_boundary_view_nodes_separate',derivedNodes, ...
 'whole_tape_Hermite_candidate_count',candidateCount,'selected_original_record_count',numel(selected), ...
 'segment_checks',{segmentChecks},'boundary_checks',{boundaryChecks}, ...
 'partition_variants_typed_groups_global_statistics_and_selected_records_independently_derived',true, ...
 'global_minimum_choices_use_independently_recomputed_original_endpoint_rounding_envelopes',true, ...
 'literal_selected_witness_values_verified_by_unchanged_uniform_checker',true,'global_minimum_reference_policy',policy, ...
 'producer_or_producer_helpers_called_to_generate_expectations',false,'old_uniform_checker_used',true, ...
 'new_model_flow_guard_reset_map_or_root_calls',0,'scientific_source_retirement_authorized',false,'run_context',context.snapshot());
context.check();
end
function [rows,nodes,deepest]=inspect(value,path,depth,c,previousNodes)
if nargin<5,previousNodes=0;end
assert(depth<=128&&previousNodes<4000000,'SegmentAudit:Depth','An independent segmented audit constraint refused.');if mod(previousNodes,512)==0,c.check();end
cls=builtin('class',value);shape=builtin('size',value);fields={};realness=[];
assert(numericClass(cls)||ismember(cls,{'char','string','struct','cell'}),'SegmentAudit:Opaque','An independent segmented audit constraint refused.');
if numericClass(cls),assert(isreal(value)&&~issparse(value),'SegmentAudit:Numeric','An independent segmented audit constraint refused.');realness=true;
elseif strcmp(cls,'struct'),fields=fieldnames(value);end
rows={struct('path',path,'class',cls,'shape',shape,'real',realness,'field_order',{fields})};nodes=1;deepest=depth;
if strcmp(cls,'struct')
 for i=1:builtin('numel',value)
  for j=1:numel(fields)
   [child,count,d]=inspect(value(i).(fields{j}),sprintf('%s(%d).%s',path,i,fields{j}),depth+1,c,previousNodes+nodes);
   rows=[rows,child];nodes=nodes+count;deepest=max(deepest,d);assert(numel(rows)<=4096,'SegmentAudit:Schema','An independent segmented audit constraint refused.'); %#ok<AGROW>
  end
 end
elseif strcmp(cls,'cell')
 for i=1:builtin('numel',value)
  [child,count,d]=inspect(value{i},sprintf('%s{%d}',path,i),depth+1,c,previousNodes+nodes);
  rows=[rows,child];nodes=nodes+count;deepest=max(deepest,d);assert(numel(rows)<=4096,'SegmentAudit:Schema','An independent segmented audit constraint refused.'); %#ok<AGROW>
 end
end
end
function out=batchNumeric(samples,definition,ids,G,c)
N=numel(samples);first=readOriginalPath(samples(1),definition.path);K=numel(first);values=zeros(K,N,'like',first);
for i=1:N,c.check();v=readOriginalPath(samples(i),definition.path);values(:,i)=v(:);end
finite=isfinite(values);minimum=zeros(K,1,'like',first);maximum=minimum;imin=zeros(K,1,'uint32');imax=imin;
for k=1:K
 at=find(finite(k,:));if isempty(at),continue,end
 lo=min(values(k,at));hi=max(values(k,at));a=at(find(values(k,at)==lo,1));b=at(find(values(k,at)==hi,1));
 minimum(k)=values(k,a);maximum(k)=values(k,b);imin(k)=uint32(a);imax(k)=uint32(b);
end
kind=zeros(K,N,'uint8');kind(isnan(values))=1;kind(isinf(values)&values>0)=2;kind(isinf(values)&values<0)=3;
nf=cell(1,G);
for g=1:G
 counts=zeros(K,3);runs=counts;firstIndex=zeros(K,3,'uint32');lastIndex=firstIndex;
 for k=1:K
  for type=1:3
   locations=find(kind(k,:)==type&reshape(ids==g,1,[]));counts(k,type)=numel(locations);
   if isempty(locations),continue,end
   firstIndex(k,type)=uint32(locations(1));lastIndex(k,type)=uint32(locations(end));
   % A run is contiguous in original order and within one typed group.
   for at=reshape(locations,1,[])
    if at==1||ids(at-1)~=g||kind(k,at-1)~=type,runs(k,type)=runs(k,type)+1;end
   end
  end
 end
 nf{g}=struct('group',g,'kind_counts',counts,'run_counts',runs,'first_indices',firstIndex,'last_indices',lastIndex);
end
out=struct('path',definition.path,'class',definition.class,'original_shape',definition.shape, ...
 'has_finite',any(finite,2),'finite_count',sum(finite,2),'finite_min',minimum,'finite_max',maximum, ...
 'earliest_min_index',imin,'earliest_max_index',imax,'nonfinite_groups',{nf});
end
function out=appendMinimums(out,uniform,groups,kind,index,offset,samples,c)
for i=1:numel(uniform.minimum_Hermite_interval_per_guard_group)
 witness=uniform.minimum_Hermite_interval_per_guard_group{i};local=uniform.mode_source_enabled_direction_groups{witness.group};
 g=find(cellfun(@(v)strcmp(v.C1,local.C1),groups));assert(isscalar(g));mustEqual(groups{g}.literal_values,local.literal_values,'SegmentAudit:GlobalHermite');
 reference=struct('group',g,'guard',witness.guard,'left_index',witness.left_index+offset,'right_index',witness.right_index+offset, ...
  'minimum_value',witness.minimum_value,'origin_kind',kind,'origin_index',index,'local_witness_index',i);
 [minimum,bound]=originalMinimum(samples(reference.left_index),samples(reference.right_index),reference.guard,c);
 assert(numel(out)<20000,'SegmentAudit:MinimumCapacity','An independent segmented audit constraint refused.');
 out{end+1}=struct('reference',reference,'independent_minimum',minimum,'bound',bound); %#ok<AGROW>
end
end
function out=chooseMinimums(candidates,groups)
out={};if isempty(candidates),return,end
locations=cellfun(@(v)v.reference.left_index,candidates);[~,order]=sort(locations);candidates=candidates(order);
for g=1:numel(groups)
 for guard=1:numel(groups{g}.literal_values.guard_enabled)
  at=find(cellfun(@(v)v.reference.group==g&&v.reference.guard==guard,candidates));if isempty(at),continue,end
  values=cellfun(@(v)v.independent_minimum,candidates(at));bounds=cellfun(@(v)v.bound,candidates(at));
  upper=min(values+bounds);eligible=find(values-bounds<=upper);assert(~isempty(eligible),'SegmentAudit:GlobalHermite','An independent segmented audit constraint refused.');
  out{end+1}=candidates{at(eligible(1))}.reference; %#ok<AGROW>
 end
end
end
function [minimum,bound]=originalMinimum(left,right,guard,c)
c.check();h=right.time-left.time;assert(h>0,'SegmentAudit:GlobalHermite','An independent segmented audit constraint refused.');direction=right.guard_directions(guard);
y0=-direction*left.guard_values(guard);y1=-direction*right.guard_values(guard);
v0=-direction*left.guard_derivatives(guard);v1=-direction*right.guard_derivatives(guard);
coefficients=[2*(y0-y1)+h*(v0+v1),3*(y1-y0)-h*(2*v0+v1),h*v0,y0];
assert(all(isfinite(coefficients)),'SegmentAudit:GlobalHermite','An independent segmented audit constraint refused.');derivative=[3*coefficients(1),2*coefficients(2),coefficients(3)];
assert(all(isfinite(derivative)),'SegmentAudit:GlobalHermite','An independent segmented audit constraint refused.');first=find(derivative~=0,1);parameters=[0;1];
if ~isempty(first)
 polynomial=derivative(first:end);polynomial=polynomial/max(abs(polynomial));candidates=roots(polynomial);
 realCandidates=real(candidates(abs(imag(candidates))<=128*sqrt(eps)*max(1,abs(candidates))));
 realCandidates=realCandidates(realCandidates>0&realCandidates<1);parameters=unique([parameters;realCandidates(:)],'sorted');
end
values=polyval(coefficients,parameters);assert(all(isfinite(values)),'SegmentAudit:GlobalHermite','An independent segmented audit constraint refused.');minimum=min(values);
bound=4096*eps(max(1,max(abs(coefficients))));
end
function value=readOriginalPath(value,path)
prefix='sample_diagnostics';assert(startsWith(path,prefix),'SegmentAudit:Path','An independent segmented audit constraint refused.');tail=path(numel(prefix)+1:end);
tokens=regexp(tail,'\.[A-Za-z][A-Za-z0-9_]*|\([1-9][0-9]*\)|\{[1-9][0-9]*\}','match');assert(strcmp(strjoin(tokens,''),tail),'SegmentAudit:Path','An independent segmented audit constraint refused.');
for i=1:numel(tokens)
 token=tokens{i};if token(1)=='.',value=value.(token(2:end));elseif token(1)=='(',value=value(str2double(token(2:end-1)));else,value=value{str2double(token(2:end-1))};end
end
end
function validateCritical(x)
assert(strcmp(builtin('class',x.source),'char')&&isrow(x.source)&&strcmp(builtin('class',x.diagnostic_error),'char'),'SegmentAudit:Critical','An independent segmented audit constraint refused.');
for name={'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'}
 v=x.(name{1});assert(numericClass(builtin('class',v))&&isreal(v)&&~issparse(v),'SegmentAudit:Critical','An independent segmented audit constraint refused.');
end
assert(strcmp(builtin('class',x.time),'double')&&strcmp(builtin('class',x.guard_values),'double')&& ...
 strcmp(builtin('class',x.guard_derivatives),'double')&&strcmp(builtin('class',x.guard_directions),'double')&& ...
 isscalar(x.time)&&isfinite(x.time)&&all(isfinite(x.state(:)))&&all(isfinite(x.mode(:)))&& ...
 islogical(x.guard_enabled)&&iscolumn(x.guard_enabled)&&numel(x.guard_enabled)>=1&&numel(x.guard_enabled)<=64&& ...
 isequal(size(x.guard_values),size(x.guard_derivatives),size(x.guard_directions),size(x.guard_enabled))&& ...
 all(isfinite(x.guard_directions(:)))&&all(ismember(x.guard_directions(:),[-1,1]))&& ...
 all(isfinite(x.guard_values(x.guard_enabled)))&&all(isfinite(x.guard_derivatives(x.guard_enabled))),'SegmentAudit:Critical','An independent segmented audit constraint refused.');
end
function plain(value,maximum,c)
stack={struct('value',{value},'depth',0)};nodes=0;
while ~isempty(stack)
 item=stack{end};stack(end)=[];nodes=nodes+1;assert(nodes<=maximum&&item.depth<=128,'SegmentAudit:CoreCapacity','An independent segmented audit constraint refused.');if mod(nodes,512)==0,c.check();end
 cls=builtin('class',item.value);assert(numericClass(cls)||ismember(cls,{'char','string','struct','cell'}),'SegmentAudit:CoreOpaque','An independent segmented audit constraint refused.');
 if numericClass(cls),assert(isreal(item.value)&&~issparse(item.value),'SegmentAudit:CoreOpaque','An independent segmented audit constraint refused.');
 elseif strcmp(cls,'struct')
  names=fieldnames(item.value);for i=1:builtin('numel',item.value),for j=1:numel(names),stack{end+1}=struct('value',{item.value(i).(names{j})},'depth',item.depth+1);end,end %#ok<AGROW>
 elseif strcmp(cls,'cell'),for i=1:builtin('numel',item.value),stack{end+1}=struct('value',{item.value{i}},'depth',item.depth+1);end %#ok<AGROW>
 end
end
end
function yes=numericClass(cls),yes=ismember(cls,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'});end
function mustEqual(a,b,identifier),assert(isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b)),identifier,'An independently derived exact value differs.');end
