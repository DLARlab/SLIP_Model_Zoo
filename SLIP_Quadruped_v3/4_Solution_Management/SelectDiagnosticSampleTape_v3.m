function [core,audit]=SelectDiagnosticSampleTape_v3(samples,schemaRows,context)
% Complete registered plain tape -> extrema/boundaries and original records.
% The independent checker must derive its witnesses without this selector.
assert(isa(context,'NumericalRunContext_v3'));context.check();
assert(strcmp(builtin('class',samples),'struct')&&iscolumn(samples)&&numel(samples)>=1&&numel(samples)<=20000, ...
 'DiagnosticTape:Records','Use one finite nonempty column of registered sample records.');
assert(iscell(schemaRows)&&numel(schemaRows)>=12&&numel(schemaRows)<=4096,'DiagnosticTape:Registry','A finite complete schema is required.');
N=numel(samples);registered=containers.Map('KeyType','char','ValueType','double');counts=zeros(size(schemaRows));
numericStats=cell(size(schemaRows));textStats=cell(size(schemaRows));previousNumericKinds=cell(size(schemaRows));
for rowIndex=1:numel(schemaRows)
 row=schemaRows{rowIndex};assert(isstruct(row)&&isscalar(row)&&all(isfield(row,{'path','class','shape','real','field_order'})));
 assert(ischar(row.path)&&isrow(row.path)&&~isKey(registered,row.path));registered(row.path)=rowIndex;
end
expected={'time';'source';'state';'mode';'guard_values';'guard_directions';'guard_derivatives'; ...
 'guard_enabled';'physical_admissibility';'axial_forces';'energy';'diagnostic_error'};
assert(isequal(fieldnames(samples),expected),'DiagnosticTape:Fields','The complete twelve-field order is required.');
reasonBits=zeros(N,1,'uint16');reasonBits([1,N])=uint16(1);inputNodes=1;maximumDepth=0;
groups={};groupLookup=containers.Map('KeyType','char','ValueType','double');groupIndices=zeros(N,1,'uint16');
previousGroup=0;previousGrouping=struct();previousGroupingC1='';previousRecord=struct();hermiteRows={};minimumRows={};intervalCounts=zeros(1,3);
for sourceIndex=1:N
 context.check();sample=samples(sourceIndex);critical(sample);
 grouping=struct('mode',sample.mode,'source',sample.source,'guard_enabled',sample.guard_enabled,'guard_directions',sample.guard_directions);
 groupDigest=C1ScientificDigest_v3(grouping);
 if sourceIndex==1||~isequaln(grouping,previousGrouping)||~strcmp(groupDigest,previousGroupingC1)
  if isKey(groupLookup,groupDigest),currentGroup=groupLookup(groupDigest);
  else
   assert(numel(groups)<256,'DiagnosticTape:Groups','Too many recorded mode/source/enabled/direction groups remain HOLD.');
   currentGroup=numel(groups)+1;groupLookup(groupDigest)=currentGroup;
   groups{currentGroup}=struct('literal_values',grouping,'C1',groupDigest,'record_count',0,'first_index',sourceIndex,'last_index',sourceIndex);
   minimumRows{currentGroup}=cell(numel(sample.guard_values),1);
  end
  if sourceIndex>1,mark(sourceIndex,2,true);end
 else,currentGroup=previousGroup;end
 groupIndices(sourceIndex)=uint16(currentGroup);groupRow=groups{currentGroup};groupRow.record_count=groupRow.record_count+1;groupRow.last_index=sourceIndex;groups{currentGroup}=groupRow;
 walk(sample,'sample_diagnostics',0,sourceIndex,currentGroup);
 if ~isempty(sample.diagnostic_error),mark(sourceIndex,4,true);end
 if sourceIndex>1
  if currentGroup~=previousGroup,intervalCounts(1)=intervalCounts(1)+1;
  elseif sample.time<=previousRecord.time
   intervalCounts(2)=intervalCounts(2)+1;mark([sourceIndex-1,sourceIndex],256,true);
   addHermite(struct('left_index',sourceIndex-1,'right_index',sourceIndex,'group',currentGroup,'guard',0, ...
    'resolved',false,'frontier','nonincreasing_recorded_time','left_time',previousRecord.time,'right_time',sample.time));
  else
   intervalCounts(3)=intervalCounts(3)+1;h=sample.time-previousRecord.time;
   for guardIndex=1:numel(sample.guard_values)
    if ~sample.guard_enabled(guardIndex),continue,end
    direction=sample.guard_directions(guardIndex);c0=-direction*previousRecord.guard_values(guardIndex);c1=-direction*sample.guard_values(guardIndex);
    d0=-direction*previousRecord.guard_derivatives(guardIndex);d1=-direction*sample.guard_derivatives(guardIndex);
    coefficients=[2*(c0-c1)+h*(d0+d1),3*(c1-c0)-h*(2*d0+d1),h*d0,c0];
    [parameters,values]=stationary(coefficients);[minimumValue,minAt]=min(values);minimumParameter=parameters(minAt);
    roundingBound=64*eps(max(1,max(abs(coefficients))));
    witness=struct('left_index',sourceIndex-1,'right_index',sourceIndex,'group',currentGroup,'guard',guardIndex, ...
     'resolved',true,'frontier','','left_time',previousRecord.time,'right_time',sample.time,'recorded_direction',direction, ...
     'directional_clearance_coefficients',coefficients,'candidate_parameters',parameters,'candidate_values',values, ...
     'minimum_parameter',minimumParameter,'minimum_value',minimumValue,'retention_threshold',1e-8, ...
     'IEEE_rounding_retention_margin',roundingBound,'physical_crossing_or_dense_trajectory_certificate_claimed',false);
    minima=minimumRows{currentGroup};old=minima{guardIndex};
    if isempty(old)||minimumValue<old.minimum_value,minima{guardIndex}=witness;minimumRows{currentGroup}=minima;end
    if minimumValue<=1e-8+roundingBound,mark([sourceIndex-1,sourceIndex],32,false);addHermite(witness);end
   end
  end
 end
 previousGroup=currentGroup;previousGrouping=grouping;previousGroupingC1=groupDigest;
 previousRecord=struct('time',sample.time,'guard_values',sample.guard_values,'guard_derivatives',sample.guard_derivatives);
end
assert(all(counts==N),'DiagnosticTape:Coverage','Every registered uniform schema row must occur once per original record.');
for rowIndex=1:numel(numericStats)
 if isempty(numericStats{rowIndex}),continue,end
 stats=numericStats{rowIndex};mark(double(stats.earliest_min_index(stats.has_finite)),8,false);mark(double(stats.earliest_max_index(stats.has_finite)),8,false);
 for groupIndex=1:numel(stats.nonfinite_groups)
  if isempty(stats.nonfinite_groups{groupIndex}),continue,end
  nf=stats.nonfinite_groups{groupIndex};
  for kindIndex=1:3,mark(double(nf.first_indices(:,kindIndex)),16,false);mark(double(nf.last_indices(:,kindIndex)),16,false);end
 end
 numericStats{rowIndex}=stats;
end
flatMinima={};
for groupIndex=1:numel(minimumRows)
 for guardIndex=1:numel(minimumRows{groupIndex})
  witness=minimumRows{groupIndex}{guardIndex};if isempty(witness),continue,end
  mark([witness.left_index,witness.right_index],64,false);flatMinima{end+1}=witness; %#ok<AGROW>
 end
end
selected=find(reasonBits~=0);retained=samples(selected);retainedDigests=cell(numel(selected),1);
for retainedIndex=1:numel(selected),context.check();retainedDigests{retainedIndex}=C1ScientificDigest_v3(retained(retainedIndex));end
numericStats=numericStats(~cellfun(@isempty,numericStats));textStats=textStats(~cellfun(@isempty,textStats));
context.check();originalDigest=C1ScientificDigest_v3(samples);context.check();
core=struct('schema','registered-diagnostic-sample-tape-extrema-boundaries-v1','original_class',class(samples),'original_shape',size(samples), ...
 'original_field_order',{fieldnames(samples)},'original_record_count',N,'original_tape_C1',originalDigest, ...
 'complete_registered_schema',{schemaRows},'schema_row_occurrence_counts',counts,'numeric_leaf_statistics',{numericStats}, ...
 'text_leaf_change_statistics',{textStats},'mode_source_enabled_direction_groups',{groups},'record_group_indices',groupIndices, ...
 'selected_original_indices',selected,'selected_index_reason_bits',reasonBits(selected),'selected_complete_original_records',retained, ...
 'selected_original_record_C1',{retainedDigests},'diagnostic_Hermite_threshold',1e-8,'Hermite_candidate_intervals',{hermiteRows}, ...
 'minimum_Hermite_interval_per_guard_group',{flatMinima},'skipped_changed_group_intervals',intervalCounts(1), ...
 'nonincreasing_time_frontiers',intervalCounts(2),'resolved_same_group_intervals',intervalCounts(3), ...
 'nonfinite_kind_order',{{'NaN','positive_Inf','negative_Inf'}}, ...
 'reason_bit_dictionary',struct('first_last',1,'group_boundary',2,'diagnostic_error',4,'finite_extremum',8, ...
 'nonfinite_example_or_transition',16,'Hermite_threshold_candidate',32,'Hermite_group_minimum',64,'text_value_change',128,'unresolved_time',256), ...
 'undefined_extrema_values_are_explicit_zero_placeholders_only_when_has_finite_false',true, ...
 'full_original_tape_reconstruction_or_physical_root_certificate_claimed',false, ...
 'all_non_tape_scientific_fields_are_outside_this_value_operation',true);
audit=struct('schema','registered-diagnostic-sample-tape-selector-implementation-observation-v1', ...
 'visited_one_canonical_tape_validation_nodes',inputNodes,'maximum_observed_depth',maximumDepth,'complete_input_records',N, ...
 'selected_original_record_count',numel(selected),'no_size_based_index_truncation',true,'validation_capacity',4000000, ...
 'public_retained_projection_capacity_unchanged',2000000,'new_model_flow_guard_reset_map_or_root_calls',0, ...
 'independent_audit_or_scientific_retirement_inferred',false);

 function walk(walkValue,walkPath,walkDepth,walkSource,walkGroup)
  inputNodes=inputNodes+1;maximumDepth=max(maximumDepth,walkDepth);
  assert(inputNodes<=4000000&&walkDepth<=128,'DiagnosticTape:Capacity','The one canonical tape validation budget is binding.');
  if mod(inputNodes,512)==0,context.check();end
  assert(isKey(registered,walkPath),'DiagnosticTape:UnknownPath','An unregistered nested path remains HOLD: %s.',walkPath);
  walkAt=registered(walkPath);walkExpected=schemaRows{walkAt};walkClass=builtin('class',walkValue);walkFields={};walkReal=[];
  walkNumeric=ismember(walkClass,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'});
  assert(walkNumeric||ismember(walkClass,{'char','string','struct','cell'}),'DiagnosticTape:Opaque','Unknown objects/callbacks remain HOLD.');
  if walkNumeric,assert(~issparse(walkValue)&&isreal(walkValue),'DiagnosticTape:Numeric','Sparse or complex diagnostic leaves remain HOLD.');walkReal=true;
  elseif strcmp(walkClass,'struct'),walkFields=fieldnames(walkValue);end
  assert(strcmp(walkClass,walkExpected.class)&&isequal(size(walkValue),walkExpected.shape)&& ...
   isequal(walkFields,walkExpected.field_order)&&isequal(walkReal,walkExpected.real),'DiagnosticTape:Schema','The declared complete class/shape/field order changed at %s.',walkPath);
  counts(walkAt)=counts(walkAt)+1;
  if walkNumeric,updateNumeric(walkValue(:),walkAt,walkPath,walkSource,walkGroup);
  elseif ismember(walkClass,{'char','string'})
   walkText=textStats{walkAt};
   if isempty(walkText),walkText=struct('path',walkPath,'class',walkClass,'shape',size(walkValue),'first_value',walkValue,'last_value',walkValue,'change_count',0);
   elseif ~isequaln(walkText.last_value,walkValue),walkText.change_count=walkText.change_count+1;mark(walkSource,128,true);end
   walkText.last_value=walkValue;textStats{walkAt}=walkText;
  elseif strcmp(walkClass,'struct')
   for walkElement=1:numel(walkValue),for walkField=1:numel(walkFields)
    walk(walkValue(walkElement).(walkFields{walkField}),sprintf('%s(%d).%s',walkPath,walkElement,walkFields{walkField}),walkDepth+1,walkSource,walkGroup);
   end,end
  else
   for walkElement=1:numel(walkValue),walk(walkValue{walkElement},sprintf('%s{%d}',walkPath,walkElement),walkDepth+1,walkSource,walkGroup);end
  end
 end
 function updateNumeric(numberValue,numberAt,numberPath,numberSource,numberGroup)
  numberStats=numericStats{numberAt};numberCount=numel(numberValue);
  if isempty(numberStats)
   numberStats=struct('path',numberPath,'class',class(numberValue),'original_shape',schemaRows{numberAt}.shape, ...
    'has_finite',false(numberCount,1),'finite_count',zeros(numberCount,1),'finite_min',zeros(size(numberValue),'like',numberValue), ...
    'finite_max',zeros(size(numberValue),'like',numberValue),'earliest_min_index',zeros(numberCount,1,'uint32'), ...
    'earliest_max_index',zeros(numberCount,1,'uint32'),'nonfinite_groups',{{}});
  end
  numberFinite=isfinite(numberValue);numberMin=numberFinite&(~numberStats.has_finite|numberValue<numberStats.finite_min);
  numberMax=numberFinite&(~numberStats.has_finite|numberValue>numberStats.finite_max);
  numberStats.finite_min(numberMin)=numberValue(numberMin);numberStats.earliest_min_index(numberMin)=uint32(numberSource);
  numberStats.finite_max(numberMax)=numberValue(numberMax);numberStats.earliest_max_index(numberMax)=uint32(numberSource);
  numberStats.has_finite=numberStats.has_finite|numberFinite;numberStats.finite_count=numberStats.finite_count+double(numberFinite);
  numberKinds=zeros(numberCount,1,'uint8');numberKinds(isnan(numberValue))=1;numberKinds(isinf(numberValue)&numberValue>0)=2;numberKinds(isinf(numberValue)&numberValue<0)=3;
  if numel(numberStats.nonfinite_groups)<numberGroup||isempty(numberStats.nonfinite_groups{numberGroup})
   numberNF=struct('group',numberGroup,'kind_counts',zeros(numberCount,3),'run_counts',zeros(numberCount,3), ...
    'first_indices',zeros(numberCount,3,'uint32'),'last_indices',zeros(numberCount,3,'uint32'));
  else,numberNF=numberStats.nonfinite_groups{numberGroup};end
  numberPrevious=previousNumericKinds{numberAt};
  if isempty(numberPrevious),numberPrevious=zeros(numberCount,1,'uint8');end
  if numberSource>1&&any(numberKinds~=numberPrevious&(numberKinds>0|numberPrevious>0)),mark(numberSource,16,true);end
  for numberKind=1:3
   numberMask=numberKinds==numberKind;numberNF.kind_counts(:,numberKind)=numberNF.kind_counts(:,numberKind)+double(numberMask);
   numberStart=numberMask&(numberPrevious~=numberKind|previousGroup~=numberGroup);numberNF.run_counts(:,numberKind)=numberNF.run_counts(:,numberKind)+double(numberStart);
   numberFirst=numberMask&numberNF.first_indices(:,numberKind)==0;numberNF.first_indices(numberFirst,numberKind)=uint32(numberSource);
   numberNF.last_indices(numberMask,numberKind)=uint32(numberSource);
  end
  numberStats.nonfinite_groups{numberGroup}=numberNF;numericStats{numberAt}=numberStats;previousNumericKinds{numberAt}=numberKinds;
 end
 function mark(markIndices,markBit,markNeighbors)
  markIndices=reshape(double(markIndices),[],1);markIndices=markIndices(markIndices>=1&markIndices<=N);
  if markNeighbors,markIndices=unique([markIndices;markIndices-1;markIndices+1]);markIndices=markIndices(markIndices>=1&markIndices<=N);end
  reasonBits(markIndices)=bitor(reasonBits(markIndices),uint16(markBit));
 end
 function addHermite(witnessRow)
  assert(numel(hermiteRows)<20000,'DiagnosticTape:WitnessCapacity','Too many diagnostic Hermite witnesses remain HOLD; no index truncation is permitted.');
  hermiteRows{end+1}=witnessRow;
 end
end

function critical(sample)
numericClasses={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'};
for name={'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'}
 value=sample.(name{1});assert(ismember(builtin('class',value),numericClasses)&&~issparse(value)&&isreal(value),'DiagnosticTape:CriticalClass','Critical recorded channels must be dense real numeric/logical values.');
end
assert(isa(sample.time,'double')&&isa(sample.guard_values,'double')&&isa(sample.guard_derivatives,'double')&&isa(sample.guard_directions,'double'), ...
 'DiagnosticTape:CriticalDouble','Recorded time/guard/derivative/direction channels must be double; integer Hermite arithmetic is not registered.');
assert(isscalar(sample.time)&&isfinite(sample.time)&&all(isfinite(sample.state(:)))&&all(isfinite(sample.mode(:)))&& ...
 islogical(sample.guard_enabled)&&iscolumn(sample.guard_enabled)&&numel(sample.guard_enabled)>=1&&numel(sample.guard_enabled)<=64&& ...
 isequal(size(sample.guard_values),size(sample.guard_derivatives),size(sample.guard_directions),size(sample.guard_enabled))&& ...
 all(isfinite(sample.guard_directions(:)))&&all(ismember(sample.guard_directions(:),[-1,1]))&& ...
 all(isfinite(sample.guard_values(sample.guard_enabled)))&&all(isfinite(sample.guard_derivatives(sample.guard_enabled))), ...
 'DiagnosticTape:CriticalUnknown','Nonfinite critical state/time/enabled channels or unknown directions remain HOLD.');
assert(ischar(sample.source)&&isrow(sample.source)&&ischar(sample.diagnostic_error),'DiagnosticTape:Text','Use the registered source/error character fields.');
end
function [parameters,values]=stationary(coefficients)
assert(all(isfinite(coefficients)),'DiagnosticTape:HermiteOverflow','Nonfinite recorded polynomial coefficients remain HOLD.');
parameters=[0;1];scaled=[3*coefficients(1),2*coefficients(2),coefficients(3)];scale=max(abs(scaled));
assert(all(isfinite(scaled)),'DiagnosticTape:HermiteOverflow','Overflowed stationary-point coefficients remain HOLD.');
if scale>0
 scaled=scaled/scale;A=scaled(1);B=scaled(2);C=scaled(3);candidates=[];
 if A==0,if B~=0,candidates=-C/B;end
 else
  discriminant=B*B-4*A*C;
  if discriminant>=0
   signB=1;if B<0,signB=-1;end;q=-.5*(B+signB*sqrt(discriminant));
   if q==0,candidates=-B/(2*A);else,candidates=[q/A;C/q];end
  end
 end
 candidates=candidates(isfinite(candidates)&candidates>0&candidates<1);parameters=unique([parameters;candidates(:)],'sorted');
end
values=((coefficients(1)*parameters+coefficients(2)).*parameters+coefficients(3)).*parameters+coefficients(4);
assert(all(isfinite(values)),'DiagnosticTape:HermiteOverflow','Nonfinite diagnostic polynomial witnesses remain HOLD.');
end
