function result=SwingGuardFeatureAudit_v3(source,options)
%SWINGGUARDFEATUREAUDIT_V3 Pure saved/source-map whole-cycle swing features.
% No map, ODE integration, reset application or file IO is performed.
% SOURCE is a HybridOrbit_v3 or a struct containing trajectory, period,
% parameter and event_history. OPTIONS.LegIndices defaults to all four;
% a declared LR caller may request [1 3] without asserting global uniqueness.
if nargin<2,options=struct();end
assert(all(ismember(fieldnames(options),{'LegIndices','RunContext'})));
context=[];if isfield(options,'RunContext'),context=options.RunContext;end
if ~isempty(context),assert(isa(context,'NumericalRunContext_v3')&&isscalar(context));end
checkContext(context);
indices=1:4;if isfield(options,'LegIndices'),indices=options.LegIndices;end
validateattributes(indices,{'numeric'},{'vector','nonempty','integer','>=',1,'<=',4});indices=unique(indices(:).','stable');
data=HybridCycleData_v3.unpack(source);T=data.period;p=data.parameter;checkContext(context);
s=data.schema;p=s.validateParameter(p);e=s.expandParameters(p);
guards=GuardFunctions_v3(s);flow=ContinuousDynamics_v3(s);reset=ResetMap_v3(s);
 contact=HybridCycleData_v3.reconstructContact(data,T,max(data.time_tolerance,1e-10));assert(contact.complete);
 relative=data.time-data.start_time;legs=cell(1,4);boundaries={};
 for leg=1:4,legs{leg}=struct('leg',s.Leg.Names{leg},'included',false,'available',false,'selected',struct(),'minimum',NaN,'actual_swing_spans',{{}},'stationary_features',{{}},'unique_resolved_feature_within_leg',false,'all_proper_interior_minima_resolved',true);end
 for leg=indices
  checkContext(context);spans={};features={};legResolved=true;
  for interval=1:size(contact.modes,1)
   checkContext(context);
   q=contact.modes(interval,:).';a=contact.knots(interval);b=contact.knots(interval+1);
   if q(leg)||b-a<=1e-10,continue;end
   [xa,qa]=HybridCycleData_v3.sample(data,data.start_time+a,'right');[xb,qb]=HybridCycleData_v3.sample(data,data.start_time+b,'left');
   assert(isequal(qa(:),q)&&isequal(qb(:),q),'BEAllSwing:Mode','One-sided endpoint modes disagree with reconstructed physical interval.');
   inside=find(relative>a+data.time_tolerance&relative<b-data.time_tolerance);
   assert(all(all(data.mode(inside,:)==q.')));
   t=[a;relative(inside);b];X=[xa;data.state(inside,:);xb];[t,uniqueRows]=unique(t,'stable');X=X(uniqueRows,:);
   derivative=zeros(size(t));for k=1:numel(t),if mod(k,256)==1,checkContext(context);end;v=guards.legDirectionalDerivatives(X(k,:).',p);derivative(k)=v(leg);end
   profiles={};
   for stride=[1,2,4]
    checkContext(context);
    offsets=0;if stride>1,offsets=[0,floor(stride/2)];end
    for offset=offsets
     selected=(1+offset):stride:numel(t);crossings=find(derivative(selected(1:end-1))<0&derivative(selected(2:end))>=0);candidates={};
     for k=1:numel(crossings)
      left=selected(crossings(k));right=selected(crossings(k)+1);xl=X(left,:).';xr=X(right,:).';fl=flow.evaluate(t(left),xl,q,p);fr=flow.evaluate(t(right),xr,q,p);
      stateAt=@(time)interpolate(time,t(left),t(right),xl,xr,fl,fr,q);
      tm=fzero(@(time)slope(stateAt(time),q,leg,p,guards,flow,context),[t(left),t(right)],optimset('TolX',1e-13,'Display','off'));
      if tm<=a+1e-8||tm>=b-1e-8,continue;end
      [x,dx]=interpolate(tm,t(left),t(right),xl,xr,fl,fr,q);f=flow.evaluate(tm,x,q,p);g=guards.legValues(x,p);gd=guards.legLieDerivatives(x,f,p);
      th=x(5)+x(s.Leg.AngleIndices(leg));gtt=f(4)+e.s(leg)*(cos(x(5))*f(6)-sin(x(5))*f(5)^2)+ ...
       e.l_0(leg)*(cos(th)*(f(5)+f(s.Leg.AngleIndices(leg)))^2+sin(th)*(f(6)+f(s.Leg.RateIndices(leg))));
      candidates{end+1}=struct('time',tm,'value',g(leg),'gdot',gd(leg),'gtt',gtt,'state',x,'mode',q, ...
       'bracket',[t(left),t(right)],'step',t(right)-t(left),'flow_defect',norm(dx-f,Inf), ...
       'interval_index',interval,'interval',[a,b],'cycle_phase',tm/T,'leg_index',leg); %#ok<AGROW>
     end
     profiles{end+1}=struct('stride',stride,'offset',offset,'candidates',{candidates}); %#ok<AGROW>
    end
   end
   finest=profiles{1}.candidates;featureStart=numel(features);
   counts=cellfun(@(profile)numel(profile.candidates),profiles);countConsistent=all(counts==counts(1));
   for k=1:numel(finest)
    checkContext(context);
    feature=finest{k};matched={feature};consistent=true;
    for j=2:numel(profiles)
     candidates=profiles{j}.candidates;
     if isempty(candidates),consistent=false;continue;end
     [distance,index]=min(cellfun(@(r)abs(r.time-feature.time),candidates));
     if distance>.01*min(feature.time-a,b-feature.time),consistent=false;continue;end
     matched{end+1}=candidates{index}; %#ok<AGROW>
    end
    uncertainty=max(abs(cellfun(@(r)r.value,matched)-feature.value))+256*eps(max(1,norm(feature.state,Inf)));
    feature.empirical_uncertainty=uncertainty;feature.uncertainty_is_validated_bound=false;feature.coarsening_consistent=consistent;
    feature.time_coarsening_variation=max(abs(cellfun(@(r)r.time,matched)-feature.time));
    feature.interpolation_kind='native-flow cubic Hermite';if ~any(q),feature.interpolation_kind='exact ballistic body plus native-flow cubic Hermite legs';end
    x=feature.state;surface=x;surface(3)=surface(3)-feature.value;theta=x(5)+x(s.Leg.AngleIndices(leg));
    projected=reset.projectedAngularRate(surface,leg,p);hx=x(2)-e.s(leg)*sin(x(5))*x(6);hy=x(4)+e.s(leg)*cos(x(5))*x(6);
    feature.hypothetical_zero_guard=struct('height_shift',-feature.value,'rate_jump',projected-x(s.Leg.RateIndices(leg)), ...
     'post_reset_radial_rate',hy*cos(theta)-hx*sin(theta),'cos_absolute_angle',cos(theta),'reset_applied',false, ...
     'downward_chart',cos(theta)>0,'hypothetical_only',true);
    feature.proper_interior=true;feature.non_degenerate_stationary_minimum=feature.gtt>1e-4;
    feature.qualified=consistent&&feature.non_degenerate_stationary_minimum&&isfinite(uncertainty)&&feature.value>100*uncertainty;
    features{end+1}=feature; %#ok<AGROW>
   end
   spanResolved=countConsistent&&all(cellfun(@(f)f.qualified,features(featureStart+1:end)));legResolved=legResolved&&spanResolved;
   spans{end+1}=struct('interval_index',interval,'interval',[a,b],'actual_mode',q,'profiles',{profiles}, ...
    'stationary_feature_counts',counts,'feature_count_consistent',countConsistent, ...
    'no_stationary_feature_detected',isempty(finest),'qualified',spanResolved); %#ok<AGROW>
  end
  if isempty(features),selected=struct();minimum=NaN;uniqueFeature=false;
  else
   [values,order]=sort(cellfun(@(f)f.value,features));selected=features{order(1)};minimum=values(1);
   gap=Inf;if numel(values)>1,gap=values(2)-values(1);end
   uniqueFeature=selected.coarsening_consistent&&gap>100*selected.empirical_uncertainty;selected.competing_stationary_minimum_gap=gap;
  end
  legs{leg}=struct('leg',s.Leg.Names{leg},'actual_swing_spans',{spans},'stationary_features',{features}, ...
   'included',true,'available',~isempty(features),'selected',selected,'minimum',minimum,'unique_resolved_feature_within_leg',uniqueFeature, ...
   'all_proper_interior_minima_resolved',legResolved,'expected_contact_zeros_excluded',true);
 end
 % Other-leg physical boundaries and the periodic section are inspected
 % separately: no interpolation crosses a reset or closes a residual jump.
 for k=1:numel(contact.knots)
  checkContext(context);
  time=contact.knots(k);if time==T,continue;end
  if time==0
   [xm,qm]=HybridCycleData_v3.sample(data,data.start_time+T,'left');[xp,qp]=HybridCycleData_v3.sample(data,data.start_time,'right');
  else
   [xm,qm]=HybridCycleData_v3.sample(data,data.start_time+time,'left');[xp,qp]=HybridCycleData_v3.sample(data,data.start_time+time,'right');
  end
  fm=flow.evaluate(time,xm.',qm.',p);fp=flow.evaluate(time,xp.',qp.',p);gm=guards.legValues(xm.',p);gp=guards.legValues(xp.',p);
  dm=guards.legLieDerivatives(xm.',fm,p);dp=guards.legLieDerivatives(xp.',fp,p);
  for leg=indices
   if qm(leg)||qp(leg),continue;end
   boundaries{end+1}=struct('time',time,'periodic_section_boundary',time==0,'leg',s.Leg.Names{leg}, ...
    'left_guard',gm(leg),'right_guard',gp(leg),'left_slope',dm(leg),'right_slope',dp(leg), ...
    'possible_stationary_boundary',abs(dm(leg))<1e-7||abs(dp(leg))<1e-7||(dm(leg)<0&&dp(leg)>0)); %#ok<AGROW>
  end
 end
 minima=cellfun(@(r)r.minimum,legs);finite=isfinite(minima);globalMinimum=min(minima(finite));tied=[];
 for leg=find(finite)
  f=legs{leg}.selected;if abs(f.value-globalMinimum)<=max(1e-10,100*f.empirical_uncertainty),tied(end+1)=leg;end %#ok<AGROW>
 end
boundaryAmbiguity=any(cellfun(@(b)b.possible_stationary_boundary,boundaries));
resolved=all(cellfun(@(leg)leg.all_proper_interior_minima_resolved,legs))&&~boundaryAmbiguity;
owner='';if ~isempty(context),owner=context.Identity;end;checkContext(context);
result=struct('schema','pure-native-whole-cycle-swing-features-v1','period',T,'leg_indices',indices, ...
 'physical_contact_knots',contact.knots,'physical_interval_modes',contact.modes,'legs',{legs}, ...
 'mode_boundary_diagnostics',{boundaries},'boundary_stationary_ambiguity',boundaryAmbiguity, ...
 'per_leg_minima',minima,'global_smallest_stationary_value',globalMinimum,'numerically_tied_leg_indices',tied, ...
 'all_requested_interval_scans_complete',true,'all_proper_interior_minima_resolved',resolved,'qualified',resolved, ...
 'run_context_identity',owner,'empirical_only',true,'physical_maps',0,'integrations',0,'resets_applied',0, ...
 'qualification_rule','Observed proper stationary features must have consistent step/offset counts and matches, gtt>1e-4 and value>100*empirical uncertainty; no boundary ambiguity. A consistently monotone span passes without inventing a minimum. This is empirical, not validated all-root or trajectory certification.', ...
 'scope','All requested swing intervals; incident contact zeros excluded. Never interpolate across resets. Nonflight support uses native-flow Hermite; all-flight body is exact. Returned uncertainty is empirical, not a validated trajectory/root bound.');
end
function [x,dx]=interpolate(t,a,b,xa,xb,fa,fb,q)
h=b-a;z=(t-a)/h;x=(2*z^3-3*z^2+1)*xa+(z^3-2*z^2+z)*h*fa+(-2*z^3+3*z^2)*xb+(z^3-z^2)*h*fb;
dx=(6*z^2-6*z)/h*xa+(3*z^2-4*z+1)*fa+(-6*z^2+6*z)/h*xb+(3*z^2-2*z)*fb;
if ~any(q)
 tau=t-a;x(1:6)=[xa(1)+tau*xa(2);xa(2);xa(3)+tau*xa(4)-.5*tau^2;xa(4)-tau;xa(5)+tau*xa(6);xa(6)];
 dx(1:6)=[x(2);0;x(4);-1;x(6);0];
end
end
function value=slope(x,q,leg,p,guards,flow,context),checkContext(context);f=flow.evaluate(0,x,q,p);g=guards.legLieDerivatives(x,f,p);value=g(leg);end
function checkContext(context),if ~isempty(context),context.check();end,end
