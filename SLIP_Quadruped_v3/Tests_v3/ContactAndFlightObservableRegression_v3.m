function report=ContactAndFlightObservableRegression_v3(destination)
%CONTACTANDFLIGHTOBSERVABLEREGRESSION_V3 Viability oracle and saved-cycle phases.
if nargin<1,destination='';end
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);V3AddPaths_v3(root);
p=[10;10;20;20;1;1;0;0;2;.5];s=QuadrupedSchema_v3.shared();
% Exact oracle: incoming swing crossing can be downward while the projected
% stance radial velocity is strictly outward. This is not an orbit fixture.
x=zeros(14,1);x(s.State.dx)=1;x(s.State.dy)=-.1;
x(s.Leg.AngleIndices)=-.8;x(s.Leg.AngleIndices(1))=-.4;
x(s.Leg.RateIndices(1))=1;x(s.State.y)=cos(.4);
outward=ContactViabilityAudit_v3(contactFixture(x,p));
assert(outward.records{1}.incoming_guard_slope<0);
assert(outward.strict_outward_count==1&&~outward.necessary_viability_passed);
assert(~outward.records{1}.mathematical_violation_proved);
off=x;off(s.State.y)=off(s.State.y)+1e-3;
localizedFailure=ContactViabilityAudit_v3(contactFixture(off,p));
assert(localizedFailure.localization_failure_count==1&&localizedFailure.strict_outward_count==0);
assert(strcmp(localizedFailure.records{1}.status,'event_localization_failure'));
inward=x;inward(s.State.dx)=0;inward(s.State.dy)=-1;
compressive=ContactViabilityAudit_v3(contactFixture(inward,p));
assert(compressive.necessary_viability_passed&&compressive.records{1}.post_reset_radial_rate<0);
equal=x;equal(s.State.dx)=0;equal(s.State.dy)=0;
equality=ContactViabilityAudit_v3(contactFixture(equal,p));
assert(equality.higher_order_unresolved_count==1&&equality.necessary_viability_passed);
assert(strcmp(equality.records{1}.status,'equality_or_unresolved_requires_higher_order'));
interior=x;interior(s.State.y)=1.2;
memory=GuardInteriorArmingAudit_v3(interior,false(4,1),p);
assert(memory.canonical_enabled_flags_determined);
surface=GuardInteriorArmingAudit_v3(x,false(4,1),p);
assert(~surface.canonical_enabled_flags_determined);
% Real retained cycles check that PK is assigned a flight observable even
% though G/E posture is inapplicable, and B uses its physical flight phase.
pkfile=fullfile(root,'P1_Single_Flight_Phase_Continua','C1_PK_10_20_2.mat');
bfile=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
 'Strict_Contact_Results','Validated_Generic_Principal_Points','B_Amplitude_06505','C1_B_10_20_2.mat');
sources=cellfun(@V3Path_v3,{pkfile,bfile},'UniformOutput',false);observables=cell(1,2);savedViability=cell(1,2);
for k=1:2
    hash=RoundSHA256_v3(sources{k});z=load(sources{k},'solutions');
    orbit=z.solutions{1};if isstruct(orbit),orbit=orbit.orbit;end
    [vx,observation]=FlightApexObservable_v3(orbit);
    assert(isfinite(vx)&&observation.resolved,'ContactAndFlight:Flight','Expected a resolved physical flight reference for fixture %d.',k);
    phase=observation.reference_flight.apex_phase;
    data=HybridCycleData_v3.unpack(orbit);
    [state,mode]=HybridCycleData_v3.sample(data,data.start_time+phase*data.period,observation.reference_flight.flight_side);
    assert(~any(mode)&&abs(state(s.State.dx)-vx)<1e-9);
    assert(~observation.mean_speed_substituted);
    viability=ContactViabilityAudit_v3(orbit);
    assert(viability.inspection_complete&&viability.necessary_viability_passed);
    assert(strcmp(hash,RoundSHA256_v3(sources{k})));
    observables{k}=observation;savedViability{k}=viability;
end
report=struct('passed',true,'case_count',8,'outward_fixture',outward, ...
    'localization_fixture',localizedFailure,'compressive_fixture',compressive, ...
    'equality_fixture',equality,'interior_memory',memory,'surface_memory',surface, ...
    'saved_cycle_observables',{observables},'saved_cycle_viability',{savedViability}, ...
    'scope','Exact kinematic contact fixtures and fresh audits of saved PK/B trajectories. No new periodic admission, attachment, physical endpoint or coverage claim.');
if ~isempty(destination),save(destination,'report','-v7.3');end
disp(struct('passed',report.passed,'case_count',report.case_count));
end
function source=contactFixture(x,p)
s=QuadrupedSchema_v3.shared();qm=false(4,1);qp=qm;qp(1)=true;
reset=ResetMap_v3(s);xp=reset.apply(s.Event.IDs(1),.05,x,qm,p);
t=Trajectory_v3();t.appendSegment([0;.05],[x.';x.'],qm);t.appendSegment([.05;.1],[xp.';xp.'],qp);
g=GuardFunctions_v3(s);descriptors=g.descriptors(.05,x,qm,p);descriptor=descriptors(s.Event.IDs(1));
entry=struct('type','BL_TD','time',.05,'guard_id',descriptor.id,'guard_name','BL_TD', ...
    'state_before',x,'state_after',xp,'mode_before',qm,'mode_after',qp,'is_stop',false, ...
    'metadata',struct('leg_index',1,'event_kind','touchdown'));
t.recordEvent(entry);source=struct('trajectory',t,'period',.1,'parameter',p);
end
