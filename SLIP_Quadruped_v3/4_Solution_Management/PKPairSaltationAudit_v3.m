function audit=PKPairSaltationAudit_v3(options)
%PKPAIRSALTATIONAUDIT_V3 Saved-state physical LR saltation limits.
% No ODE or return map is executed. Rectangular physical chart transport is
% used across TD/LO; an inverse reset is never constructed.
if nargin<1,options=struct();end
o=struct('RunContext',[],'SourceFile','','ExpectedSHA','', ...
 'ResetFDSteps',[1e-5 5e-6 2.5e-6],'OutputFile','');
for key=fieldnames(options).',assert(isfield(o,key{1}));o.(key{1})=options.(key{1});end
ctx=o.RunContext;assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();
assert(~isempty(o.SourceFile)&&isfile(o.SourceFile)&&~isempty(o.OutputFile)&&~isfile(o.OutputFile), ...
 'PKPairSaltation:Files','Supply an immutable physical source and fresh explicit diagnostic output.');
source=identity(o.SourceFile);
if ~isempty(o.ExpectedSHA),assert(strcmp(source.sha256,o.ExpectedSHA));end
z=load(source.path,'orbit','report','record','fine');orbit=z.orbit;report=z.report;p=orbit.parameter(:);s=QuadrupedSchema_v3.shared();
assert(isequal(p,[10;10;20;20;1;1;0;0;2;.5])&&z.record.paper_qualified&&report.accepted&& ...
 numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates))&& ...
 numel(z.fine)==2&&all(cellfun(@(f)f.passed,z.fine))&&strcmp(report.classification.validated_gait_type,'PK'));
[nativePolicy,policy]=RecordedReturnPolicy_v3(report);assert(policy.complete&&isa(nativePolicy,'BLMarkedApexReturnPolicy_v3')&&nativePolicy.BLTouchdownsPerReturn==1);
system=Quadrupedal_Dynamics_v3();flow=system.ContinuousDynamicsComponent;reset=system.ResetMapComponent;guards=system.GuardFunctionsComponent;transition=system.ModeTransitionComponent;
data=HybridCycleData_v3.unpack(orbit);events=HybridCycleData_v3.physicalEvents(data);groups={};j=1;
while j<=numel(events),last=j;while last<numel(events)&&abs(events(last+1).cycle_time-events(j).cycle_time)<1e-9,last=last+1;end;groups{end+1}=j:last;j=last+1;end %#ok<AGROW>
assert(numel(groups)==2&&numel(events)==8);rows=cell(1,2);flowCalls=0;resetCalls=0;
try
for cohort=1:2
 ctx.check();ev=events(groups{cohort});assert(numel(ev)==4&&numel(unique([ev.leg_index]))==4&&numel(unique(string({ev.kind})))==1);
 before=data.history(ev(1).history_index);after=data.history(ev(end).history_index);x=before.state_before(:);q=s.validateMode(before.mode_before);t=before.time;
 kind=char(ev(1).kind);ids=zeros(1,4);for k=1:4,leg=ev(k).leg_index;ids(leg)=s.eventId(data.history(ev(k).history_index).guard_id);end
 assert(isequal(q(1),q(2))&&isequal(q(3),q(4))&&all(q==q(1)));
 [Bpre,Lpre,chartPre]=lrChart(x,q,s,p);g=guards.legValues(x,p);allPost=apply(1:4,x,q);qpost=transition.applyBatch(ids,q);
 [Bpost,Lpost,chartPost]=lrChart(allPost,qpost,s,p);pairs={1:2,3:4};basePair=cell(1,2);pairSteps=cell(2,numel(o.ResetFDSteps));
 for pair=1:2
  basePair{pair}=factor(pairs{pair},x,q,t);
  for h=1:numel(o.ResetFDSteps)
   fd=FiniteDifferenceJacobian_v3(struct('Method','central','RelativeStep',o.ResetFDSteps(h)));
   [J,~,detail]=fd.compute(@(v)apply(pairs{pair},v,q),x);
   pairSteps{pair,h}=struct('relative_step',o.ResetFDSteps(h),'native_difference_matrix',J,'analytic_difference_norm',norm(J-basePair{pair}.DR,inf),'diagnostics',detail);
  end
 end
 chains=cell(1,2);orders={[1 2],[2 1]};
 for order=1:2
  xwork=x;qwork=q;physicalProduct=eye(size(Bpre,2));ambientProduct=eye(14);factors=cell(1,2);
  for k=1:2
   pair=orders{order}(k);[Bin,Lin,inChart]=lrChart(xwork,qwork,s,p);a=factor(pairs{pair},xwork,qwork,t);
   next=apply(pairs{pair},xwork,qwork);qnext=transition.applyBatch(ids(pairs{pair}),qwork);[Bout,Lout,outChart]=lrChart(next,qnext,s,p);
   T=Lout*a.S*Bin;reconstruction=a.S*Bin-Bout*T;
   a.physical_transport=T;a.input_chart=inChart;a.output_chart=outChart;a.output_tangent_error=norm(reconstruction,inf);
   a.physical_input_left_inverse_error=norm(Lin*Bin-eye(size(Bin,2)),inf);a.physical_output_left_inverse_error=norm(Lout*Bout-eye(size(Bout,2)),inf);
   factors{k}=a;physicalProduct=T*physicalProduct;ambientProduct=a.S*ambientProduct;xwork=next;qwork=qnext;
  end
  chains{order}=struct('pair_order',orders{order},'factors',{factors},'physical_product',physicalProduct,'ambient_product',ambientProduct, ...
   'final_reset_state',xwork,'final_mode',qwork,'actual_batch_state_error',norm(xwork-after.state_after(:),inf), ...
   'ambient_action_reconstruction_error',norm(ambientProduct*Bpre-Bpost*physicalProduct,inf));
 end
 commonDifference=norm(chains{1}.physical_product-chains{2}.physical_product,inf);
 nH=basePair{1}.guard_gradient;nF=basePair{2}.guard_gradient;vH=basePair{1}.incoming_slope;vF=basePair{2}.incoming_slope;
 gap=(-nF/vF+nH/vH)*Bpre;witness=gap.'/norm(gap);assert(norm(gap)>1e-5);
 nativePreFlow=evaluate(x,q,t);nativePostFlow=evaluate(allPost,qpost,t);preTangency=norm(chartPre.constraint_gradient*nativePreFlow,inf);postTangency=norm(chartPost.constraint_gradient*nativePostFlow,inf);
 rates=s.Leg.RateIndices;radial=radialRate(allPost);targetProperPost=(1-2*double(qpost(:))).*guards.legLieDerivatives(allPost,nativePostFlow,p);
 timeGap=orbit.period-ev(1).cycle_time;if cohort==1,timeGap=events(groups{2}(1)).cycle_time-ev(1).cycle_time;end
 ownRows=[s.Leg.AngleIndices,s.Leg.RateIndices];scalarSupport=[];
 for leg=1:4
  a=scalarFactor(leg,x,q,t);otherRows=setdiff(1:14,[s.Leg.AngleIndices(leg),s.Leg.RateIndices(leg)]);otherColumns=setdiff(ownRows,[s.Leg.AngleIndices(leg),s.Leg.RateIndices(leg)]);
  A=a.S-eye(14);scalarSupport(end+1)=max([norm(a.jump(otherRows),inf),norm(A(:,otherColumns),inf),norm(A(otherRows,:),inf)]); %#ok<AGROW>
 end
 fdError=max(cellfun(@(v)v.analytic_difference_norm,pairSteps),[],'all');
 gates=struct('localized_native_cohort',max(abs(g))<1e-10,'strict_incoming_slopes',min(abs([vH vF]))>1e-3, ...
  'postreset_enters_correct_domains',min(targetProperPost)>.1,'reset_matches_saved_batch',all(cellfun(@(c)c.actual_batch_state_error<1e-10,chains)), ...
  'analytic_reset_multistep_conformance',fdError<1e-6,'common_physical_products',commonDifference<1e-8, ...
  'physical_chart_tangency',max(preTangency,postTangency)<1e-8,'scalar_own_leg_support',max(scalarSupport)<1e-8, ...
  'positive_cohort_gap',timeGap>1e-4,'nontrivial_two_pair_order_covector',norm(gap)>1e-5);
 rows{cohort}=struct('kind',kind,'time',t,'source_history_indices',[ev.history_index],'state_before',x,'mode_before',q, ...
  'state_after',allPost,'mode_after',qpost,'guard_values',g,'incoming_pair_slopes',[vH vF], ...
  'native_angular_rate_jumps',allPost(rates)-x(rates),'native_postreset_radial',radial,'proper_postreset_guard_derivatives',targetProperPost, ...
  'input_physical_chart',chartPre,'output_physical_chart',chartPost,'pair_base_factors',{basePair},'reset_step_checks',{pairSteps}, ...
  'pair_order_chains',{chains},'maximum_pair_order_physical_product_difference',commonDifference,'scalar_own_leg_support_errors',scalarSupport, ...
  'first_order_FminusH_time_gap_covector_in_input_chart',gap,'H_first_unit_witness',witness,'F_first_unit_witness',-witness, ...
  'input_flow_constraint_tangency_error',preTangency,'output_flow_constraint_tangency_error',postTangency, ...
  'registered_numerical_gates',gates,'all_registered_gates',all(structfun(@logical,gates)), ...
  'actual_global_section_cones_computed',false,'local_cone_scope','Both strict local pair-time halfspaces are nonempty; whole-cycle section cones need propagation through native variational flows.');
 fprintf('PAIR_SALTATION %s dims%dx%d slopes[%.12g %.12g] orderdiff%.12g support%.12g FD%.12g gates%d\n',kind,size(chains{1}.physical_product),vH,vF,commonDifference,max(scalarSupport),fdError,rows{cohort}.all_registered_gates);
 if cohort==1,TD=struct('state',x,'mode',q,'time',t,'ids',ids);end
end
% Nonzero incoming TD rate jumps are permitted in the flight domain. Check
% both an LR-preserving example and a leg-splitting algebraic example. The
% latter is not advertised as full-ambient feasible-return coverage.
t=TD.time;ids=TD.ids;rateShifts={[.1;.1;-.15;-.15],[.11;-.07;.13;-.09]};nonzeroJumpChecks=cell(1,2);orders=perms(1:4);
for test=1:2
 x=TD.state;q=TD.mode;x(s.Leg.RateIndices)=x(s.Leg.RateIndices)+rateShifts{test};common=cell(1,4);expected=eye(14);cross=zeros(4);allProducts=cell(1,24);
 for leg=1:4,common{leg}=scalarFactor(leg,x,q,t);expected=expected+common{leg}.S-eye(14);end
 for i=1:4,for j=1:4,if i~=j,cross(i,j)=norm((common{i}.S-eye(14))*(common{j}.S-eye(14)),inf);end,end,end
 batch=apply(1:4,x,q);spread=0;stateSpread=0;
 for order=1:24
  work=x;mode=q;product=eye(14);
  for leg=orders(order,:),a=scalarFactor(leg,work,mode,t);product=a.S*product;work=apply(leg,work,mode);mode=transition.apply(ids(leg),mode);end
  allProducts{order}=product;spread=max(spread,norm(product-expected,inf));stateSpread=max(stateSpread,norm(work-batch,inf));
 end
 nonzeroJumpChecks{test}=struct('incoming_rate_shifts',rateShifts{test},'LR_preserved',test==1,'native_rate_jumps',batch(s.Leg.RateIndices)-x(s.Leg.RateIndices), ...
  'common_scalar_factors',{common},'all24_products',{allProducts},'leg_orders',orders,'cross_product_norms',cross, ...
  'maximum_product_error_from_I_plus_sum',spread,'maximum_reset_state_spread',stateSpread, ...
  'all_incoming_slopes_strict',all(cellfun(@(v)v.incoming_slope<-.001,common)), ...
  'algebraic_product_gate',spread<1e-8&&stateSpread<1e-10&&max(cross,[],'all')<1e-8, ...
  'full_ambient_feasible_cone_coverage_claimed',false,'scope','Pointwise native scalar products at a nonperiodic same-surface TD state, including explicitly nonzero incoming reset jumps; no ODE or acceptance.');
 fprintf('NONZERO_JUMP_TEST%d product%.12g cross%.12g state%.12g\n',test,spread,max(cross,[],'all'),stateSpread);
end
names={'ContinuousDynamics_v3','GuardFunctions_v3','ResetMap_v3','ModeTransition_v3','QuadrupedPhysicalChart_v3','FiniteDifferenceJacobian_v3','RecordedReturnPolicy_v3','HybridCycleData_v3'};
audit=struct('schema','native-PK-LR-pair-saltation-limits-physical-tangent-v1','source',source,'policy',policy, ...
 'helper_source',identity([mfilename('fullpath'),'.m']),'method_sources',{cellfun(@(n)identity(which(n)),names,'UniformOutput',false)}, ...
 'actual_energy',z.record.actual_energy,'cohorts',{rows},'nonzero_TD_jump_tests',{nonzeroJumpChecks}, ...
 'all_instantaneous_gates',all(cellfun(@(r)r.all_registered_gates,rows))&&all(cellfun(@(r)r.algebraic_product_gate&&r.all_incoming_slopes_strict,nonzeroJumpChecks)), ...
 'actual_Poincare_entries',0,'actual_smooth_ODE_segments',0,'native_flow_point_evaluations',flowCalls,'native_reset_point_evaluations',resetCalls, ...
 'full_return_derivative_computed',false,'global_feasible_cone_coverage_verified',false,'common_return_first_derivative_qualified',false, ...
 'C2_claimed',false,'validated_bounds',false,'physical_cycle_admission_performed',false,'run_context',ctx.snapshot(), ...
 'scope','Native pointwise saltation products with analytic reset derivatives, multistep conformance and rectangular LR chart transport. Local two-pair time cones only; no scheduled cycle is accepted. Finite-selection theorem requires separate whole-itinerary coverage/mark/section and smooth-flow transport.');
assert(strcmp(RoundSHA256_v3(source.path),source.sha256));assert(~isfile(o.OutputFile));if ~isfolder(fileparts(o.OutputFile)),mkdir(fileparts(o.OutputFile));end
stage=[tempname(fileparts(o.OutputFile)),'.mat'];save(stage,'audit','-v7.3');movefile(stage,o.OutputFile);
catch err
 failure=struct('source',source,'identifier',err.identifier,'message',err.message,'stack',err.stack, ...
  'native_flow_point_evaluations',flowCalls,'native_reset_point_evaluations',resetCalls,'actual_Poincare_entries',0,'actual_smooth_ODE_segments',0, ...
  'helper_source',identity([mfilename('fullpath'),'.m']),'run_context',ctx.snapshot(),'completed_cohorts',{rows});
 if ~isfolder(fileparts(o.OutputFile)),mkdir(fileparts(o.OutputFile));end
 failureFile=[o.OutputFile,'.failure_',char(java.util.UUID.randomUUID()),'.mat'];save(failureFile,'failure','-v7.3');
 fprintf('PK_PAIR_FAILURE_RETAINED %s pointflow%d reset%d ODE0 maps0\n',failureFile,flowCalls,resetCalls);rethrow(err);
end
 function f=evaluate(x,q,t),ctx.check();flowCalls=flowCalls+1;f=flow.evaluate(t,x,q,p);end
 function y=apply(legs,x,q),ctx.check();resetCalls=resetCalls+1;y=reset.applyBatch(ids(legs),t,x,q,p);end
 function a=factor(legs,x,q,t)
  fac_R=eye(14);fac_work=x;fac_mode=q;
  for fac_leg=legs
   fac_DR=analyticDR(fac_work,fac_leg,s,p);fac_R=fac_DR*fac_R;
   fac_work=apply(fac_leg,fac_work,fac_mode);fac_mode=transition.apply(ids(fac_leg),fac_mode);
  end
  fac_fm=evaluate(x,q,t);fac_fp=evaluate(fac_work,fac_mode,t);fac_n=guardGradient(x,legs(1),s,p);
  fac_denominator=fac_n*fac_fm;assert(abs(fac_denominator)>1e-6);fac_jump=fac_fp-fac_R*fac_fm;fac_S=fac_R+fac_jump*fac_n/fac_denominator;
  a=struct('legs',legs,'DR',fac_R,'S',fac_S,'jump',fac_jump,'guard_gradient',fac_n,'incoming_slope',fac_denominator,'state_after',fac_work,'mode_after',fac_mode);
 end
 function a=scalarFactor(leg,x,q,t),a=factor(leg,x,q,t);end
 function r=radialRate(x),e=s.expandParameters(p);theta=x(5)+x(s.Leg.AngleIndices);r=(x(4)+e.s.*cos(x(5))*x(6)).*cos(theta)-(x(2)-e.s.*sin(x(5))*x(6)).*sin(theta);end
end
 function J=analyticDR(x,leg,s,p)
  e=s.expandParameters(p);offset=e.s(leg);ai=s.Leg.AngleIndices(leg);ri=s.Leg.RateIndices(leg);phi=x(5);dp=x(6);theta=phi+x(ai);c=cos(theta);sn=sin(theta);height=x(3)+offset*sin(phi);
  A=x(2)-offset*sin(phi)*dp;B=x(4)+offset*cos(phi)*dp;N=A*c^2+B*sn*c;
  Na=-2*A*sn*c+B*(c^2-sn^2);Np=-offset*cos(phi)*dp*c^2-offset*sin(phi)*dp*sn*c+Na;
  Nd=-offset*sin(phi)*c^2+offset*cos(phi)*sn*c;
  row=zeros(1,14);row(2)=-c^2/height;row(4)=-sn*c/height;row(3)=N/height^2;
  row(5)=-Np/height+N*offset*cos(phi)/height^2;row(6)=-1-Nd/height;row(ai)=-Na/height;
  J=eye(14);J(ri,:)=row;
 end
 function n=guardGradient(x,leg,s,p),e=s.expandParameters(p);a=s.Leg.AngleIndices(leg);n=zeros(1,14);n(3)=1;n(5)=e.s(leg)*cos(x(5))+e.l_0(leg)*sin(x(5)+x(a));n(a)=e.l_0(leg)*sin(x(5)+x(a));end
 function [B,L,chart]=lrChart(x,q,s,p)
  E=eye(14);E=E(:,1:6);for pair=1:2,legs=2*pair-1:2*pair;v=zeros(14,1);v(s.Leg.AngleIndices(legs))=1/sqrt(2);E(:,end+1)=v;end
  for pair=1:2,legs=2*pair-1:2*pair;assert(q(legs(1))==q(legs(2)));if ~q(legs(1)),v=zeros(14,1);v(s.Leg.RateIndices(legs))=1/sqrt(2);E(:,end+1)=v;end,end
  D=eye(14);C=[];for leg=find(q(:)).',J=analyticDR(x,leg,s,p);D=J*D;v=zeros(1,14);v(s.Leg.RateIndices(leg))=1;C(end+1,:)=v-J(s.Leg.RateIndices(leg),:);end %#ok<AGROW>
  if isempty(C),C=zeros(0,14);end
  B=D*E;L=E';assert(norm(L*B-eye(size(B,2)),inf)<1e-10);assert(norm(C*B,inf)<1e-10);
  chart=struct('mode',q,'dimension',size(B,2),'lift_derivative',B,'coordinate_extraction',L,'constraint_gradient',C,'dependent_rates',s.Leg.RateIndices(q), ...
   'translation_and_phase_removed',false,'scope','Common-time LR physical tangent, including body translation/time directions; no inverse reset.');
 end

function id=identity(f),id=struct('path',char(java.io.File(f).getCanonicalPath()),'sha256',RoundSHA256_v3(f));end
