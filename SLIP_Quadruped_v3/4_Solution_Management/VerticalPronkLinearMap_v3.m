function result=VerticalPronkLinearMap_v3(height,parameter,context,options)
%VERTICALPRONKLINEARMAP_V3 Restricted energy-leaf map of vertical pronking.
% This is a model-specific linear diagnostic, not an orbit simulator or an
% admission path. The vertical source is an analytic UNADMITTED definition.
% Native all-guard return, shared admission and fine replays remain required.
if nargin<4,options=struct();end
assert(isa(context,'NumericalRunContext_v3'));context.check();
o=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005, ...
 'CheckNativeKernel',true,'NativeRelativeSteps',[1e-5 5e-6 2.5e-6], ...
 'NativeNormalizedTolerance',1e-7,'CoordinateScale',ones(3,1));
for key=fieldnames(options).',assert(isfield(o,key{1}),'VerticalPronk:Option','Unknown option.');o.(key{1})=options.(key{1});end
schema=QuadrupedSchema_v3.shared();p=schema.validateParameter(parameter);e=schema.expandParameters(p);
assert(all(e.k_l==e.k_l(1))&&all(e.k_s==e.k_s(1))&&e.k_s(1)>0 ...
 &&all(e.l_0==e.l_0(1))&&all(e.rsla==0)&&e.l_com==.5&&isfinite(e.j_pitch)&&e.j_pitch>0, ...
 'VerticalPronk:Parameters','Require uniform radial/swing/rest-length parameters, zero rest angles, centered balanced geometry and finite positive pitch inertia.');
K=sum(e.k_l);ell=e.l_0(1);Omega=sqrt(e.k_s(1))/ell;radialOmega=sqrt(K);
validateattributes(height,{'numeric'},{'real','scalar','finite'});
assert(height>ell&&height<K*ell^2/2,'VerticalPronk:HeightDomain','The supported strictly compressive, positive-hip vertical family requires ell<h<K*ell^2/2.');
for key={'RelTol','AbsTol','MaxStep','NativeNormalizedTolerance'}
 validateattributes(o.(key{1}),{'numeric'},{'real','scalar','finite','positive'});
end
assert(islogical(o.CheckNativeKernel)&&isscalar(o.CheckNativeKernel));
validateattributes(o.NativeRelativeSteps,{'numeric'},{'real','finite','positive','vector'});
assert(all(o.NativeRelativeSteps<.1),'VerticalPronk:DifferenceSteps','Kernel conformance steps must be relative perturbations smaller than0.1.');
validateattributes(o.CoordinateScale,{'numeric'},{'real','finite','positive','vector','numel',3});
D=diag(o.CoordinateScale(:));flightTime=sqrt(2*(height-ell));a0=1/K;equilibrium=ell-a0;
stanceTime=(2*pi-2*atan(flightTime/(radialOmega*a0)))/radialOmega;
minimumHipHeight=equilibrium-sqrt(a0^2+flightTime^2/K);
assert(minimumHipHeight>0&&isfinite(stanceTime),'VerticalPronk:NumericalHeight','Positive analytic hip clearance was lost numerically; no continuation or endpoint inference follows.');
x0=zeros(14,1);x0(schema.State.y)=height;
counts=struct('linear_ODE_attempts',0,'linear_ODE_completed',0,'linear_ODE_RHS',0,'linear_ODE_RHS_completed',0, ...
 'native_flow_point_calls',0,'native_reset_public_calls',0,'native_guard_public_calls',0, ...
 'native_transition_public_calls',0,'actual_Poincare_entries',0);
source=struct('initial_state',x0,'initial_mode',false(4,1),'parameter',p,'mechanical_energy',height, ...
 'downward_flight_duration',flightTime,'stance_duration',stanceTime,'upward_flight_duration',flightTime, ...
 'expected_period',2*flightTime+stanceTime,'expected_TD_time',flightTime,'expected_LO_time',flightTime+stanceTime, ...
 'minimum_stance_hip_height',minimumHipHeight,'physical_height_domain',[ell K*ell^2/2], ...
 'orbit_admitted',false,'scope','Analytic unit-mass/gravity vertical family definition only. No trajectory, Map or createOrbit acceptance API.');
result=struct('schema','vertical-pronk-restricted-energy-leaf-linear-map-v1','source_definition',source, ...
 'parameter',p,'height',height,'K',K,'ell',ell,'swing_frequency',Omega,'radial_frequency',radialOmega, ...
 'coordinate_names',{{'vx','common_alpha','common_angular_rate'}},'registered_coordinate_scale',o.CoordinateScale(:), ...
 'integration_settings',o,'computed',false,'native_return_conformance_verified',false,'criticality_certified',false, ...
 'simple_bifurcation_theorem_applied',false,'physical_cycle_admission_performed',false, ...
 'count_scope','One direct 2x2 linear coefficient ODE. Point counters count direct public native calls; their internal subcalls are not separately counted. No physical trajectory ODE or Poincare return is performed.');
try
 counts.linear_ODE_attempts=counts.linear_ODE_attempts+1;
 opts=odeset('RelTol',o.RelTol,'AbsTol',o.AbsTol,'MaxStep',o.MaxStep, ...
  'OutputFcn',@(t,y,flag)NumericalRunContext_v3.outputCheck(context,[],t,y,flag));
 initial=eye(2);solution=ode45(@fundamental,[0 stanceTime],initial(:),opts);context.check();
 assert(abs(solution.x(end)-stanceTime)<=128*eps(max(1,stanceTime)),'VerticalPronk:IncompleteODE','Linear phase did not reach its declared endpoint.');
 counts.linear_ODE_completed=counts.linear_ODE_completed+1;M=reshape(solution.y(:,end),2,2);
 assert(all(isfinite(M(:))),'VerticalPronk:NonfiniteMatrix','Linear fundamental matrix is nonfinite.');
 theta=Omega*flightTime;c=cos(theta);s=sin(theta);C=cos(2*theta);S=sin(2*theta);
 down=[0,-ell*c,-ell*s/Omega;1,0,0];
 up=[0,1;-c/ell+flightTime*s/(Omega*ell^2),-s/(Omega*ell); ...
  Omega*s/ell+flightTime*c/ell^2,-c/ell];
 A=up*M*down;a=M(1,1);b=M(1,2);cc=M(2,1);d=M(2,2);
 N=[d,-cc*ell; ...
  -C*b/ell+(S/Omega)*(flightTime*b/ell^2-d/ell), ...
  C*a+(S/Omega)*(cc-flightTime*a/ell)];
 theoreticalDet=1-d-(a-1)*C+(S/Omega)*((flightTime/ell)*(a-1)-cc);
 factorDet=2*c*(-(a-1)*c+((flightTime/ell)*(a-1)-cc)*s/Omega);
 fullLift=zeros(14,3);fullLift(schema.State.dx,1)=1;
 fullLift(schema.Leg.AngleIndices,2)=1;fullLift(schema.Leg.RateIndices,3)=1;
 result.stance_fundamental=M;result.downward_TD_map=down;result.upward_LO_map=up;
 result.energy3_matrix=A;result.scaled_energy3_matrix=D\A*D;result.reduced2_matrix=N;
 result.all_energy3_values=eig(A);result.all_reduced2_values=eig(N);
 result.full14_energy_leaf_lift=fullLift;result.pronk4_energy_leaf_lift=[1 0 0;0 0 0;0 1 0;0 0 1];
 result.positive_unit_characteristic=det(eye(3)-A);result.negative_unit_characteristic=det(eye(3)+A);
 result.reduced_positive_unit_characteristic=det(eye(2)-N);
 result.wronskian_one_formula=theoreticalDet;result.symmetric_factor_formula=factorDet;
 result.numerical_structure=struct('wronskian_error',abs(det(M)-1),'stance_reciprocity_error',abs(a-d), ...
  'energy3_determinant',det(A),'full_reduced_determinant_difference',abs(det(eye(3)-A)-det(eye(2)-N)), ...
  'wronskian_formula_difference',abs(det(eye(2)-N)-theoreticalDet), ...
  'factor_formula_difference',abs(theoreticalDet-factorDet));
 result.computed=true;
 if o.CheckNativeKernel,result.native_kernel_point_conformance=nativeKernel();
 else,result.native_kernel_point_conformance=struct('performed',false,'qualified',false);end
 result.numerical_structure_qualified=abs(det(M)-1)<=1e-7&&abs(a-d)<=1e-7*max(1,norm(M,inf)) ...
  &&result.numerical_structure.full_reduced_determinant_difference<=1e-7*max(1,norm(A,inf));
 result.acquisition_linear_diagnostic_qualified=result.numerical_structure_qualified&&result.native_kernel_point_conformance.qualified;
catch err
 result.failure=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);
 result.acquisition_linear_diagnostic_qualified=false;
end
result.counts=counts;result.run_context=context.snapshot();
result.scope='Restricted native-model linear diagnostic only. All eigenvalues including zero and negative-unit candidates are retained. Native return/PIP admission/fine/energy-leaf finite-difference conformance and any actual nonzero child require separate work. No validated bounds or branch/exhaustion theorem.';

 function [y,dy]=vertical(t)
  y=equilibrium+a0*cos(radialOmega*t)-flightTime/radialOmega*sin(radialOmega*t);
  dy=-a0*radialOmega*sin(radialOmega*t)-flightTime*cos(radialOmega*t);
 end
 function derivative=fundamental(t,v)
  counts.linear_ODE_RHS=counts.linear_ODE_RHS+1;context.check();[y,~]=vertical(t);
  assert(y>0,'VerticalPronk:HipBoundary','Linear coefficient reaches a hip-height boundary.');
  coefficient=[0,1;K*(ell-y)/y,0];derivative=coefficient*reshape(v,2,2);derivative=derivative(:);
  counts.linear_ODE_RHS_completed=counts.linear_ODE_RHS_completed+1;
 end
 function check=nativeKernel()
  flow=ContinuousDynamics_v3(schema);reset=ResetMap_v3(schema);guards=GuardFunctions_v3(schema);transition=ModeTransition_v3(schema);
  times=linspace(0,stanceTime,5);rows=cell(1,numel(times));maxDefect=0;invarianceDefect=0;verticalDefect=0;
  for index=1:numel(times)
   context.check();[y,dy]=vertical(times(index));base=zeros(14,1);base(schema.State.y)=y;base(schema.State.dy)=dy;
   counts.native_flow_point_calls=counts.native_flow_point_calls+1;native=flow.evaluate(times(index),base,true(4,1),p);
   expected=zeros(14,1);expected(schema.State.y)=dy;expected(schema.State.dy)=K*(ell-y)-1;
   verticalDefect=max(verticalDefect,norm(native-expected,inf)/max(1,norm(expected,inf)));
   matrices=cell(1,numel(o.NativeRelativeSteps));analytic=[0 1;K*(ell-y)/y 0];errors=zeros(size(matrices));
   for stepIndex=1:numel(matrices)
    step=o.NativeRelativeSteps(stepIndex);J=zeros(2);
    for axis=1:2
     delta=step*min([1 ell y]);if axis==2,delta=step*max(1,radialOmega*ell);end
     plus=kernelPoint(axis,delta,base,y,times(index));minus=kernelPoint(axis,-delta,base,y,times(index));
     J(:,axis)=(plus-minus)/(2*delta);
    end
    matrices{stepIndex}=J;errors(stepIndex)=norm(J-analytic,inf)/max(1,norm(analytic,inf));
   end
   maxDefect=max(maxDefect,max(errors));rows{index}=struct('stance_time',times(index),'height',y, ...
    'analytic_kernel',analytic,'relative_steps',o.NativeRelativeSteps,'native_difference_matrices',{matrices},'normalized_errors',errors);
  end
  idsTD=schema.Event.IDs(schema.Event.IsTouchdown);idsLO=schema.Event.IDs(~schema.Event.IsTouchdown);
  endpoints=cell(1,2);
  for endpoint=1:2
   x=zeros(14,1);x(schema.State.y)=ell;x(schema.State.dy)=(2*endpoint-3)*flightTime;q=repmat(endpoint==2,4,1);
   ids=idsTD;if endpoint==2,ids=idsLO;end
   counts.native_flow_point_calls=counts.native_flow_point_calls+1;f=flow.evaluate(0,x,q,p);
   counts.native_guard_public_calls=counts.native_guard_public_calls+1;g=guards.legValues(x,p);
   counts.native_guard_public_calls=counts.native_guard_public_calls+1;dg=guards.legLieDerivatives(x,f,p);
   counts.native_reset_public_calls=counts.native_reset_public_calls+1;after=reset.applyBatch(ids,0,x,q,p);
   counts.native_transition_public_calls=counts.native_transition_public_calls+1;mode=transition.applyBatch(ids,q);
   endpoints{endpoint}=struct('guard_values',g,'guard_Lie',dg,'state_before',x,'state_after',after,'mode_after',mode, ...
    'reset_error',norm(after-x,inf),'guard_slope_error',norm(dg-x(schema.State.dy),inf));
  end
  gate=maxDefect<=o.NativeNormalizedTolerance&&verticalDefect<=o.NativeNormalizedTolerance&&invarianceDefect<=o.NativeNormalizedTolerance ...
   &&all(cellfun(@(r)r.reset_error<=1e-12&&r.guard_slope_error<=1e-12&&norm(r.guard_values,inf)<=1e-12,endpoints)) ...
   &&all(endpoints{1}.mode_after)&&~any(endpoints{2}.mode_after);
  check=struct('performed',true,'qualified',gate,'stance_samples',{rows},'endpoint_checks',{endpoints}, ...
   'maximum_normalized_kernel_error',maxDefect,'maximum_normalized_vertical_field_error',verticalDefect, ...
   'maximum_pitch_and_pronk_invariance_error',invarianceDefect,'registered_normalized_tolerance',o.NativeNormalizedTolerance, ...
   'scope','Native flow/reset/guard kernel point conformance only. The physical stance-rate retraction and constant-length second-order transverse correction avoid a spurious tensile offset at endpoint finite differences.');
  function v=kernelPoint(axis,delta,base,y,t)
   context.check();z=0;vx=0;if axis==1,z=delta;else,vx=delta;end
   x=base;x(schema.State.y)=sqrt(y^2-z^2);x(schema.State.dx)=vx;x(schema.Leg.AngleIndices)=-atan2(z,x(schema.State.y));
   for leg=1:4,counts.native_reset_public_calls=counts.native_reset_public_calls+1;x(schema.Leg.RateIndices(leg))=reset.projectedAngularRate(x,leg,p);end
   counts.native_flow_point_calls=counts.native_flow_point_calls+1;f=flow.evaluate(t,x,true(4,1),p);
   invarianceDefect=max(invarianceDefect,max(abs([f(schema.State.phi);f(schema.State.dphi); ...
    f(schema.Leg.AngleIndices)-f(schema.Leg.AngleIndices(1));f(schema.Leg.RateIndices)-f(schema.Leg.RateIndices(1))])));
   v=[f(schema.State.x);f(schema.State.dx)];
  end
 end
end
