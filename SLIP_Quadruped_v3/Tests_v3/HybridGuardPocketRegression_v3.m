function report=HybridGuardPocketRegression_v3(requirePass)
% Real native solver roots for narrow directional guard pockets.
% No periodic-orbit admission, fabricated event row or tolerance relaxation.
if nargin<1,requirePass=true;end
validateattributes(requirePass,{'logical'},{'scalar'});
specs={ ...
 'narrow_quadratic_pocket',@()singlePocket('quadratic'); ...
 'cubic_two_extrema_same_endpoint_slope_sign',@()singlePocket('cubic'); ...
 'two_chronological_pockets_and_real_reset',@multiplePockets; ...
 'initial_zero_extremum_then_auxiliary_entry',@initialZero; ...
 'near_positive_minimum_no_manufactured_root',@positiveMinimum; ...
 'explicit_simulator_handoff',@handoff; ...
 'resource_frontier_retains_rejected_span',@resourceFailure; ...
 'missing_native_replay_anchor_is_HOLD',@missingAnchor; ...
 'resource_callback_interrupts_native_ODE_without_OutputFcn',@odeResourceFailure; ...
 'scalar_state_curve_disagreement_is_HOLD',@curveDisagreement; ...
 'initial_negative_without_entry_is_not_new_root',@initialNegativeNoEntry; ...
 'initial_negative_hidden_entry_without_positive_node_is_HOLD',@initialNegativeBracket; ...
 'armed_weak_positive_handoff_pocket_is_HOLD',@weakPositiveHandoff};
rows=cell(size(specs,1),1);
for k=1:numel(rows)
 try,row=specs{k,2}();row.name=specs{k,1};
 catch err,row=struct('name',specs{k,1},'passed',false,'unexpected_exception', ...
  struct('identifier',err.identifier,'message',err.message,'stack',err.stack));end
 rows{k}=row;fprintf('HYBRID_GUARD_POCKET_CASE %s\n',jsonencode(row));
end
report=struct('schema','native-guard-pocket-span-replay-regression-v1','rows',{rows}, ...
 'passed',all(cellfun(@(r)r.passed,rows)), ...
 'scope','Native ode45 and real simulator/detector/reset/handoff seams. Known polynomial guards; no fabricated root or stored-orbit requalification. Finite numerical tests do not certify all roots of arbitrary nonlinear guards.');
if requirePass
 failed=rows(~cellfun(@(r)r.passed,rows));
 assert(report.passed,'HybridGuardPocketRegression_v3:Failure','Failed guard-pocket controls: %s', ...
  strjoin(cellfun(@(r)r.name,failed,'UniformOutput',false),', '));
end
end

function row=singlePocket(kind)
center=.5003;width=1e-5;
if strcmp(kind,'quadratic')
 value=@(x)(x-center).^2-width^2;derivative=@(x)2*(x-center);expected=center-width;sameSigns=false;
else
 value=@(x)(x-.48).*(x-.52).*(x+.001);
 derivative=@(x)3*x.^2-1.998*x+.2486;expected=.48;
 sameSigns=derivative(0)>0&&derivative(1)>0;
end
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
h=tr.event_history;h=h(~[h.is_stop]);actual=NaN;if numel(h)==1,actual=h.time;end
replays=countReplays(result);normal=result.success&&strcmp(result.termination_reason,'final_time');
row=struct('passed',normal&&numel(h)==1&&h.guard_id==1&&abs(actual-expected)<1e-9&&replays>=1, ...
 'native_simulation_completed',normal,'expected_root',expected,'actual_root',actual,'physical_event_count',numel(h), ...
 'local_native_replays',replays,'same_sign_endpoint_derivatives',sameSigns, ...
 'initial_guard',value(0),'final_unreset_guard',value(1),'original_MaxStep',simulator.Options.MaxStep, ...
 'original_ArmingTolerance',simulator.Options.ArmingTolerance,'original_EventValueTolerance',simulator.Options.EventValueTolerance);
if strcmp(kind,'cubic'),row.passed=row.passed&&sameSigns;end
end

function row=multiplePockets()
value=@(x)(x-.2).^2-1e-10;derivative=@(x)2*(x-.2);
system=fixture(value,derivative,'repeat-reset');simulator=HybridSimulator_v3(settings(.15,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
h=tr.event_history;h=h(~[h.is_stop]);times=[h.time];expected=[.2-1e-5,.7-1e-5];
correct=numel(times)==2&&max(abs(times-expected))<1e-9;
resetCorrect=correct&&all(arrayfun(@(e)abs((e.state_after(1)-e.state_before(1))+.5)<1e-14,h))&& ...
 result.final_state(2)==2;
row=struct('passed',result.success&&correct&&resetCorrect&&countReplays(result)>=2, ...
 'native_simulation_completed',result.success,'expected_times',expected,'actual_times',times, ...
 'two_model_owned_nonidentity_resets',resetCorrect,'local_native_replays',countReplays(result), ...
 'same_guard_repeated_after_real_resets',true);
end

function row=initialZero()
center=.5003;width=1e-5;
value=@(x)x.^2.*((x-center).^2-width^2);
derivative=@(x)2*x.*((x-center).^2-width^2)+2*x.^2.*(x-center);
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(.001,1e-13));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
h=tr.event_history;h=h(~[h.is_stop]);actual=NaN;if numel(h)==1,actual=h.time;end
row=struct('passed',result.success&&numel(h)==1&&abs(actual-(center-width))<1e-9&&countReplays(result)>=1, ...
 'initial_guard',value(0),'initial_native_derivative',derivative(0),'initial_channel_unarmed_by_existing_rule', ...
 abs(value(0))<=simulator.Options.ArmingTolerance,'expected_root',center-width,'actual_root',actual, ...
 'local_native_replays',countReplays(result),'physical_event_count',numel(h), ...
 'scope','Initial zero and zero slope; native auxiliary interior entry must arm the later physical crossing without nudging time.');
end

function row=positiveMinimum()
value=@(x)(x-.5).^2+1e-8;derivative=@(x)2*(x-.5);
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
h=tr.event_history;h=h(~[h.is_stop]);
row=struct('passed',result.success&&isempty(h)&&countReplays(result)==0, ...
 'native_simulation_completed',result.success,'positive_exact_minimum',1e-8, ...
 'physical_event_count',numel(h),'local_native_replays',countReplays(result));
end

function row=handoff()
value=@(x)(x-.2).^2-1e-10;derivative=@(x)2*(x-.2);
system=fixture(value,derivative,'repeat-reset');simulator=HybridSimulator_v3(settings(.15,1e-11));
[a,first,context]=simulator.simulate(system,[0;0],false,[],[0,.4]);
[b,second]=simulator.simulate(system,first.final_state,first.final_mode,[],[.4,1],struct(),context);
h=[a.event_history,b.event_history];h=h(~[h.is_stop]);times=[h.time];expected=[.2-1e-5,.7-1e-5];
row=struct('passed',first.success&&second.success&&numel(times)==2&&max(abs(times-expected))<1e-9, ...
 'both_native_calls_completed',first.success&&second.success,'actual_times',times,'expected_times',expected, ...
 'explicit_exact_state_mode_time_context_handoff',true,'local_native_replays',countReplays(first)+countReplays(second));
end

function row=resourceFailure()
value=@(x)(x-.5003).^2-1e-10;derivative=@(x)2*(x-.5003);
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
checks=0;[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1],struct(),[],@stopProbe);
correct=~result.success&&isfield(result,'failure')&&strcmp(result.failure.identifier,'HybridPocketControl:ResourceStop')&& ...
 strcmp(result.failure.stage,'guard-pocket-probe')&&isfield(result.failure.raw_segment,'accepted_segment')&& ...
 ~result.failure.raw_segment.accepted_segment&&~isempty(result.failure.raw_segment.time);
row=struct('passed',correct&&isempty(tr.event_history),'expected_refusal_retained',correct, ...
 'resource_check_calls',checks,'physical_event_count',numel(tr.event_history),'no_rejected_future_accepted',true);
 function stopProbe()
  checks=checks+1;if checks>=3,error('HybridPocketControl:ResourceStop','Explicit fixture resource frontier.');end
 end
end

function row=missingAnchor()
value=@(x)(x-.5003).^2-1e-10;derivative=@(x)2*(x-.5003);
system=fixture(value,derivative,'consume');o=settings(1,1e-11);o.ODESolver=@dropReportedRoots;
simulator=HybridSimulator_v3(o);calls=0;[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
correct=~result.success&&isfield(result,'failure')&&strcmp(result.failure.identifier,'EventDetector_v3:GuardProbeUnconfirmed');
row=struct('passed',correct&&isempty(tr.event_history)&&calls>=2, ...
 'native_solver_calls',calls,'missing_native_anchor_refused',correct,'physical_event_count',numel(tr.event_history), ...
 'solver_scope','Native ode45 trajectory; deliberately suppress returned root rows to verify that an interpolated candidate never manufactures an event.');
 function [time,state,te,ye,ie]=dropReportedRoots(flow,span,x,options)
  calls=calls+1;[time,state,te,ye,ie]=ode45(flow,span,x,options);
  te=zeros(0,1);ye=zeros(0,numel(x));ie=zeros(0,1);
 end
end

function row=odeResourceFailure()
value=@(x)(x-.5).^2+1e-8;derivative=@(x)2*(x-.5);
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1e-4,1e-11));
checks=0;[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1],struct(),[],@stopODE);
correct=~result.success&&isfield(result,'failure')&& ...
 strcmp(result.failure.stage,'continuous-integration')&& ...
 contains(result.failure.report,'Explicit in-ODE resource frontier');
row=struct('passed',correct&&checks>=2&&isempty(tr.event_history)&& ...
 isempty(odeget(simulator.Options.ODEOptions,'OutputFcn',[])), ...
 'resource_checks',checks,'native_propagation_interrupted',correct, ...
 'ODE_OutputFcn_absent',true,'physical_event_count',numel(tr.event_history), ...
 'scope','A flow-stage resource exception can be wrapped by the detector; preserve the literal wrapper/cause rather than inventing a returned span.');
 function stopODE()
  checks=checks+1;if checks>=2,error('HybridPocketControl:ODEBudget','Explicit in-ODE resource frontier.');end
 end
end

function row=curveDisagreement()
value=@(x)(x-.5).^4+1e-8;derivative=@(x)4*(x-.5).^3;
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
correct=~result.success&&isfield(result,'failure')&& ...
 strcmp(result.failure.identifier,'EventDetector_v3:GuardProbeUnresolved')&& ...
 strcmp(result.failure.stage,'guard-pocket-probe')&&~isempty(result.failure.raw_segment.time);
row=struct('passed',correct&&isempty(tr.event_history),'actual_guard_strictly_positive',true, ...
 'exact_minimum',1e-8,'scalar_cubic_predicts_false_negative',true, ...
 'native_state_curve_disagreement_retained_as_HOLD',correct,'physical_event_count',numel(tr.event_history));
end

function row=initialNegativeNoEntry()
value=@(x)-1-x;derivative=@(x)-1+0*x;
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
row=struct('passed',result.success&&isempty(tr.event_history)&&countReplays(result)==0, ...
 'initial_guard',-1,'no_interior_positive_to_negative_crossing',true, ...
 'physical_event_count',numel(tr.event_history),'local_native_replays',countReplays(result), ...
 'scope','A generic fixture may start outside its directional interior. This is not a new physical root or a quadruped admissible-state claim.');
end

function row=initialNegativeBracket()
value=@(x)-(x-.2).*(x-.4);derivative=@(x)-2*x+.6;
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[tr,result]=simulator.simulate(system,[0;0],false,[],[0,1]);
correct=~result.success&&isfield(result,'failure')&& ...
 strcmp(result.failure.identifier,'EventDetector_v3:GuardProbeBracket')&& ...
 strcmp(result.failure.stage,'guard-pocket-probe');
row=struct('passed',correct&&isempty(tr.event_history),'initial_guard',value(0), ...
 'positive_hump_is_not_a_returned_positive_left_node',true,'missing_native_bracket_HOLD',correct, ...
 'physical_event_count',numel(tr.event_history),'scope','Do not manufacture a directional root from an initially outside-interior guard.');
end

function row=weakPositiveHandoff()
% A prior accepted span arms the channel. Exact endpoint handoff must keep
% that ownership even though the new interval's endpoints are below tol.
value=@(x)(4e-8+4e-12)*(x-.5).^2-1e-8;
derivative=@(x)2*(4e-8+4e-12)*(x-.5);
system=fixture(value,derivative,'consume');simulator=HybridSimulator_v3(settings(1,1e-11));
[a,first,context]=simulator.simulate(system,[-1;0],false,[],[-1,0]);
armed=first.success&&numel(context.guard_rows)==1&&context.guard_rows{1}.armed;
[b,second]=simulator.simulate(system,first.final_state,first.final_mode,[],[0,1],struct(),context);
correct=~second.success&&isfield(second,'failure')&& ...
 strcmp(second.failure.identifier,'EventDetector_v3:GuardProbeBracket')&& ...
 strcmp(second.failure.stage,'guard-pocket-probe')&&~isempty(second.failure.raw_segment.time);
row=struct('passed',armed&&correct&&isempty(a.event_history)&&isempty(b.event_history), ...
 'prior_span_completed',first.success,'armed_ownership_at_exact_handoff',armed, ...
 'handoff_guard',value(0),'future_guard',value(1),'exact_negative_minimum',-1e-8, ...
 'EventValueTolerance',simulator.Options.EventValueTolerance, ...
 'insufficient_strong_positive_left_bracket_HOLD',correct, ...
 'scope','Both weak-positive endpoints remain below tolerance; neither accepting the missed pocket nor manufacturing a root is permitted.');
end

function system=fixture(value,derivative,resetKind)
system=HybridSystemBase_v3(struct('StateDimension',2,'ParameterDimension',0, ...
 'FlowFunction',@(~,~,~,~)[1;0], ...
 'ActiveGuardsFunction',@active,'ResetFunction',@reset,'TransitionFunction',@transition));
 function g=active(~,x,q,~)
  d=struct('id',1,'name',"polynomial-pocket",'value',value(x(1)),'direction',-1, ...
   'isterminal',true,'enabled',true,'interior_sign',1,'kind',"synthetic-contact", ...
   'directional_derivative',derivative(x(1)),'metadata',struct('restart_arming', ...
   struct('schema','state-parameter-guard-geometry-v1','definition','polynomial-pocket-state-one-v1', ...
   'state_dependencies',1,'mode_independent',true)));
  if strcmp(resetKind,'consume')&&q,g=repmat(d,0,1);else,g=d;end
 end
 function after=reset(~,~,before,~,~)
  after=before;after(2)=after(2)+1;if strcmp(resetKind,'repeat-reset'),after(1)=after(1)-.5;end
 end
 function after=transition(~,before)
  if strcmp(resetKind,'consume'),after=true;else,after=before;end
 end
end
function o=settings(step,tolerance)
o=struct('FailurePolicy','return','RelTol',1e-10,'AbsTol',1e-12,'MaxStep',step, ...
 'EventValueTolerance',tolerance,'EventTimeTolerance',1e-13,'SimultaneousTimeTolerance',1e-11, ...
 'ODEOptions',odeset('InitialStep',step,'Refine',1));
end
function n=countReplays(result)
n=0;if isfield(result,'guard_pocket_diagnostics')
 for k=1:numel(result.guard_pocket_diagnostics),n=n+result.guard_pocket_diagnostics{k}.local_replays;end
end
end
