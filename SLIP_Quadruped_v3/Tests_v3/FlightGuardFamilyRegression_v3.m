function report=FlightGuardFamilyRegression_v3(orbit,context,options)
% Exercise the public native residual on a caller-owned periodic fixture.
% ConstructorOnly performs no propagation. IncludeInitialFlight additionally
% checks a caller-declared initial-flight stationary-point window directly.
if nargin<3,options=struct();end
o=struct('ConstructorOnly',false,'IncludeInitialFlight',false, ...
 'InitialFlightLegIndex',3,'InitialFlightTimeWindow',[]);
assert(isstruct(options)&&isscalar(options),'FlightGuardFamilyTest:Options','Use scalar options.');
for key=fieldnames(options).',assert(isfield(o,key{1}),'FlightGuardFamilyTest:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});end
assert(islogical(o.ConstructorOnly)&&isscalar(o.ConstructorOnly)&&islogical(o.IncludeInitialFlight)&&isscalar(o.IncludeInitialFlight));
assert(~(o.ConstructorOnly&&o.IncludeInitialFlight),'FlightGuardFamilyTest:Scope','ConstructorOnly cannot also request native initial-flight evaluation.');
validateattributes(o.InitialFlightLegIndex,{'double'},{'scalar','integer','>=',1,'<=',4});
if ~isempty(o.InitialFlightTimeWindow)
 validateattributes(o.InitialFlightTimeWindow,{'double'},{'real','finite','positive','vector','numel',2});
 assert(o.InitialFlightTimeWindow(2)>o.InitialFlightTimeWindow(1));
end
assert(~o.IncludeInitialFlight||~isempty(o.InitialFlightTimeWindow),'FlightGuardFamilyTest:InitialWindow','Declare the initial stationary-point window from the section.');
assert(isa(orbit,'HybridOrbit_v3')&&isa(context,'NumericalRunContext_v3'));context.check();
assert(all(~orbit.initial_mode),'FlightGuardFamilyTest:Fixture','Use an all-swing apex fixture with a post-liftoff guard minimum.');
system=Quadrupedal_Dynamics_v3();p=orbit.parameter;settings=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.001, ...
 'EventValueTolerance',1e-10,'EventTimeTolerance',1e-12,'SimultaneousTimeTolerance',1e-10,'ArmingTolerance',1e-11);
map=PoincareMap_v3(system,PoincareSection_v3.apex(4),HybridSimulator_v3(settings), ...
 EventCycleReturnPolicy_v3(),struct('RunContext',context));
family=EnergyFamilyResidual_v3(PeriodicOrbitResidual_v3(map,orbit.initial_state), ...
 orbit.initial_state,orbit.initial_mode,p,struct('Symmetry','left-right'));
constructors=constructorControls(family,context);
if o.ConstructorOnly
 report=struct('schema','native-flight-guard-constructor-regression-v2','passed',constructors.passed, ...
  'case_count',constructors.case_count,'constructor_contract',constructors,'new_ODE_calls',0, ...
  'new_Poincare_entries',constructors.new_Poincare_entries,'new_admissions',0,'run_context',context.snapshot());
 fprintf('FLIGHT_GUARD_CONSTRUCTOR_GREEN cases%d maps0 ODE0\n',constructors.case_count);return
end
u=family.packState(orbit.initial_state);H=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,p);
assert(isequal(family.fullState(u),orbit.initial_state),'FlightGuardFamilyTest:LiteralLift','The fixture must lift exactly in its declared bilateral chart.');
[~,initial]=family.evaluateWithInfo(u,[p;H],orbit.initial_mode);
events=initial.map_info.event_history;at=find(arrayfun(@(e)~e.is_stop&&all(~e.mode_after),events),1,'last');assert(~isempty(at));entry=events(at);
stationary=FlightGuardStationaryAudit_v3(system,entry.state_after,p,initial.map_info.return_time-entry.time,context, ...
 struct('InitialTime',entry.time,'RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.0005,'ScanStep',.00025));
mins=cellfun(@(l)l.minimum_interior_local_minimum,stationary.legs);mins(~isfinite(mins)|mins<=0)=Inf;
[target,leg]=min(mins);assert(isfinite(target)&&stationary.all_refined_roots_passed&&stationary.all_scanned_stationary_points_resolved);
t=stationary.legs{leg}.minimum_interior_local_minimum_time-initial.map_info.initial_time;
distance=min(t-(entry.time-initial.map_info.initial_time),initial.map_info.period-t);width=min(.05,distance/4);
residual=FlightGuardConstrainedEnergyResidual_v3(family,double(leg),[t-width,t+width], ...
 struct('ExpectedEntryGuardID',double(entry.guard_id),'Integration',struct('RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.0005)));
w=[u;H;t];parameter=[p;target];[r,info]=residual.evaluateWithInfo(w,parameter,orbit.initial_mode);
d=numel(u);assert(numel(w)==d+2&&numel(r)==d+2&&norm(r,inf)<1e-8);
assert(isequal(residual.fullState(w),family.fullState(u))&&info.requested_energy==H&& ...
 info.family_parameter_value==target&&~info.family_parameter_is_physical&&info.constraint_ODE_calls==1);
assert(isscalar(info.constraint_residual)&&isequal(info.constraint_residual_vector,r(end-1:end))&& ...
 info.constraint_residual==norm(info.constraint_residual_vector,inf));
h=1e-5;changed=w;changed(end-1)=changed(end-1)+h;
rEnergy=residual.evaluate(changed,parameter,orbit.initial_mode);expected=zeros(d+2,1);expected(d)=-h;
energyDefect=norm(rEnergy-r-expected,inf);assert(energyDefect<1e-11);
changed=parameter;changed(11)=changed(11)+h;
rTarget=residual.evaluate(w,changed.',orbit.initial_mode);expected=zeros(d+2,1);expected(d+1)=-h;
targetDefect=norm(rTarget-r-expected,inf);assert(targetDefect<1e-11);
before=context.MapAttempts;bad=parameter;bad(1)=bad(1)+.1;
physicalRefusal=refuses(@()residual.evaluate(w,bad,orbit.initial_mode),'FlightGuardFamily:Parameter');
badW=w;badW(end)=t+2*width;
windowRefusal=refuses(@()residual.evaluate(badW,parameter,orbit.initial_mode),'FlightGuardFamily:TimeChart');
zero=parameter;zero(11)=0;
zeroRefusal=refuses(@()residual.createOrbit(w,zero,orbit.initial_mode,info),'FlightGuardFamily:DiagnosticBoundary');
assert(context.MapAttempts==before&&context.MapUnfinished==0);
initialFlight=struct();initialCases=0;
if o.IncludeInitialFlight
 initialFlight=initialFlightControls(family,orbit,u,H,initial,context,o);initialCases=initialFlight.case_count;
end
report=struct('schema','native-flight-guard-energy-family-regression-v2','passed',true, ...
 'case_count',6+constructors.case_count+initialCases,'default_native_case_count',6, ...
 'constructor_contract',constructors,'initial_flight',initialFlight, ...
 'fixture_state',orbit.initial_state,'fixture_mode',orbit.initial_mode,'physical_parameter',p, ...
 'unknown_dimension',numel(w),'equation_dimension',numel(r),'coordinate_indices',family.CoordinateIndices, ...
 'source_energy',H,'source_critical_time',t,'source_clearance',target,'critical_leg',leg, ...
 'initial_full_residual',r,'energy_only_row_difference_defect',energyDefect, ...
 'clearance_only_row_difference_defect',targetDefect,'changed_physical_parameter_refused',physicalRefusal, ...
 'critical_time_chart_refused',windowRefusal,'zero_clearance_orbit_creation_refused',zeroRefusal, ...
 'new_admissions',0,'run_context',context.snapshot(),'stationary_reference',stationary);
fprintf('FLIGHT_GUARD_FAMILY_GREEN dimension%d energyDefect%.3g targetDefect%.3g newAdmissions0\n',numel(w),energyDefect,targetDefect);
end
function report=constructorControls(family,context)
before=context.MapAttempts;
a=FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2]);
b=FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection','initial-all-swing'));
c=FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection',"initial-all-swing"));
assert(strcmp(a.FlightSelection,'last-post-event')&&strcmp(b.FlightSelection,'initial-all-swing') ...
 &&strcmp(c.FlightSelection,'initial-all-swing')&&isempty(b.ExpectedEntryGuardID));
badName=refuses(@()FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection','initial')),'FlightGuardFamily:FlightSelection');
badCell=refuses(@()FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection',{{'last-post-event','initial-all-swing'}})),'FlightGuardFamily:FlightSelection');
badString=refuses(@()FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection',["last-post-event","initial-all-swing"])),'FlightGuardFamily:FlightSelection');
badRows=refuses(@()FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection',char('last-post-event','initial-all-swing'))),'FlightGuardFamily:FlightSelection');
badGuard=refuses(@()FlightGuardConstrainedEnergyResidual_v3(family,1,[.1,.2],struct('FlightSelection','initial-all-swing','ExpectedEntryGuardID',1)),'FlightGuardFamily:InitialEntryGuard');
assert(context.MapAttempts==before);
report=struct('passed',true,'case_count',8,'default_selection',a.FlightSelection, ...
 'explicit_initial_char_selection',b.FlightSelection,'explicit_initial_string_selection',c.FlightSelection, ...
 'unknown_selection_refused',badName,'cell_container_refused',badCell, ...
 'string_array_refused',badString,'char_matrix_refused',badRows,'invented_initial_entry_guard_refused',badGuard, ...
 'new_Poincare_entries',context.MapAttempts-before,'new_ODE_calls',0);
end
function report=initialFlightControls(family,orbit,u,H,initial,context,o)
info=initial.map_info;events=info.event_history;events=events(~[events.is_stop]);
at=find(arrayfun(@(e)all(~e.mode_before)&&any(e.mode_after),events),1,'first');
assert(~isempty(at)&&all(~info.initial_mode)&&isequal(info.initial_state(:),orbit.initial_state));
firstTD=events(at);duration=firstTD.time-info.initial_time;assert(duration>0);
window=o.InitialFlightTimeWindow(:);assert(window(1)>0&&window(2)<duration);
profiles={struct('InitialTime',info.initial_time,'RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.0005,'ScanStep',.00025), ...
 struct('InitialTime',info.initial_time,'RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.00025,'ScanStep',.000125)};
stationary=cell(2,1);points=cell(2,1);leg=o.InitialFlightLegIndex;
for k=1:2
 stationary{k}=FlightGuardStationaryAudit_v3(family.Map.System,info.initial_state,orbit.parameter,duration,context,profiles{k});
 assert(stationary{k}.all_refined_roots_passed&&stationary{k}.all_scanned_stationary_points_resolved);
 candidates=stationary{k}.legs{leg}.stationary_points;
 selected=cellfun(@(x)strcmp(x.type,'minimum')&&x.time-info.initial_time>window(1)&&x.time-info.initial_time<window(2),candidates);
 assert(sum(selected)==1,'FlightGuardFamilyTest:InitialStationary','The declared window must select exactly one detected minimum.');
 points{k}=candidates{find(selected,1)};assert(points{k}.guard>0&&points{k}.derivative_residual_passed);
end
target=points{2}.guard;t=points{2}.time-info.initial_time;
assert(abs(points{2}.guard-points{1}.guard)<1e-10&&abs(points{2}.time-points{1}.time)<1e-8);
residual=FlightGuardConstrainedEnergyResidual_v3(family,leg,window, ...
 struct('FlightSelection','initial-all-swing','Integration',struct('RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.00025)));
w=[u;H;t];parameter=[orbit.parameter;target];[r,actual]=residual.evaluateWithInfo(w,parameter,orbit.initial_mode);d=numel(u);
assert(numel(r)==d+2&&norm(r,inf)<1e-8&&isequal(residual.fullState(w),orbit.initial_state));
assert(strcmp(actual.selected_flight_selection,'initial-all-swing')&&~actual.selected_flight_entry_is_physical_event ...
 &&isempty(actual.selected_flight_entry.guard_id)&&isequal(actual.selected_flight_entry.state_after,orbit.initial_state) ...
 &&actual.selected_flight_entry.time==info.initial_time&&actual.selected_flight_exit_time==firstTD.time);
h=1e-5;changed=w;changed(end-1)=changed(end-1)+h;rEnergy=residual.evaluate(changed,parameter,orbit.initial_mode);
expected=zeros(d+2,1);expected(d)=-h;energyDefect=norm(rEnergy-r-expected,inf);assert(energyDefect<1e-11);
changed=parameter;changed(11)=changed(11)+h;rTarget=residual.evaluate(w,changed,orbit.initial_mode);
expected=zeros(d+2,1);expected(d+1)=-h;targetDefect=norm(rTarget-r-expected,inf);assert(targetDefect<1e-11);
outside=duration+.02;bad=FlightGuardConstrainedEnergyResidual_v3(family,leg,[outside-.01,outside+.01],struct('FlightSelection','initial-all-swing'));
badW=w;badW(end)=outside;outsideRefused=refuses(@()bad.evaluate(badW,parameter,orbit.initial_mode),'FlightGuardFamily:FlightChart');
before=context.MapAttempts;badMode=orbit.initial_mode;badMode(1)=true;
modeRefused=refuses(@()residual.evaluate(w,parameter,badMode),'FlightGuardFamily:InitialMode');
zero=parameter;zero(11)=0;zeroRefused=refuses(@()residual.createOrbit(w,zero,orbit.initial_mode,actual),'FlightGuardFamily:DiagnosticBoundary');
assert(context.MapAttempts==before&&context.MapUnfinished==0);
report=struct('passed',true,'case_count',6,'source_initial_state14',orbit.initial_state,'source_mode4',orbit.initial_mode, ...
 'physical_parameter10',orbit.parameter,'first_native_TD_event',firstTD,'initial_time',info.initial_time, ...
 'declared_time_window_from_section',window,'critical_leg',leg,'stationary_profiles',{stationary}, ...
 'selected_minima',{points},'observed_clearance_refinement_change',points{2}.guard-points{1}.guard, ...
 'unknown_coordinates',w,'parameter_physical10_plus_clearance',parameter,'full_square_residual',r, ...
 'actual_residual_info',actual,'selected_flight','initial-all-swing','literal_initial_anchor_exact',true, ...
 'energy_only_row_difference_defect',energyDefect,'clearance_only_row_difference_defect',targetDefect, ...
 'time_after_first_TD_refused',outsideRefused,'nonflight_initial_mode_refused',modeRefused, ...
 'zero_clearance_orbit_creation_refused',zeroRefused,'new_admissions',0,'formal_global_minimum_claimed',false, ...
 'period_modulo_or_rephasing_used',false,'run_context',context.snapshot());
fprintf('FLIGHT_GUARD_INITIAL_GREEN leg%d tau%.16g clearance%.16g full%.3g source14exact1\n',leg,t,target,norm(r,inf));
end
function yes=refuses(f,identifier)
yes=false;try,f();catch err,yes=strcmp(err.identifier,identifier);end
assert(yes,'FlightGuardFamilyTest:Refusal','Expected refusal %s.',identifier);
end
