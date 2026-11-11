function [velocity,audit]=FlightApexObservable_v3(source,options)
%FLIGHTAPEXOBSERVABLE_V3 Phase-declared flight apex vx for any native gait.
% Uses reconstructed positive-duration all-swing intervals and exact native
% ballistic COM motion. No BL/flight phase interchange or legacy ancestry is
% inferred. Body-relative posture is classified separately.
if nargin<2,options=struct();end
o=struct('Period',[],'ReferenceFlightIndex',[],'EventTimeTolerance',1e-7, ...
    'FlightDurationTolerance',1e-8);
for key=fieldnames(options).'
    assert(isfield(o,key{1}),'FlightApexObservable:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
data=HybridCycleData_v3.unpack(source);T=o.Period;if isempty(T),T=data.period;end
validateattributes(T,{'numeric'},{'scalar','positive','finite'});
validateattributes(o.EventTimeTolerance,{'numeric'},{'scalar','nonnegative','finite'});
validateattributes(o.FlightDurationTolerance,{'numeric'},{'scalar','nonnegative','finite'});
contact=HybridCycleData_v3.reconstructContact(data,T,max(data.time_tolerance,o.EventTimeTolerance*T));
knots=contact.knots;mask=~any(contact.modes,2);intervals=zeros(0,2);
for k=1:numel(mask)
    if ~mask(k),continue;end
    if ~isempty(intervals)&&intervals(end,2)==knots(k),intervals(end,2)=knots(k+1);
    else,intervals(end+1,:)=[knots(k),knots(k+1)];end %#ok<AGROW>
end
if size(intervals,1)>1&&intervals(1,1)==0&&intervals(end,2)==T
    merged=[intervals(end,1),T+intervals(1,2)];intervals=[intervals(2:end-1,:);merged];
end
intervals=intervals(diff(intervals,1,2)>o.FlightDurationTolerance*T,:);
prototype=struct('flight_index',0,'interval',[],'duration',NaN,'maximum_kind','unresolved', ...
    'apex_cycle_time',NaN,'apex_phase',NaN,'maximum_height',NaN, ...
    'horizontal_velocity',NaN,'flight_side','right','start_mode',false(1,4),'resolved',false, ...
    'reconstructed_interval',[],'physical_start',struct(),'physical_end',struct());
flights=repmat(prototype,size(intervals,1),1);
for k=1:size(intervals,1)
    first=physicalBoundary(data,contact,intervals(k,1),'after',T);
    last=physicalBoundary(data,contact,intervals(k,2),'before',T);
    row=prototype;row.flight_index=k;row.reconstructed_interval=intervals(k,:);
    row.physical_start=first;row.physical_end=last;
    if ~(first.resolved&&last.resolved)
        row.interval=intervals(k,:);flights(k)=row;continue
    end
    a=first.cycle_time;D=last.cycle_time-a;row.interval=[a,last.cycle_time];row.duration=D;
    if ~(isfinite(D)&&D>o.FlightDurationTolerance*T)
        flights(k)=row;continue
    end
    x=first.state;q=first.mode;dt=min(D,max(0,x(data.schema.State.dy)));
    kind='boundary_maximum';side='right';
    if dt>0&&dt<D,kind='interior_apex';elseif dt==D,side='left';end
    row.maximum_kind=kind;row.apex_cycle_time=a+dt;row.apex_phase=mod((a+dt)/T,1);
    row.maximum_height=x(data.schema.State.y)+x(data.schema.State.dy)*dt-.5*dt^2;
    row.horizontal_velocity=x(data.schema.State.dx);row.flight_side=side;row.start_mode=q;
    row.resolved=~any(q)&&contact.complete;flights(k)=row;
end
reference=NaN;choice='no_resolved_flight';velocity=NaN;
if ~isempty(flights)
    if ~isempty(o.ReferenceFlightIndex)
        validateattributes(o.ReferenceFlightIndex,{'numeric'},{'scalar','integer','>=',1,'<=',numel(flights)});
        reference=o.ReferenceFlightIndex;choice='explicit_registered_flight_index';
    else
        [~,q0]=HybridCycleData_v3.sample(data,data.start_time,'right');
        if ~any(q0)
            reference=find(intervals(:,1)==0|intervals(:,2)>T,1);
            choice='flight_containing_section';
        else,[~,reference]=min(intervals(:,1));choice='first_subsequent_flight_after_grounded_section';end
        if isempty(reference),reference=NaN;choice='reference_flight_unresolved';end
    end
    if isfinite(reference)&&flights(reference).resolved,velocity=flights(reference).horizontal_velocity;end
end
audit=struct('schema','declared-flight-apex-observable-v2','period',T,'options',o, ...
    'contact_reconstruction_complete',contact.complete,'flight_count',numel(flights), ...
    'flights',flights,'reference_flight_index',reference,'reference_choice',choice, ...
    'reference_apex_velocity',velocity,'resolved',isfinite(velocity), ...
    'observable_definition','Signed COM horizontal velocity at the chosen physical flight maximum; native all-swing ax=0 and ay=-1.', ...
    'phase_correspondence','Native phase is explicit; correspondence with a particular protected legacy family remains unresolved until separately established.', ...
    'mean_speed_substituted',false,'boundary_state_rule','Actual external post-LO and pre-TD event states within each selected physical cohort; recorded section sides only at artificial 0/T boundaries. Cohort-center times are not treated as physical flight-side samples.','grouping_and_duration_tolerances_changed',false,'cohort_topology_refined_or_hidden_intervals_excluded',false);
if isfinite(reference),audit.reference_flight=flights(reference);else,audit.reference_flight=struct();end
end

function out=physicalBoundary(data,contact,position,ownership,T)
out=struct('resolved',false,'ownership',ownership,'source','unresolved','source_history_indices',[], ...
    'source_cohort_index',NaN,'source_time',NaN,'source_cycle_offset',0,'cycle_time',position, ...
    'state',nan(1,14),'mode',true(1,4),'reason','no_unique_physical_boundary');
if position==0
    [out.state,out.mode]=HybridCycleData_v3.sample(data,data.start_time,'right');
    out.resolved=~any(out.mode);out.source='recorded-section-right';out.source_time=data.start_time;
    out.reason='actual_recorded_section_side';return
end
centers=cellfun(@(m)mean([contact.events(m).cycle_time]),contact.cohorts);
centers(abs(centers-T)<=contact.event_time_tolerance)=T;
offsets=round((position-centers)/T);matches=find(abs(centers+offsets*T-position)<=data.time_tolerance);
if isempty(matches)&&position==T
    [out.state,out.mode]=HybridCycleData_v3.sample(data,data.start_time+T,'left');
    out.resolved=~any(out.mode);out.source='recorded-section-left';out.source_time=data.start_time+T;
    out.reason='actual_recorded_section_side';return
end
if numel(matches)~=1,return,end
cohort=matches(1);events=contact.events(contact.cohorts{cohort});indices=[events.history_index];
rows=data.history(indices);rawTimes=[rows.time].'-data.start_time;
normalization=round((centers(cohort)-rawTimes)/T);physicalTimes=rawTimes+normalization*T;
[~,order]=sortrows([physicalTimes,indices(:)],[1 2]);indices=indices(order);rows=rows(order);physicalTimes=physicalTimes(order);normalization=normalization(order);
if strcmp(ownership,'after')
    if ~all(strcmp(string({events.kind}),'liftoff')),out.reason='flight_start_cohort_is_not_all_LO';return,end
    selected=numel(rows);event=rows(selected);x=event.state_after;q=event.mode_after;kind='external-post-LO';
else
    if ~all(strcmp(string({events.kind}),'touchdown')),out.reason='flight_end_cohort_is_not_all_TD';return,end
    selected=1;event=rows(selected);x=event.state_before;q=event.mode_before;kind='external-pre-TD';
end
if ~(isnumeric(x)&&numel(x)==14&&all(isfinite(x(:)))&&(isnumeric(q)||islogical(q))&&numel(q)==4&&all(ismember(q(:),[0 1])))
    out.reason='invalid_literal_physical_event_side';return
end
out.source=kind;out.source_history_indices=indices;out.source_cohort_index=cohort;out.source_time=event.time;
out.source_cycle_offset=normalization(selected)+offsets(cohort);out.cycle_time=physicalTimes(selected)+offsets(cohort)*T;
out.state=x(:).';out.mode=logical(q(:).');out.resolved=~any(out.mode);
if out.resolved,out.reason='literal_external_all_swing_side';else,out.reason='literal_external_side_is_not_all_swing';end
end
