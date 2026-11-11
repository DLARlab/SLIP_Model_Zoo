function audit=PKFullPhysicalOperatorAudit_v3(options)
%PKFULLPHYSICALOPERATORAUDIT_V3 Full physical12/energy11 PK return actions.
% Reuses saved native full14 smooth operators and native scalar TD/LO factors.
% All24 orders per cohort/all576 products form an itinerary-selection superset;
% feasibility of every combination is not asserted. No crossing, bifurcation,
% physical-cycle admission or physical-trajectory integration is performed.
% SourceFile contains an admitted principal orbit/report/record/fine quartet.
o=struct('RunContext',[],'SourceFile','','SaltationFile','', ...
 'VariationalFile','','OutputFile','','ResetFDSteps',[1e-5 5e-6 2.5e-6]);
assert(isstruct(options)&&isscalar(options));
for key=fieldnames(options).',assert(isfield(o,key{1}),'PKFullPhysical:Option','Unknown option.');o.(key{1})=options.(key{1});end
ctx=o.RunContext;assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();
validateattributes(o.ResetFDSteps,{'numeric'},{'real','finite','positive','vector'});
source=struct('physical_source',identity(o.SourceFile),'saltation_source',identity(o.SaltationFile), ...
 'variational_source',identity(o.VariationalFile));
z=load(source.physical_source.path,'orbit','report','record','fine');orbit=z.orbit;report=z.report;zrecord=z.record;
assert(report.accepted&&numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates)) ...
 &&zrecord.paper_qualified&&zrecord.source_epoch_unchanged&&numel(z.fine)==2&&all(cellfun(@(f)f.passed,z.fine)), ...
 'PKFullPhysical:Admission','Require actual shared nine-gate admission and both qualified plain fine receipts.');
fineSteps=cellfun(@(f)f.MaxStep,z.fine);
assert(isequal(fineSteps(:).',[.0005 .00025]), ...
 'PKFullPhysical:FineProfiles','Require the two distinct literal plain fine profiles in order.');
assert(isequal(orbit.parameter(:),[10;10;20;20;1;1;0;0;2;.5])&&~any(orbit.initial_mode) ...
 &&strcmp(report.classification.validated_gait_type,'PK'),'PKFullPhysical:Domain','Require a principal all-flight PK source.');
memory=report.execution_memory_closure;
assert(memory.initial.canonical_enabled_flags_determined&&memory.returned.canonical_enabled_flags_determined,'PKFullPhysical:Memory','Canonical guard memory must be determined.');
[~,policy]=RecordedReturnPolicy_v3(report);
assert(policy.complete&&strcmp(policy.configuration.source_class,'BLMarkedApexReturnPolicy_v3') ...
 &&policy.configuration.settings.BLTouchdownsPerReturn==1,'PKFullPhysical:Policy','Require complete native BL1 policy.');
z=load(source.variational_source.path,'state');var=z.state;
assert(isempty(var.queue)&&numel(var.records)==3&&all(cellfun(@(r)r.all_registered_gates&&r.method_epoch_unchanged,var.records)), ...
 'PKFullPhysical:Variational','Require all three actual qualified native variational profiles.');
assert(strcmp(var.configuration.physical_source.sha256,source.physical_source.sha256) ...
 &&strcmp(var.configuration.saltation_source.sha256,source.saltation_source.sha256), ...
 'PKFullPhysical:Sources','Variational source identities differ from the requested physical and saltation sources.');
for k=1:numel(var.method_epoch),verify(var.method_epoch{k});end
z=load(source.saltation_source.path,'audit');paired=z.audit;
assert(paired.all_instantaneous_gates&&strcmp(paired.source.sha256,source.physical_source.sha256), ...
 'PKFullPhysical:Saltation','Require the same actual source and qualified native pair factors.');
for k=1:numel(paired.method_sources),verify(paired.method_sources{k});end
s=QuadrupedSchema_v3.shared();p=orbit.parameter;flow=ContinuousDynamics_v3(s);reset=ResetMap_v3(s);transition=ModeTransition_v3(s);guards=GuardFunctions_v3(s);data=HybridCycleData_v3.unpack(orbit);
flowCalls=0;resetCalls=0;orders=perms(1:4);cohorts=cell(1,2);
for k=1:2
 point=paired.cohorts{k};ids=zeros(1,4);for history=point.source_history_indices,id=s.eventId(data.history(history).guard_id);ids(s.Event.LegIndices(id))=id;end
 DR=cell(1,4);for leg=1:4,pair=1+double(leg>=3);D=eye(14);D(s.Leg.RateIndices(leg),:)=point.pair_base_factors{pair}.DR(s.Leg.RateIndices(leg),:);DR{leg}=D;end
 cohorts{k}=cohortAudit(point,ids,DR,orders,s,p,transition,guards,@native,@apply,o.ResetFDSteps,ctx);
end
E=eye(14);B12=E(:,[2 3 5:14]);BLR=var.configuration.initial_LR_apex_gauge_basis;
gradient=var.configuration.energy_gradient_in_LR_chart*BLR';energyRow=gradient*B12;[~,~,W]=svd(energyRow);Z=W(:,2:end);assert(size(Z,2)==11&&norm(energyRow*Z)<1e-10);
BH=zeros(14,2);BH([7 9],1)=[1;-1]/sqrt(2);BH([8 10],2)=[1;-1]/sqrt(2);
BF=zeros(14,2);BF([11 13],1)=[1;-1]/sqrt(2);BF([12 14],2)=[1;-1]/sqrt(2);
PH=eye(14);PH([7 9],:)=PH([9 7],:);PH([8 10],:)=PH([10 8],:);PF=eye(14);PF([11 13],:)=PF([13 11],:);PF([12 14],:)=PF([14 12],:);
profiles=cell(1,3);
for profile=1:3
 ctx.check();r=var.records{profile};verify(r.result_identity);Phi=r.flow_matrices;
 f=native(orbit.period,data.state(end,:).',false(4,1));n=zeros(1,14);n(4)=1;Pi=eye(14)-f*n/(n*f);G=eye(14);G(1,1)=0;
 D12=zeros(12,12,576);D11=zeros(11,11,576);index=0;comparison=0;
 for TDorder=1:24,for LOorder=1:24
  index=index+1;ctx.check();D=G*Pi*Phi{3}*cohorts{2}.orders{LOorder}.ambient_product*Phi{2}*cohorts{1}.orders{TDorder}.ambient_product*Phi{1}*B12;
  D12(:,:,index)=B12'*D;D11(:,:,index)=Z'*D12(:,:,index)*Z;
  if index==1,base=D;else,comparison=max(comparison,norm(D-base,inf));end
 end,end
 A12=D12(:,:,1);A11=D11(:,:,1);hind=BH'*base*(B12'*BH);fore=BF'*base*(B12'*BF);
 hLeak=norm(base*(B12'*BH)-BH*hind,inf);fLeak=norm(base*(B12'*BF)-BF*fore,inf);
 LRaction=base*(B12'*BLR);LRdifference=norm(LRaction-r.selection_full14_by8_actions{1,1},inf);
 hPermutation=B12'*PH*B12;fPermutation=B12'*PF*B12;
 profiles{profile}=struct('source',r.result_identity,'settings',r.settings,'full_section12_matrix',A12,'full_energy11_matrix',A11, ...
  'all576_section12_selection_matrices',D12,'all576_energy11_selection_matrices',D11,'maximum_full_selection_action_spread',comparison, ...
  'full_section12_all_values',eig(A12),'full_energy11_all_values',eig(A11),'I_minus_energy11_singular_values',svd(eye(11)-A11), ...
  'hind_pair_antisymmetric2_matrix',hind,'hind_pair_antisymmetric2_values',eig(hind),'hind_pair_antisymmetric_leakage',hLeak, ...
  'fore_pair_antisymmetric2_matrix',fore,'fore_pair_antisymmetric2_values',eig(fore),'fore_pair_antisymmetric_leakage',fLeak, ...
  'LR_action_consistency_error',LRdifference,'energy_covector_error',norm(energyRow*A12-energyRow,inf), ...
  'energy_leaf_leakage',norm(energyRow*A12*Z,inf),'hind_swap_commutator',norm(A12*hPermutation-hPermutation*A12,inf), ...
  'fore_swap_commutator',norm(A12*fPermutation-fPermutation*A12,inf), ...
  'scope','Actual unrestricted physical12 and ker(DE)11 return actions under the recorded finite-selection model hypotheses. Allvalues retained; no nearunit deletion.');
 fprintf('FULL_PHYSICAL profile%d productspread%.9g LRerror%.9g Hleak%.9g Fleak%.9g\n',profile,comparison,LRdifference,hLeak,fLeak);
end
matrixVariation=max(cellfun(@(r)norm(r.full_energy11_matrix-profiles{end}.full_energy11_matrix,2),profiles));
gates=struct('scalar24_product_and_physical_chart_gates',all(cellfun(@(r)r.all_numerical_gates,cohorts)), ...
 'all576_selection_products_common',max(cellfun(@(r)r.maximum_full_selection_action_spread,profiles))<1e-8, ...
 'actual_LR_restriction_consistent',max(cellfun(@(r)r.LR_action_consistency_error,profiles))<1e-8, ...
 'actual_energy_leaf',max(cellfun(@(r)max(r.energy_covector_error,r.energy_leaf_leakage),profiles))<1e-6, ...
 'local_pair_exchange_equivariance',max(cellfun(@(r)max(r.hind_swap_commutator,r.fore_swap_commutator),profiles))<1e-6, ...
 'both_antisymmetric2_subspaces_resolved',max(cellfun(@(r)max(r.hind_pair_antisymmetric_leakage,r.fore_pair_antisymmetric_leakage),profiles))<1e-6, ...
 'profile_and_local_J_matrix_agreement',matrixVariation<1e-6);
audit=struct('schema','native-saved-full-physical12-energy11-PK-selection-derivative-v1','source',source,'candidate_source',source.physical_source, ...
 'native_variational_source',source.variational_source,'native_paired_saltation_source',source.saltation_source,'helper_source',identity([mfilename('fullpath'),'.m']), ...
 'actual_energy',zrecord.actual_energy,'cohorts',{cohorts},'profiles',{profiles},'physical_section_basis12',B12,'actual_energy_gradient_row',energyRow,'actual_energy_kernel11',Z, ...
 'empirical_energy11_matrix_profile_and_J_variation',matrixVariation,'registered_numerical_gates',gates,'all_registered_gates',all(structfun(@logical,gates)), ...
 'all24_scalar_orders_per_cohort_evaluated',true,'all576_return_selection_products_compared',true,'all576_order_combinations_feasible_claimed',false, ...
 'full_feasible_cones_enumerated',false,'coverage_scope','The finite24x24 homogeneous TD-then-LO itinerary superset covers actual nearby executions conditionally on the explicit strict native guard/domain/section/memory persistence hypotheses. Infeasible selections need not be realized; equality of every superset product includes every feasible product.', ...
 'fullphysical_result_inferred_from_LR_spectra',false,'physical_mode_dimensions',[14 13 12 11 10;10 11 12 13 14], ...
 'validated_C1_neighborhood',false,'C2_claimed',false,'full_corank_one_claimed',false,'stability_theorem_claimed',false,'attachment_claimed',false, ...
 'new_ODE_segments',0,'reused_baseline_ODE_segments',9,'reused_variational_ODE_segments',9,'new_Poincare_entries',0, ...
 'new_native_flow_point_evaluations',flowCalls,'new_native_reset_API_evaluations',resetCalls,'run_context',ctx.snapshot());
verify(source.physical_source);verify(source.saltation_source);verify(source.variational_source);
if ~isempty(o.OutputFile)
 assert(~isfile(o.OutputFile));folder=fileparts(o.OutputFile);assert(isfolder(folder));
 stage=[tempname(folder),'.mat'];save(stage,'audit','-v7.3');movefile(stage,o.OutputFile);
end
fprintf('FULL_PHYSICAL_SAVED_CLOSED gates%d variation%.12g pointflow%d reset%d newODE0 maps0\n',audit.all_registered_gates,matrixVariation,flowCalls,resetCalls);
fprintf('ENERGY11_ALL\n');disp(profiles{end}.full_energy11_all_values);fprintf('HIND_ANTI_ALL\n');disp(profiles{end}.hind_pair_antisymmetric2_values);fprintf('FORE_ANTI_ALL\n');disp(profiles{end}.fore_pair_antisymmetric2_values);
 function f=native(t,x,q),ctx.check();flowCalls=flowCalls+1;f=flow.evaluate(t,x,q,p);end
 function y=apply(id,t,x,q),ctx.check();resetCalls=resetCalls+1;y=reset.apply(id,t,x,q,p);end
end

function row=cohortAudit(point,ids,DR,orders,s,p,transition,guards,native,apply,steps,ctx)
x=point.state_before;q=point.mode_before;t=point.time;[Bin,Lin,Cin]=chart(q,DR,s);qend=transition.applyBatch(ids,q);[Bout,Lout,Cout]=chart(qend,DR,s);products=cell(1,24);checks=cell(4,numel(steps));
for leg=1:4
 for h=1:numel(steps),fd=FiniteDifferenceJacobian_v3(struct('Method','central','RelativeStep',steps(h)));[J,~,info]=fd.compute(@(v)apply(ids(leg),t,v,q),x);checks{leg,h}=struct('step',steps(h),'difference',norm(J-DR{leg},inf),'diagnostics',info);end
end
for order=1:24
 ctx.check();work=x;mode=q;ambient=eye(14);physical=eye(size(Bin,2));factors=cell(1,4);
 for k=1:4
  leg=orders(order,k);[Bi,~,~]=chart(mode,DR,s);plus=apply(ids(leg),t,work,mode);nextMode=transition.apply(ids(leg),mode);
  fm=native(t,work,mode);fp=native(t,plus,nextMode);n=gradientGuard(work,leg,s,p);den=n*fm;assert(abs(den)>1e-3);S=DR{leg}+(fp-DR{leg}*fm)*n/den;
  [Bo,Lo,Co]=chart(nextMode,DR,s);T=Lo*S*Bi;
  factors{k}=struct('leg',leg,'saltation',S,'incoming_slope',den,'rectangular_transport',T,'input_dimension',size(Bi,2),'output_dimension',size(Bo,2), ...
   'tangent_diagram_error',norm(S*Bi-Bo*T,inf),'output_constraint_tangency',norm(Co*fp,inf));
  ambient=S*ambient;physical=T*physical;work=plus;mode=nextMode;
 end
 products{order}=struct('leg_order',orders(order,:),'factors',{factors},'ambient_product',ambient,'physical_product',physical, ...
  'final_state',work,'final_mode',mode,'final_state_error',norm(work-point.state_after,inf),'physical_diagram_error',norm(ambient*Bin-Bout*physical,inf));
end
spread=max(cellfun(@(r)norm(r.ambient_product-products{1}.ambient_product,inf),products));physicalSpread=max(cellfun(@(r)norm(r.physical_product-products{1}.physical_product,inf),products));
diagram=max(cellfun(@(r)max([r.physical_diagram_error,cellfun(@(v)v.tangent_diagram_error,r.factors)]),products));
fdError=max(cellfun(@(r)r.difference,checks),[],'all');stateError=max(cellfun(@(r)r.final_state_error,products));
guardValues=guards.legValues(x,p);fm=native(t,x,q);post=native(t,point.state_after,qend);flowTangency=max(norm(Cin*fm,inf),norm(Cout*post,inf));
row=struct('kind',point.kind,'time',t,'event_ids_by_leg',ids,'scalar_reset_jacobians',{DR},'reset_FD_conformance',{checks},'orders',{products}, ...
 'guard_values',guardValues,'maximum_scalar_product_spread',spread,'maximum_physical_product_spread',physicalSpread, ...
 'maximum_physical_diagram_error',diagram,'maximum_native_reset_FD_difference',fdError,'maximum_final_reset_state_error',stateError, ...
 'native_mode_flow_constraint_tangency',flowTangency,'all_numerical_gates',max(abs(guardValues))<1e-10&&spread<1e-8&&physicalSpread<1e-8&&diagram<1e-8&&fdError<1e-6&&stateError<1e-10&&flowTangency<1e-8, ...
 'no_inverse_reset_used',true,'feasible_individual_orders_claimed',false);
fprintf('FULL_COHORT %s spread%.9g physical%.9g diagram%.9g FD%.9g gate%d\n',point.kind,spread,physicalSpread,diagram,fdError,row.all_numerical_gates);
end
function [B,L,C]=chart(q,DR,s)
dependent=s.Leg.RateIndices(q);independent=setdiff(1:14,dependent,'stable');D=eye(14);C=zeros(numel(dependent),14);j=0;
for leg=find(q(:)).',j=j+1;rate=s.Leg.RateIndices(leg);D(rate,:)=DR{leg}(rate,:);v=zeros(1,14);v(rate)=1;C(j,:)=v-DR{leg}(rate,:);end
B=D(:,independent);E=eye(14);L=E(independent,:);assert(norm(L*B-eye(numel(independent)),inf)<1e-10&&norm(C*B,inf)<1e-10);
end
function n=gradientGuard(x,leg,s,p),e=s.expandParameters(p);angle=s.Leg.AngleIndices(leg);n=zeros(1,14);n(3)=1;n(5)=e.s(leg)*cos(x(5))+e.l_0(leg)*sin(x(5)+x(angle));n(angle)=e.l_0(leg)*sin(x(5)+x(angle));end
function verify(id),assert(strcmp(RoundSHA256_v3(id.path),id.sha256));end
function id=identity(f),id=struct('path',char(java.io.File(f).getCanonicalPath()),'sha256',RoundSHA256_v3(f));end
