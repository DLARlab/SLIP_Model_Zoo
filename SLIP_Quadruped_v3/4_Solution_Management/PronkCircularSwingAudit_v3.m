function result=PronkCircularSwingAudit_v3(source,options)
%PRONKCIRCULARSWINGAUDIT_V3 Model-based guard audit through an apex cut.
% Exact principal PRONK flight has alpha''=-20alpha and y''=-1. A physical
% flight that straddles the saved apex is audited on [LO-T,TD], including0.
% Prefix/tail model defects remain explicit; no residual jump is smoothed,
% no event schedule is applied, and no map/ODE/reset is executed.
if nargin<2,options=struct();end
assert(all(ismember(fieldnames(options),{'RunContext'})));ctx=[];
if isfield(options,'RunContext'),ctx=options.RunContext;end
check(ctx);d=HybridCycleData_v3.unpack(source);p=[10;10;20;20;1;1;0;0;2;.5];
assert(isequal(d.parameter(:),p));x0=d.state(1,:).';angles=[7 9 11 13];rates=angles+1;
assert(isequal(x0([4 5 6]),zeros(3,1))&&all(x0(angles)==x0(7))&&all(x0(rates)==x0(8)), ...
 'PronkCircular:ExactPronk','Exact dy=phi=dphi=0 and equal raw leg coordinates are required.');
[~,phase]=FlightApexObservable_v3(source);assert(phase.resolved&&phase.flight_count==1&&strcmp(phase.reference_choice,'flight_containing_section'));
interval=phase.reference_flight.interval;assert(interval(1)>0&&interval(2)>d.period);
a=interval(1)-d.period;b=interval(2)-d.period;assert(a<0&&b>0);
relative=d.time-d.start_time;use=find(~any(d.mode,2)&(relative<=b+d.time_tolerance|relative>=interval(1)-d.time_tolerance));
signed=relative(use);signed(signed>=interval(1)-d.time_tolerance)=signed(signed>=interval(1)-d.time_tolerance)-d.period;
omega=sqrt(20);alpha0=x0(7);rate0=x0(8);model=flightState(x0,signed,omega);
defect=max(abs(model(:,2:14)-d.state(use,2:14)),[],2);
prefix=relative(use)<=b+d.time_tolerance;tail=relative(use)>=interval(1)-d.time_tolerance;
prefixDefect=max(defect(prefix));tailDefect=max(defect(tail));closure=norm(d.state(end,2:14)-x0(2:14).',Inf);
modelUncertainty=2*max([prefixDefect tailDefect closure]);
profiles=cell(1,3);steps=[.0005 .00025 .000125];
for k=1:3
 check(ctx);grid=unique(sort([linspace(a,b,ceil((b-a)/steps(k))+1),0]));
 [~,gd]=guardModel(grid);brackets=find(gd(1:end-1)<0&gd(2:end)>=0);features=cell(1,numel(brackets));
 for j=1:numel(brackets)
  check(ctx);left=grid(brackets(j));right=grid(brackets(j)+1);
  time=fzero(@derivative,[left right],optimset('TolX',1e-13,'Display','off'));
  [value,slope,curvature]=guardModel(time);
  features{j}=struct('time',time,'value',value,'gdot',slope,'gtt',curvature,'bracket',[left right], ...
   'periodic_apex_feature',abs(time)<1e-8,'proper_interior',time>a+1e-8&&time<b-1e-8);
 end
 features=features(cellfun(@(f)f.proper_interior,features));
 profiles{k}=struct('requested_grid_step',steps(k),'actual_maximum_grid_step',max(diff(grid)),'features',{features});
end
finest=profiles{end}.features;counts=cellfun(@(r)numel(r.features),profiles);countStable=all(counts==counts(end));
qualified=countStable&&max([prefixDefect tailDefect closure])<=1e-8;features=cell(1,numel(finest));
for j=1:numel(finest)
 check(ctx);f=finest{j};values=f.value;times=f.time;matched=true;
 for k=1:2
  candidates=profiles{k}.features;if isempty(candidates),matched=false;continue;end
  [distance,index]=min(cellfun(@(r)abs(r.time-f.time),candidates));
  if distance>.01*min(f.time-a,b-f.time),matched=false;continue;end
  values(end+1)=candidates{index}.value;times(end+1)=candidates{index}.time; %#ok<AGROW>
 end
 roundoff=512*eps(max(1,norm(x0,Inf)));
 f.empirical_uncertainty=max(abs(values-f.value))+modelUncertainty+roundoff;
 f.time_coarsening_variation=max(abs(times-f.time));f.coarsening_consistent=matched;
 f.qualified=matched&&f.gtt>1e-4&&f.value>100*f.empirical_uncertainty;
 features{j}=f;qualified=qualified&&f.qualified;
end
minimum=Inf;if ~isempty(features),minimum=min(cellfun(@(f)f.value,features));end
[sectionGuard,sectionSlope,sectionCurvature]=guardModel(0);
result=struct('schema','exact-pronk-circular-flight-guard-audit-v1','qualified',qualified,'period',d.period, ...
 'actual_circular_flight_interval',interval,'signed_apex_centered_interval',[a b], ...
 'source_initial_state',x0,'physical_parameter',p,'omega',omega,'profiles',{profiles},'stationary_features',{features}, ...
 'feature_counts',counts,'feature_count_stable',countStable,'minimum_proper_stationary_guard',minimum, ...
 'section_guard',sectionGuard,'section_slope',sectionSlope,'section_curvature',sectionCurvature, ...
 'saved_prefix_model_defect',prefixDefect,'saved_tail_model_defect',tailDefect,'nongauge_closure_defect',closure, ...
 'empirical_model_guard_uncertainty',modelUncertainty,'source_exact_pronk_verified',true, ...
 'physical_contact_endpoints_excluded',true,'periodic_section_included_as_interior',true, ...
 'interpolation_across_periodic_jump',false,'physical_maps',0,'integrations',0,'resets_applied',0, ...
 'empirical_only',true,'validated_all_roots_certificate',false,'rephase_or_conjugacy_claimed',false, ...
 'scope','One actual circular all-flight span of a closed exact-pronk orbit. Exact ballistic/harmonic formulas are compared separately to saved prefix and tail; observed stationary minima must match three grids, have gtt>1e-4 and clearance>100 empirical uncertainty. This is not interval-validated root isolation or an endpoint certificate.');
check(ctx);
 function value=derivative(time),check(ctx);[~,value]=guardModel(time);end
 function [value,slope,curvature]=guardModel(time)
  alpha=alpha0*cos(omega*time)+rate0/omega*sin(omega*time);
  rate=-omega*alpha0*sin(omega*time)+rate0*cos(omega*time);
  value=x0(3)-.5*time.^2-cos(alpha);slope=-time+sin(alpha).*rate;
  curvature=-1+cos(alpha).*rate.^2-omega^2*alpha.*sin(alpha);
 end
end
function X=flightState(x0,t,omega)
t=t(:);X=repmat(x0(:).',numel(t),1);angles=[7 9 11 13];rates=angles+1;
X(:,1)=x0(1)+x0(2)*t;X(:,3)=x0(3)-.5*t.^2;X(:,4)=-t;
X(:,angles)=cos(omega*t)*x0(angles).'+sin(omega*t)*(x0(rates)/omega).';
X(:,rates)=-omega*sin(omega*t)*x0(angles).'+cos(omega*t)*x0(rates).';
end
function check(ctx),if ~isempty(ctx),assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();end,end
