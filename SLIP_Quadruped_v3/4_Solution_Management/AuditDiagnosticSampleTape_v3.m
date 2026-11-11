function audit = AuditDiagnosticSampleTape_v3(samples, core, schemaRows, context)
%AUDITDIAGNOSTICSAMPLETAPE_V3 Independently check a selected diagnostic tape.
% Batch statistics are derived from the original records. This function does
% not call the selector or any selector helper, model, integrator or guard.
    assert(isa(context,'NumericalRunContext_v3')); context.check();
    assert(strcmp(builtin('class',samples),'struct') && iscolumn(samples) && ~isempty(samples) && numel(samples)<=20000, ...
        'TapeAudit:Input','Require one finite column of original records.');
    assert(strcmp(builtin('class',schemaRows),'cell') && numel(schemaRows)>=12 && numel(schemaRows)<=4096);
    plainValue(core,2000000,context);plainValue(schemaRows,100000,context);
    assert(strcmp(builtin('class',core),'struct') && isscalar(core) && strcmp(core.schema, ...
        'registered-diagnostic-sample-tape-extrema-boundaries-v1'),'TapeAudit:Core','Unknown core protocol.');
    coreFields={'schema','original_class','original_shape','original_field_order','original_record_count','original_tape_C1', ...
        'complete_registered_schema','schema_row_occurrence_counts','numeric_leaf_statistics','text_leaf_change_statistics', ...
        'mode_source_enabled_direction_groups','record_group_indices','selected_original_indices','selected_index_reason_bits', ...
        'selected_complete_original_records','selected_original_record_C1','diagnostic_Hermite_threshold','Hermite_candidate_intervals', ...
        'minimum_Hermite_interval_per_guard_group','skipped_changed_group_intervals','nonincreasing_time_frontiers', ...
        'resolved_same_group_intervals','nonfinite_kind_order','reason_bit_dictionary', ...
        'undefined_extrema_values_are_explicit_zero_placeholders_only_when_has_finite_false', ...
        'full_original_tape_reconstruction_or_physical_root_certificate_claimed','all_non_tape_scientific_fields_are_outside_this_value_operation'};
    assert(isequal(sort(fieldnames(core)),sort(coreFields(:))),'TapeAudit:Core','Unknown or missing core fields.');
    fields={'time';'source';'state';'mode';'guard_values';'guard_directions'; ...
        'guard_derivatives';'guard_enabled';'physical_admissibility';'axial_forces';'energy';'diagnostic_error'};
    assert(isequal(fieldnames(samples),fields),'TapeAudit:Schema','Original root fields changed.');
    N=numel(samples); R=numel(schemaRows); nodes=1; depthObserved=0;
    registry=containers.Map('KeyType','char','ValueType','double');
    counts=zeros(size(schemaRows)); matrices=cell(size(schemaRows)); texts=cell(size(schemaRows));
    numericRows=false(size(schemaRows)); textRows=false(size(schemaRows));
    for r=1:R
        s=schemaRows{r}; assert(isstruct(s)&&isscalar(s)&&all(isfield(s,{'path','class','shape','real','field_order'})));
        assert(ischar(s.path)&&isrow(s.path)&&~isKey(registry,s.path)); registry(s.path)=r;
    end
    ids=zeros(N,1,'uint16'); groups={}; groupValues={}; groupHashes={};
    required=false(N,9); required([1,N],1)=true;
    for i=1:N
        context.check(); x=samples(i); validateCritical(x); visit(x,'sample_diagnostics',0,i);
        g=struct('mode',x.mode,'source',x.source,'guard_enabled',x.guard_enabled,'guard_directions',x.guard_directions);
        gh=C1ScientificDigest_v3(g); at=find(strcmp(groupHashes,gh));
        if isempty(at)
            assert(numel(groups)<256,'TapeAudit:Groups','Group capacity exceeded.');
            at=numel(groups)+1; groupValues{at}=g; groupHashes{at}=gh;
            groups{at}=struct('literal_values',g,'C1',gh,'record_count',0,'first_index',i,'last_index',i);
        else
            assert(isscalar(at)&&isequaln(groupValues{at},g),'TapeAudit:Groups','Group identity is ambiguous.');
        end
        ids(i)=uint16(at); groups{at}.record_count=groups{at}.record_count+1; groups{at}.last_index=i;
        if i>1 && ids(i)~=ids(i-1), require(i,2,true); end
        if ~isempty(x.diagnostic_error), require(i,3,true); end
    end
    assert(all(counts==N),'TapeAudit:Schema','Every registered row must occur once per record.');
    mustEqual(core.original_class,'struct','TapeAudit:Identity');
    mustEqual(core.original_shape,size(samples),'TapeAudit:Identity');
    mustEqual(core.original_field_order,fields,'TapeAudit:Identity');
    mustEqual(core.original_record_count,N,'TapeAudit:Identity');
    mustEqual(core.complete_registered_schema,schemaRows,'TapeAudit:Schema');
    mustEqual(core.schema_row_occurrence_counts,counts,'TapeAudit:Schema');
    mustEqual(core.record_group_indices,ids,'TapeAudit:Groups');
    mustEqual(core.mode_source_enabled_direction_groups,groups,'TapeAudit:Groups');

    % Work component-by-component on complete batch columns, with native
    % integer/float types preserved and earliest ties resolved by source index.
    numberExpected=cell(size(schemaRows)); textExpected=cell(size(schemaRows));
    for r=1:R
        context.check(); s=schemaRows{r};
        if numericRows(r)
            a=matrices{r}; C=size(a,1); finite=isfinite(a);
            lo=zeros(C,1,'like',a); hi=lo; imin=zeros(C,1,'uint32'); imax=imin;
            for component=1:C
                valid=find(finite(component,:));
                if isempty(valid),continue;end
                values=a(component,valid); mn=min(values); mx=max(values);
                firstMin=valid(find(values==mn,1,'first')); firstMax=valid(find(values==mx,1,'first'));
                lo(component)=a(component,firstMin); hi(component)=a(component,firstMax);
                imin(component)=uint32(firstMin); imax(component)=uint32(firstMax);
            end
            require(double(imin(imin>0)),4,false); require(double(imax(imax>0)),4,false);
            kinds=zeros(C,N,'uint8'); kinds(isnan(a))=1;
            kinds(isinf(a)&a>0)=2; kinds(isinf(a)&a<0)=3;
            previous=[zeros(C,1,'uint8'),kinds(:,1:end-1)];
            changes=any(kinds~=previous & (kinds>0 | previous>0),1);
            changes(1)=false; require(find(changes),5,true);
            nf=cell(1,numel(groups));
            for g=1:numel(groups)
                inGroup=reshape(ids==g,1,[]); first=zeros(C,3,'uint32'); last=first;
                kindCounts=zeros(C,3); runs=kindCounts;
                samePrevious=[false,reshape(ids(1:end-1)==g,1,[])];
                for kind=1:3
                    mask=kinds==kind; kindCounts(:,kind)=sum(mask(:,inGroup),2);
                    starts=mask & (previous~=kind | ~samePrevious);
                    runs(:,kind)=sum(starts(:,inGroup),2);
                    for component=1:C
                        locations=find(mask(component,:) & inGroup);
                        if ~isempty(locations),first(component,kind)=uint32(locations(1));last(component,kind)=uint32(locations(end));end
                    end
                end
                require(double(first(first>0)),5,false); require(double(last(last>0)),5,false);
                nf{g}=struct('group',g,'kind_counts',kindCounts,'run_counts',runs,'first_indices',first,'last_indices',last);
            end
            numberExpected{r}=struct('path',s.path,'class',s.class,'original_shape',s.shape, ...
                'has_finite',any(finite,2),'finite_count',sum(finite,2),'finite_min',lo,'finite_max',hi, ...
                'earliest_min_index',imin,'earliest_max_index',imax,'nonfinite_groups',{nf});
        elseif textRows(r)
            values=texts{r}; changed=false(N,1);
            for i=2:N,changed(i)=~isequaln(values{i-1},values{i});end
            require(find(changed),8,true);
            textExpected{r}=struct('path',s.path,'class',s.class,'shape',s.shape, ...
                'first_value',values{1},'last_value',values{end},'change_count',sum(changed));
        end
    end
    mustEqual(core.numeric_leaf_statistics,numberExpected(numericRows),'TapeAudit:NumericStatistics');
    mustEqual(core.text_leaf_change_statistics,textExpected(textRows),'TapeAudit:TextStatistics');

    % Independently solve the derivative polynomial using MATLAB roots.
    % Original records and statistics are exact; independently recomputed
    % floating polynomial witnesses use an explicit small rounding allowance.
    expectedCandidates={}; minima=cell(1,numel(groups)); counters=zeros(1,3);
    for g=1:numel(groups),minima{g}=cell(numel(samples(1).guard_values),1);end
    for right=2:N
        context.check(); left=right-1; g=double(ids(right));
        if ids(left)~=ids(right),counters(1)=counters(1)+1;continue;end
        if samples(right).time<=samples(left).time
            counters(2)=counters(2)+1; require([left;right],9,true);
            expectedCandidates{end+1}=struct('left_index',left,'right_index',right,'group',g,'guard',0, ...
                'resolved',false,'frontier','nonincreasing_recorded_time', ...
                'left_time',samples(left).time,'right_time',samples(right).time); %#ok<AGROW>
            continue
        end
        counters(3)=counters(3)+1;
        for guard=1:numel(samples(right).guard_values)
            if ~samples(right).guard_enabled(guard),continue;end
            w=intervalMinimum(samples(left),samples(right),left,right,g,guard);
            old=minima{g}{guard};
            if isempty(old)||w.minimum_value<old.minimum_value,minima{g}{guard}=w;end
            if w.minimum_value<=1e-8+w.IEEE_rounding_retention_margin
                require([left;right],6,false);expectedCandidates{end+1}=w; %#ok<AGROW>
            end
        end
    end
    assert(numel(expectedCandidates)<=20000,'TapeAudit:Capacity','Candidate capacity exceeded.');
    checkWitnessList(core.Hermite_candidate_intervals,expectedCandidates);
    flat={};
    for g=1:numel(minima)
        for guard=1:numel(minima{g})
            w=minima{g}{guard};if isempty(w),continue;end
            require([w.left_index;w.right_index],7,false);flat{end+1}=w; %#ok<AGROW>
        end
    end
    checkWitnessList(core.minimum_Hermite_interval_per_guard_group,flat);
    mustEqual(core.skipped_changed_group_intervals,counters(1),'TapeAudit:Intervals');
    mustEqual(core.nonincreasing_time_frontiers,counters(2),'TapeAudit:Intervals');
    mustEqual(core.resolved_same_group_intervals,counters(3),'TapeAudit:Intervals');
    mustEqual(core.diagnostic_Hermite_threshold,1e-8,'TapeAudit:Intervals');
    mustEqual(core.nonfinite_kind_order,{'NaN','positive_Inf','negative_Inf'},'TapeAudit:NumericStatistics');
    dictionary=struct('first_last',1,'group_boundary',2,'diagnostic_error',4,'finite_extremum',8, ...
        'nonfinite_example_or_transition',16,'Hermite_threshold_candidate',32,'Hermite_group_minimum',64,'text_value_change',128,'unresolved_time',256);
    mustEqual(core.reason_bit_dictionary,dictionary,'TapeAudit:Selection');
    reason=zeros(N,1,'uint16');
    for bit=1:9,reason(required(:,bit))=bitor(reason(required(:,bit)),uint16(2^(bit-1)));end
    selected=find(reason~=0); mustEqual(core.selected_original_indices,selected,'TapeAudit:Selection');
    mustEqual(core.selected_index_reason_bits,reason(selected),'TapeAudit:Selection');
    mustEqual(core.selected_complete_original_records,samples(selected),'TapeAudit:OriginalRecords');
    digests=cell(numel(selected),1);
    for i=1:numel(selected),context.check();digests{i}=C1ScientificDigest_v3(samples(selected(i)));end
    mustEqual(core.selected_original_record_C1,digests,'TapeAudit:OriginalRecords');
    context.check(); original=C1ScientificDigest_v3(samples);
    mustEqual(core.original_tape_C1,original,'TapeAudit:Identity');
    assert(isequal(core.undefined_extrema_values_are_explicit_zero_placeholders_only_when_has_finite_false,true) && ...
        isequal(core.full_original_tape_reconstruction_or_physical_root_certificate_claimed,false) && ...
        isequal(core.all_non_tape_scientific_fields_are_outside_this_value_operation,true),'TapeAudit:Claims','Unsupported reconstruction or physics claim.');
    audit=struct('schema','independent-diagnostic-sample-tape-core-audit-v1','passed',true, ...
        'complete_original_record_count',N,'original_tape_C1',original,'selected_core_C1',C1ScientificDigest_v3(core), ...
        'selected_original_record_count',numel(selected),'independent_schema_nodes',nodes,'maximum_observed_depth',depthObserved, ...
        'numeric_statistics_and_nonfinite_runs_independently_derived',true, ...
        'group_text_boundary_and_complete_record_witnesses_checked',true, ...
        'Hermite_derivative_solver','Independent MATLAB roots, not selector stationary helper.', ...
        'Hermite_value_comparison_eps_factor',4096,'selector_or_selector_helpers_called',false, ...
        'new_model_flow_guard_reset_map_or_Root_calls',0,'scientific_source_retirement_authorized',false, ...
        'run_context',context.snapshot());

    function require(indices,bit,neighbors)
        indices=double(indices(:));indices=indices(indices>=1 & indices<=N);
        if neighbors,indices=[indices;indices-1;indices+1];indices=indices(indices>=1&indices<=N);end
        required(indices,bit)=true;
    end
    function visit(value,path,depth,record)
        nodes=nodes+1;depthObserved=max(depthObserved,depth);
        assert(nodes<=4000000&&depth<=128,'TapeAudit:Capacity','One canonical tape validation bound exceeded.');
        if mod(nodes,512)==0,context.check();end
        assert(isKey(registry,path),'TapeAudit:Schema','Unregistered original field.');
        row=registry(path);entrySchema=schemaRows{row};cls=builtin('class',value);order={};realness=[];
        numeric=ismember(cls,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'});
        assert(numeric||ismember(cls,{'char','string','struct','cell'}),'TapeAudit:Schema','Opaque original value.');
        if numeric,assert(isreal(value)&&~issparse(value),'TapeAudit:Schema','Sparse/complex original value.');realness=true;
        elseif isstruct(value),order=fieldnames(value);end
        assert(strcmp(cls,entrySchema.class)&&isequal(size(value),entrySchema.shape)&&isequal(order,entrySchema.field_order)&&isequal(realness,entrySchema.real), ...
            'TapeAudit:Schema','Original class, shape or field order differs.');
        counts(row)=counts(row)+1;
        if numeric
            numericRows(row)=true;
            if record==1,matrices{row}=zeros(numel(value),N,'like',value);end
            matrices{row}(:,record)=value(:);
        elseif ischar(value)||isstring(value)
            textRows(row)=true;if record==1,texts{row}=cell(N,1);end;texts{row}{record}=value;
        elseif isstruct(value)
            for element=1:numel(value)
                for f=1:numel(order),visit(value(element).(order{f}),sprintf('%s(%d).%s',path,element,order{f}),depth+1,record);end
            end
        else
            for element=1:numel(value),visit(value{element},sprintf('%s{%d}',path,element),depth+1,record);end
        end
    end
end

function validateCritical(x)
    assert(strcmp(builtin('class',x.source),'char')&&strcmp(builtin('class',x.diagnostic_error),'char'), ...
        'TapeAudit:Critical','Unknown source/error text class.');
    numericClasses={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical'};
    for name={'time','state','mode','guard_values','guard_directions','guard_derivatives','guard_enabled'}
        assert(ismember(builtin('class',x.(name{1})),numericClasses),'TapeAudit:Critical','Unknown critical recorded class.');
    end
    assert(isa(x.time,'double')&&isa(x.guard_values,'double')&&isa(x.guard_directions,'double')&&isa(x.guard_derivatives,'double'), ...
        'TapeAudit:Critical','Recorded time and Hermite inputs must be doubles.');
    assert((isnumeric(x.state)||islogical(x.state))&&(isnumeric(x.mode)||islogical(x.mode)));
    assert(isscalar(x.time)&&isreal(x.time)&&isfinite(x.time)&&isreal(x.state)&&all(isfinite(x.state(:)))&& ...
        isreal(x.mode)&&all(isfinite(x.mode(:)))&&islogical(x.guard_enabled)&&iscolumn(x.guard_enabled)&& ...
        numel(x.guard_enabled)>=1&&numel(x.guard_enabled)<=64&& ...
        isequal(size(x.guard_values),size(x.guard_directions),size(x.guard_derivatives),size(x.guard_enabled))&& ...
        all(isfinite(x.guard_directions(:)))&&all(ismember(x.guard_directions(:),[-1,1]))&& ...
        all(isfinite(x.guard_values(x.guard_enabled)))&&all(isfinite(x.guard_derivatives(x.guard_enabled)))&& ...
        ischar(x.source)&&isrow(x.source)&&ischar(x.diagnostic_error),'TapeAudit:Critical','Unresolved critical recorded values.');
end

function w=intervalMinimum(a,b,left,right,group,guard)
    h=b.time-a.time;d=b.guard_directions(guard);sign=-d;
    y0=sign*a.guard_values(guard);y1=sign*b.guard_values(guard);
    v0=sign*a.guard_derivatives(guard);v1=sign*b.guard_derivatives(guard);
    coefficients=[2*(y0-y1)+h*(v0+v1),3*(y1-y0)-h*(2*v0+v1),h*v0,y0];
    assert(all(isfinite(coefficients)),'TapeAudit:Intervals','Overflowed Hermite coefficients.');
    derivative=[3*coefficients(1),2*coefficients(2),coefficients(3)];
    assert(all(isfinite(derivative)),'TapeAudit:Intervals','Overflowed derivative coefficients.');
    first=find(derivative~=0,1);parameters=[0;1];
    if ~isempty(first)
        polynomial=derivative(first:end);polynomial=polynomial/max(abs(polynomial));
        rootsFound=roots(polynomial);
        rootsFound=real(rootsFound(abs(imag(rootsFound))<=128*sqrt(eps)*max(1,abs(rootsFound))));
        rootsFound=rootsFound(rootsFound>0&rootsFound<1);
        parameters=unique([parameters;rootsFound(:)],'sorted');
    end
    values=polyval(coefficients,parameters);assert(all(isfinite(values)));
    [minimum,at]=min(values);
    w=struct('left_index',left,'right_index',right,'group',group,'guard',guard,'resolved',true,'frontier','', ...
        'left_time',a.time,'right_time',b.time,'recorded_direction',d,'directional_clearance_coefficients',coefficients, ...
        'candidate_parameters',parameters,'candidate_values',values,'minimum_parameter',parameters(at),'minimum_value',minimum, ...
        'retention_threshold',1e-8,'IEEE_rounding_retention_margin',64*eps(max(1,max(abs(coefficients)))), ...
        'physical_crossing_or_dense_trajectory_certificate_claimed',false);
end

function checkWitnessList(actual,expected)
    assert(iscell(actual)&&isequal(size(actual),size(expected)),'TapeAudit:Hermite','Hermite witness set differs.');
    for k=1:numel(expected)
        a=actual{k};e=expected{k};
        assert(isstruct(a)&&isscalar(a)&&isequal(fieldnames(a),fieldnames(e)),'TapeAudit:Hermite','Witness schema differs.');
        if ~e.resolved,mustEqual(a,e,'TapeAudit:Hermite');continue;end
        numeric={'directional_clearance_coefficients','candidate_parameters','candidate_values','minimum_parameter','minimum_value'};
        for j=1:numel(numeric)
            value=a.(numeric{j});
            assert(strcmp(builtin('class',value),'double')&&isreal(value)&&~issparse(value)&&all(isfinite(value(:))), ...
                'TapeAudit:Hermite','Polynomial witnesses must be finite, real, dense doubles.');
        end
        assert(isscalar(a.minimum_parameter)&&isscalar(a.minimum_value),'TapeAudit:Hermite','Minimum witnesses must be scalar.');
        names=setdiff(fieldnames(e),numeric,'stable');
        for j=1:numel(names),mustEqual(a.(names{j}),e.(names{j}),'TapeAudit:Hermite');end
        scale=max(1,max(abs(e.directional_clearance_coefficients)));tolerance=4096*eps(scale);
        assert(isequal(size(a.directional_clearance_coefficients),[1,4])&& ...
            all(abs(a.directional_clearance_coefficients-e.directional_clearance_coefficients)<=tolerance)&& ...
            abs(a.minimum_value-e.minimum_value)<=tolerance,'TapeAudit:Hermite','Independent polynomial minimum differs.');
        p=a.candidate_parameters;v=a.candidate_values;
        assert(iscolumn(p)&&iscolumn(v)&&numel(p)==numel(v)&&numel(p)==numel(e.candidate_parameters)&& ...
            all(isfinite(p))&&all(isfinite(v))&& ...
            p(1)==0&&p(end)==1&&all(diff(p)>0)&&all(p>=0&p<=1)&& ...
            all(abs(polyval(e.directional_clearance_coefficients,p)-v)<=tolerance)&& ...
            any(p==a.minimum_parameter)&&abs(min(v)-a.minimum_value)<=tolerance&& ...
            abs(polyval(e.directional_clearance_coefficients,a.minimum_parameter)-a.minimum_value)<=tolerance, ...
            'TapeAudit:Hermite','Invalid stored polynomial witnesses.');
        derivative=[3*e.directional_clearance_coefficients(1),2*e.directional_clearance_coefficients(2),e.directional_clearance_coefficients(3)];
        assert(all(abs(polyval(derivative,p(2:end-1)))<=tolerance),'TapeAudit:Hermite','Interior witness is not stationary.');
        assert(all(abs(p-e.candidate_parameters)<=128*sqrt(eps)), ...
            'TapeAudit:Hermite','Stationary candidates must match independently in order and count.');
    end
end

function mustEqual(a,b,identifier)
    assert(isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b)),identifier, ...
        'An independently reconstructed exact value differs.');
end

function plainValue(value,maximum,context)
    stack={struct('value',{value},'depth',0)};count=0;
    while ~isempty(stack)
        item=stack{end};stack(end)=[];count=count+1;
        assert(count<=maximum&&item.depth<=128,'TapeAudit:CoreValue','Plain retained-value capacity exceeded.');
        if mod(count,512)==0,context.check();end
        cls=builtin('class',item.value);
        primitive=ismember(cls,{'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64','logical','char','string'});
        assert(primitive||ismember(cls,{'struct','cell'}),'TapeAudit:CoreValue','Unknown retained or declared value class.');
        if primitive
            if ~ismember(cls,{'char','string'}),assert(isreal(item.value)&&~issparse(item.value),'TapeAudit:CoreValue','Complex or sparse retained values refuse.');end
        elseif strcmp(cls,'cell')
            for k=1:numel(item.value),stack{end+1}=struct('value',{item.value{k}},'depth',item.depth+1);end
        else
            fields=fieldnames(item.value);
            for k=1:numel(item.value)
                for j=1:numel(fields),stack{end+1}=struct('value',{item.value(k).(fields{j})},'depth',item.depth+1);end
            end
        end
    end
end
