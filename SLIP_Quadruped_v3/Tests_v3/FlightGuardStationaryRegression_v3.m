function report=FlightGuardStationaryRegression_v3()
% Analytic ballistic/harmonic oracles for the public flight diagnostic.
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);V3AddPaths_v3(root);
system=Quadrupedal_Dynamics_v3();s=system.Schema;p=[10;10;20;20;1;1;0;0;2;.5];
c=NumericalRunContext_v3('flight-stationary-analytic-conformance',60);
x=zeros(14,1);x(s.State.y)=2;x(s.State.dy)=.2;
ballistic=FlightGuardStationaryAudit_v3(system,x,p,.6,c,struct('InitialTime',7,'MaxStep',.002,'ScanStep',.001));
for leg=1:4
 points=ballistic.legs{leg}.stationary_points;assert(numel(points)==1);
 assert(strcmp(points{1}.type,'maximum')&&abs(points{1}.time_from_start-.2)<=1e-11);
 assert(abs(points{1}.guard-1.02)<=1e-11&&isnan(ballistic.legs{leg}.minimum_interior_local_minimum));
end
x(s.State.y)=1;x(s.State.dy)=.5;
endpointZeros=FlightGuardStationaryAudit_v3(system,x,p,1,c,struct('MaxStep',.002,'ScanStep',.001));
for leg=1:4
 row=endpointZeros.legs{leg};assert(max(abs(row.endpoint_guards))<1e-12);
 assert(abs(row.minimum_over_endpoints_and_detected_stationary)<1e-12&&isnan(row.minimum_interior_local_minimum));
 assert(numel(row.stationary_points)==1&&strcmp(row.stationary_points{1}.type,'maximum')&& ...
  abs(row.stationary_points{1}.time_from_start-.5)<1e-11);
end
x(s.State.y)=2;x(s.State.dy)=.2;
x(s.Leg.AngleIndices)=.8;x(s.Leg.RateIndices)=-4;
harmonic=FlightGuardStationaryAudit_v3(system,x,p,1.2,c, ...
 struct('InitialTime',7,'RelTol',1e-13,'AbsTol',1e-15,'MaxStep',.001,'ScanStep',.001,'KeepScan',true));
w=sqrt(20);angle=@(t).8*cos(w*t)-4/w*sin(w*t);
rate=@(t)-.8*w*sin(w*t)-4*cos(w*t);
guard=@(t)2+.2*t-t.^2/2-cos(angle(t));
guardRate=@(t).2-t+sin(angle(t)).*rate(t);
critical=fzero(guardRate,[.05 .3],optimset('TolX',1e-13));
guardError=max(abs(harmonic.scan.guard_values-guard(harmonic.scan.time-7).'),[],'all');
rateError=max(abs(harmonic.scan.guard_derivatives-guardRate(harmonic.scan.time-7).'),[],'all');
assert(guardError<1e-10&&rateError<1e-9&&harmonic.all_refined_roots_passed);
for leg=1:4
 points=harmonic.legs{leg}.stationary_points;mins=points(cellfun(@(z)strcmp(z.type,'minimum'),points));assert(~isempty(mins));
 [gap,j]=min(cellfun(@(z)abs(z.time_from_start-critical),mins));
 assert(gap<1e-10&&abs(mins{j}.guard-guard(critical))<1e-10);
end
capacity=refuses(@()FlightGuardStationaryAudit_v3(system,x,p,1.2,c, ...
 struct('ScanStep',1e-6,'MaximumScanPoints',100)),'FlightStationary:Capacity');
timeResolution=refuses(@()FlightGuardStationaryAudit_v3(system,x,p,1,c, ...
 struct('InitialTime',1e15,'ScanStep',.001)),'FlightStationary:TimeResolution');
expired=NumericalRunContext_v3('expired-flight-stationary',eps);pause(.001);
deadline=refuses(@()FlightGuardStationaryAudit_v3(system,x,p,1,expired),'NumericalRunContext_v3:Deadline');
assert(c.MapAttempts==0&&c.MapUnfinished==0&&isequal(harmonic.initial_state,x)&& ...
 ~harmonic.physical_admission_performed&&~harmonic.event_selection_performed&&~harmonic.state_projection_performed);
report=struct('passed',true,'case_count',6,'ballistic_stationary_time',.2,'endpoint_zeros_not_interior_minima',true,'harmonic_stationary_time',critical, ...
 'maximum_analytic_guard_error',guardError,'maximum_analytic_rate_error',rateError, ...
 'capacity_refused',capacity,'unrepresentable_time_grid_refused',timeResolution,'expired_context_refused',deadline, ...
 'stationary_counts',cellfun(@(z)numel(z.stationary_points),harmonic.legs), ...
 'new_Poincare_entries',0,'new_admissions',0,'run_context',c.snapshot(),'method_sources',{harmonic.method_sources});
fprintf('FLIGHT_STATIONARY_GREEN cases%d guardError%.3g rateError%.3g maps0\n',report.case_count,guardError,rateError);
end
function yes=refuses(f,identifier)
yes=false;try,f();catch err,yes=strcmp(err.identifier,identifier);end
assert(yes,'FlightStationaryTest:Refusal','Expected refusal %s.',identifier);
end
