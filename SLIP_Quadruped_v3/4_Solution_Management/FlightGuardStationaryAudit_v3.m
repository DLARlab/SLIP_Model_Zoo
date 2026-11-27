function audit=FlightGuardStationaryAudit_v3(system,initialState,parameter,duration,context,options)
%FLIGHTGUARDSTATIONARYAUDIT_V3 Refine guard extrema of a fixed smooth flight.
% Uses the supplied native flow and guards, with no resets or event detector.
% This is a diagnostic smooth extension, not an autonomous return/admission.
% A finite derivative scan can miss stationary points without a sign change.
% Expected endpoint guard zeros and detected interior minima are separate.
if nargin<6,options=struct();end
assert(isa(context,'NumericalRunContext_v3'),'FlightStationary:Context','Supply the existing invocation context.');context.check();
assert(isa(system,'Quadrupedal_Dynamics_v3')&&isscalar(system),'FlightStationary:System','Supply the native quadruped assembly.');
o=struct('InitialTime',0,'RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005, ...
 'ScanStep',.00025,'RootTimeTolerance',1e-12,'DerivativeTolerance',1e-8, ...
 'MaximumScanPoints',50001,'KeepScan',false);
assert(isstruct(options)&&isscalar(options),'FlightStationary:Options','Options must be a scalar struct.');
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'FlightStationary:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
for key={'RelTol','AbsTol','MaxStep','ScanStep','RootTimeTolerance','DerivativeTolerance'}
 validateattributes(o.(key{1}),{'double'},{'scalar','real','finite','positive'});
end
validateattributes(o.InitialTime,{'double'},{'scalar','real','finite'});
validateattributes(o.MaximumScanPoints,{'double'},{'scalar','integer','>=',3,'<=',1000001});
validateattributes(duration,{'double'},{'scalar','real','finite','positive'});
assert(islogical(o.KeepScan)&&isscalar(o.KeepScan),'FlightStationary:KeepScan','KeepScan must be scalar logical.');
s=system.Schema;x=s.validateState(initialState);p=s.validateParameter(parameter);q=false(s.Leg.Count,1);
start=o.InitialTime;finish=start+duration;
assert(isfinite(finish)&&finish>start,'FlightStationary:Time','The finite duration must advance representable time.');
n=max(3,ceil(duration/o.ScanStep)+1);
assert(isfinite(n)&&n<=o.MaximumScanPoints,'FlightStationary:Capacity','The requested scan exceeds MaximumScanPoints; do not silently coarsen it.');
sources=sourceIdentities(system,s,context);owner=context.snapshot();rhsCalls=0;guardFlowCalls=0;
times=linspace(start,finish,n);
assert(all(diff(times)>0),'FlightStationary:TimeResolution','The requested scan is not representable at InitialTime.');
odeOptions=odeset('RelTol',o.RelTol,'AbsTol',o.AbsTol,'MaxStep',o.MaxStep, ...
 'OutputFcn',@(t,y,flag)context.odeCheck(t,y,flag));
sol=ode45(@rhs,[start finish],x,odeOptions);context.check();
states=deval(sol,times);values=zeros(n,s.Leg.Count);rates=values;
for j=1:n
 if mod(j,128)==1,context.check();end
 [values(j,:),rates(j,:)]=atState(times(j),states(:,j));
end
assert(all(isfinite(values),'all')&&all(isfinite(rates),'all'),'FlightStationary:Finite','Guard values and derivatives must stay finite.');
rootOptions=optimset('TolX',o.RootTimeTolerance,'Display','off','FunValCheck','on');legs=cell(s.Leg.Count,1);
for leg=1:s.Leg.Count
 context.check();candidates=times(rates(:,leg)==0);brackets=zeros(0,2);flat=zeros(0,2);
 for j=1:n-1
  a=rates(j,leg);b=rates(j+1,leg);
  if a==0&&b==0,flat(end+1,:)=[times(j),times(j+1)];end %#ok<AGROW>
  if a~=0&&b~=0&&xor(a<0,b<0)
   bracket=[times(j),times(j+1)];
   [t,~,exitflag]=fzero(@(u)guardRate(u,leg),bracket,rootOptions);
   assert(exitflag>0,'FlightStationary:RootFailure','A bracketed stationary point was not refined.');
   candidates(end+1)=t;brackets(end+1,:)=bracket; %#ok<AGROW>
  end
 end
 candidates=sort(candidates(candidates>start&candidates<finish));
 % Deduplicate only indistinguishable floating-point locations, rather than
 % merging distinct stationary points at an event-clustering tolerance.
 if ~isempty(candidates),candidates=candidates([true,diff(candidates)>64*eps(max(1,max(abs(candidates))))]);end
 points=cell(numel(candidates),1);
 for j=1:numel(candidates)
  t=candidates(j);state=deval(sol,t);[g,dg]=atState(t,state);
  h=min([o.ScanStep/8,(t-start)/4,(finish-t)/4]);type='unresolved';left=NaN;right=NaN;
  if t-h<t&&t+h>t
   left=guardRate(t-h,leg);right=guardRate(t+h,leg);
   if left<0&&right>0,type='minimum';elseif left>0&&right<0,type='maximum';end
  end
  points{j}=struct('time',t,'time_from_start',t-start,'guard',g(leg),'guard_derivative',dg(leg), ...
   'side_derivative_times',[t-h,t+h],'side_derivatives',[left,right],'type',type,'state',state, ...
   'derivative_residual_passed',abs(dg(leg))<=o.DerivativeTolerance);
 end
 minima=points(cellfun(@(z)strcmp(z.type,'minimum'),points));minimum=NaN;minimumTime=NaN;
 if ~isempty(minima),[minimum,at]=min(cellfun(@(z)z.guard,minima));minimumTime=minima{at}.time;end
 endpointValues=values([1,end],leg);detectedValues=cellfun(@(z)z.guard,points);
 legs{leg}=struct('leg_index',leg,'leg_name',s.Leg.Names{leg},'endpoint_times',[start finish], ...
  'endpoint_guards',endpointValues,'endpoint_derivatives',rates([1,end],leg), ...
  'stationary_points',{points},'sign_change_brackets',brackets,'flat_scan_intervals',flat, ...
  'minimum_interior_local_minimum',minimum,'minimum_interior_local_minimum_time',minimumTime, ...
  'minimum_over_endpoints_and_detected_stationary',min([endpointValues;detectedValues]), ...
  'refined_roots_passed',all(cellfun(@(z)z.derivative_residual_passed,points)), ...
  'stationary_scan_resolved',isempty(flat)&&all(cellfun(@(z)~strcmp(z.type,'unresolved'),points)));
end
for j=1:numel(sources),verify(sources{j});end
context.check();after=context.snapshot();audit=struct('schema','native-fixed-flight-stationary-guard-audit-v1', ...
 'initial_state',x,'initial_mode',q,'parameter',p,'start_time',start,'duration',duration,'options',o, ...
 'legs',{legs},'ode_rhs_calls',rhsCalls,'diagnostic_guard_flow_calls',guardFlowCalls,'ODE_calls',1, ...
 'scan_sample_count',n,'solver_mesh_sample_count',numel(sol.x),'new_Poincare_entries',after.map_attempts-owner.map_attempts, ...
 'physical_admission_performed',false,'event_selection_performed',false,'state_projection_performed',false, ...
 'all_refined_roots_passed',all(cellfun(@(z)z.refined_roots_passed,legs)), ...
 'all_scanned_stationary_points_resolved',all(cellfun(@(z)z.stationary_scan_resolved,legs)), ...
 'formal_global_minimum_claimed',false,'absence_of_earlier_touchdown_claimed',false, ...
 'scope','Finite sign-change scan and scalar refinement on the native all-flight smooth extension. Unbracketed multiple stationary roots can be missed. Endpoint guard zeros are not interior-margin evidence. No reset, event-ownership, physical-return, periodic, branch-endpoint or interval-proof claim.', ...
 'MATLAB_version',version,'MATLAB_release',version('-release'),'platform',computer, ...
 'method_sources',{sources},'owner_before',owner,'owner_after',after);
if o.KeepScan,audit.scan=struct('time',times,'guard_values',values,'guard_derivatives',rates);end

 function dx=rhs(t,state)
  context.check();rhsCalls=rhsCalls+1;dx=system.flow(t,state,q,p);
 end
 function [g,dg]=atState(t,state)
  context.check();guardFlowCalls=guardFlowCalls+1;dx=system.flow(t,state,q,p);
  g=system.GuardFunctionsComponent.legValues(state,p).';
  dg=system.GuardFunctionsComponent.legLieDerivatives(state,dx,p).';
 end
 function value=guardRate(t,leg)
  [~,d]=atState(t,deval(sol,t));value=d(leg);
 end
end
function refs=sourceIdentities(system,s,context)
names={mfilename,class(system),class(system.ContinuousDynamicsComponent),class(system.GuardFunctionsComponent),class(s),class(context),'ode45','deval','fzero','RoundSHA256_v3'};
files=cellfun(@which,names,'UniformOutput',false);files=unique(files,'stable');refs=cell(size(files));
for k=1:numel(files),f=files{k};d=dir(f);assert(isscalar(d)&&~d.isdir,'FlightStationary:Source','An executed method source is unavailable.');refs{k}=struct('path',f,'bytes',d.bytes,'sha256',RoundSHA256_v3(f));end
end
function verify(ref)
d=dir(ref.path);assert(isscalar(d)&&~d.isdir&&d.bytes==ref.bytes&&strcmp(RoundSHA256_v3(ref.path),ref.sha256), ...
 'FlightStationary:SourceChanged','An executed method source changed during the diagnostic.');
end
