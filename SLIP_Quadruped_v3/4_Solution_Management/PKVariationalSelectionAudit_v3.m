function state=PKVariationalSelectionAudit_v3(options)
%PKVARIATIONALSELECTIONAUDIT_V3 Diagnostic native smooth-flow sensitivities.
% Cohort times come from an already admitted physical orbit, solely to
% evaluate its event-selected derivative limits. No scheduled cycle is
% accepted and no production simulator/guard/admission path is replaced.
if nargin<1,options=struct();end
o=struct('RunContext',[],'SaltationFile','','RichardsonFile','', ...
 'ReferenceOddDirection',[1;0;0;0],'RequireTrackedOddMode',false, ...
 'OutputFolder','','PrepareOnly',false,'MaxAnalyses',3,'Resume',true,'LocalFiniteDifferenceStep',1e-5);
for key=fieldnames(options).',assert(isfield(o,key{1}));o.(key{1})=options.(key{1});end
ctx=o.RunContext;assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();
h=o.LocalFiniteDifferenceStep;assert(isnumeric(h)&&isreal(h)&&isscalar(h)&&isfinite(h)&&h>0&&h<=1e-5&&h/2>0&&1+h/2>1, ...
 'PKVariational:LocalFDStep','Register a finite positive central FD step <=1e-5 whose half-step remains representable at unit scale.');
assert(~isempty(o.SaltationFile)&&isfile(o.SaltationFile),'PKVariational:Source','Supply an actual qualified native pair-saltation audit.');
assert(o.PrepareOnly||~isempty(o.OutputFolder),'PKVariational:Output','Supply an explicit diagnostic output folder.');
saltationSource=identity(o.SaltationFile);z=load(saltationSource.path,'audit');a=z.audit;
assert(a.all_instantaneous_gates&&numel(a.cohorts)==2&&~a.full_return_derivative_computed);verify(a.source);z=load(a.source.path,'orbit','report','record','fine');orbit=z.orbit;report=z.report;
assert(report.accepted&&numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates))&&z.record.paper_qualified&&all(cellfun(@(f)f.passed,z.fine)));
for k=1:numel(a.method_sources),verify(a.method_sources{k});end
richardsonSource=[];richRow=[];
if isempty(o.RichardsonFile)
 reference=o.ReferenceOddDirection(:);assert(numel(reference)==4&&all(isfinite(reference))&&norm(reference)>0);reference=reference/norm(reference);
 rich=struct();rich.raw_directions=zeros(14,4);rich.raw_directions(5,1)=1;rich.raw_directions(6,2)=1;
 rich.raw_directions([7 9 11 13],3)=[.5;.5;-.5;-.5];rich.raw_directions([8 10 12 14],4)=[.5;.5;-.5;-.5];rich.sector_projection=rich.raw_directions';
else
 richardsonSource=identity(o.RichardsonFile);z=load(richardsonSource.path,'audit');rich=z.audit;reference=rich.common_odd_reference;
 selected=find(cellfun(@(r)strcmp(r.candidate_source.sha256,a.source.sha256),rich.rows));assert(isscalar(selected));richRow=rich.rows{selected};
end
system=Quadrupedal_Dynamics_v3();flow=system.ContinuousDynamicsComponent;guards=system.GuardFunctionsComponent;s=system.Schema;p=orbit.parameter;
data=HybridCycleData_v3.unpack(orbit);assert(abs(data.time(1))<1e-10);x0=orbit.initial_state(:);T=orbit.period;
times=[0,a.cohorts{1}.time,a.cohorts{2}.time,T];assert(all(diff(times)>1e-4));
starts={x0,a.cohorts{1}.state_after,a.cohorts{2}.state_after};ends={a.cohorts{1}.state_before,a.cohorts{2}.state_before,data.state(end,:).'};
modes={false(4,1),true(4,1),false(4,1)};
B=eye(14);B=B(:,[2 3 5 6]);for pair=1:2,legs=2*pair-1:2*pair;v=zeros(14,1);v(s.Leg.AngleIndices(legs))=1/sqrt(2);B(:,end+1)=v;v=zeros(14,1);v(s.Leg.RateIndices(legs))=1/sqrt(2);B(:,end+1)=v;end
C=rich.sector_projection;V=rich.raw_directions;assert(norm(C*V-eye(4),inf)<1e-12&&norm(B*B'*V-V,inf)<1e-12);
[~,energyReport]=QuadrupedEnergy_v3.evaluate(x0,modes{1},p);energyRow=energyReport.gradient.'*B;[~,~,right]=svd(energyRow);Z=right(:,2:end);assert(norm(energyRow*Z)<1e-10);
analyses={struct('profile',1,'local_FD_step',h,'state_RelTol',1e-12,'state_AbsTol',1e-14,'MaxStep',.001,'variational_RelTol',1e-10,'variational_AbsTol',1e-12), ...
 struct('profile',2,'local_FD_step',h,'state_RelTol',1e-13,'state_AbsTol',1e-15,'MaxStep',.0005,'variational_RelTol',2e-11,'variational_AbsTol',2e-13), ...
 struct('profile',2,'local_FD_step',h/2,'state_RelTol',1e-13,'state_AbsTol',1e-15,'MaxStep',.0005,'variational_RelTol',2e-11,'variational_AbsTol',2e-13)};
configuration=struct('schema','native-PK-pair-selection-variational-v1','saltation_source',saltationSource,'physical_source',a.source, ...
 'Richardson_source',richardsonSource,'analyses',{analyses},'phase_times_from_admitted_source',times,'principal_parameter',p, ...
 'reference_odd_direction',reference,'same_source_nonlinear_comparison_available',~isempty(richRow),'require_tracked_odd_mode',o.RequireTrackedOddMode, ...
 'initial_LR_apex_gauge_basis',B,'energy_gradient_in_LR_chart',energyRow,'energy_kernel_basis',Z, ...
 'scope','Diagnostic variational evaluation along an independently admitted source. All4 pair-order selection products retained; no periodic correction, scheduled physical acceptance, inverse reset or new physical point.');
if o.PrepareOnly,state=struct('configuration',configuration,'actual_maps',0,'actual_ODE_segments',0,'native_energy_report_point_flow_evaluations',1,'files_written',false);return;end
epoch=methodEpoch();checkpoint=fullfile(o.OutputFolder,'checkpoint.mat');
if isfile(checkpoint),assert(o.Resume);z=load(checkpoint,'state');state=z.state;assert(isequaln(state.configuration,configuration)&&isequaln(epoch,state.method_epoch));
else
 assert(~isfolder(o.OutputFolder));mkdir(o.OutputFolder);state=struct('configuration',configuration,'method_epoch',{epoch},'queue',1:3,'records',{{}},'status','initialized');
 archive=fullfile(o.OutputFolder,'method_sources');mkdir(archive);for k=1:numel(epoch),[~,name,ext]=fileparts(epoch{k}.path);copyfile(epoch{k}.path,fullfile(archive,[name,ext,'.txt']));end
 atomic(fullfile(o.OutputFolder,'registration.mat'),struct('configuration',configuration,'method_epoch',{epoch}));
end
if isfield(state,'counts'),if ~isfield(state,'closed_invocation_counts'),state.closed_invocation_counts={};end;state.closed_invocation_counts{end+1}=struct('counts',state.counts,'context',state.last_run_context);end
counts=struct('baseline_segment_attempts',0,'baseline_segment_completed',0,'variational_segment_attempts',0,'variational_segment_completed',0,'native_flow_point_evaluations',0,'variational_RHS_calls',0,'native_energy_report_point_flow_evaluations',1,'actual_Poincare_entries',0);
store();attempts=0;
while ~isempty(state.queue)&&attempts<o.MaxAnalyses
 index=state.queue(1);settings=analyses{index};solutions={};segments={};Phi=cell(1,3);phaseAudits={};record=struct('index',index,'settings',settings,'accepted_physical_point',false);beforeCounts=counts;
 try
  ctx.check();fprintf('PK_VARIATIONAL START analysis%d profile%d localFD%.7g\n',index,settings.profile,settings.local_FD_step);
  fd=FiniteDifferenceJacobian_v3(struct('Method','central','RelativeStep',settings.local_FD_step));
  for phase=1:3
   ctx.check();q=modes{phase};span=times(phase:phase+1);start=starts{phase};
   counts.baseline_segment_attempts=counts.baseline_segment_attempts+1;
   odeOptions=odeset('RelTol',settings.state_RelTol,'AbsTol',settings.state_AbsTol,'MaxStep',settings.MaxStep, ...
    'OutputFcn',@(t,y,flag)NumericalRunContext_v3.outputCheck(ctx,[],t,y,flag));
   sol=ode45(@(t,x)native(t,x,q),span,start,odeOptions);counts.baseline_segment_completed=counts.baseline_segment_completed+1;solutions{phase}=sol;
   reconstruction=norm(sol.y(:,end)-ends{phase},inf);assert(reconstruction<1e-8,'PKVariational:SourceReconstruction','Native smooth source phase failed reconstruction.');
   phaseAudits{phase}=guardAudit(sol,q,p,guards,@native,ctx,phase);
   phaseAudits{phase}.endpoint_reconstruction_error=reconstruction;
   segments{phase}=struct('time',sol.x,'state',sol.y,'mode',q);
   counts.variational_segment_attempts=counts.variational_segment_attempts+1;
   varOptions=odeset('RelTol',settings.variational_RelTol,'AbsTol',settings.variational_AbsTol,'MaxStep',settings.MaxStep, ...
    'OutputFcn',@(t,y,flag)NumericalRunContext_v3.outputCheck(ctx,[],t,y,flag));
   fundamental=ode45(@(t,Y)variational(t,Y,q,sol,fd),span,reshape(eye(14),[],1),varOptions);
   counts.variational_segment_completed=counts.variational_segment_completed+1;Phi{phase}=reshape(fundamental.y(:,end),14,14);
   fprintf('PK_VARIATIONAL analysis%d phase%d reconstructed%.9g RHS%d\n',index,phase,reconstruction,counts.variational_RHS_calls);
  end
  finalFlow=native(T,ends{3},modes{3});n=zeros(1,14);n(4)=1;assert(n*finalFlow<-.1);Pi=eye(14)-finalFlow*n/(n*finalFlow);G=eye(14);G(1,1)=0;
  products=cell(2,2);rawSector=cell(2,2);normal=cell(2,2);LR8=cell(2,2);energy7=cell(2,2);tracked=cell(2,2);
  for TDorder=1:2,for LOorder=1:2
   ST=a.cohorts{1}.pair_order_chains{TDorder}.ambient_product;SL=a.cohorts{2}.pair_order_chains{LOorder}.ambient_product;
   D=G*Pi*Phi{3}*SL*Phi{2}*ST*Phi{1}*B;products{TDorder,LOorder}=D;LR8{TDorder,LOorder}=B'*D;
   energy7{TDorder,LOorder}=Z'*LR8{TDorder,LOorder}*Z;rawSector{TDorder,LOorder}=D*(B'*V);normal{TDorder,LOorder}=C*rawSector{TDorder,LOorder};
   tracked{TDorder,LOorder}=track(normal{TDorder,LOorder},reference);
  end,end
  spread=max(cellfun(@(D)norm(D-products{1,1},inf),products),[],'all');
  rowTD=a.cohorts{1}.first_order_FminusH_time_gap_covector_in_input_chart*a.cohorts{1}.input_physical_chart.coordinate_extraction*Phi{1}*B;
  rowLO=a.cohorts{2}.first_order_FminusH_time_gap_covector_in_input_chart*a.cohorts{2}.input_physical_chart.coordinate_extraction*Phi{2}*a.cohorts{1}.pair_order_chains{1}.ambient_product*Phi{1}*B;
  K=[rowTD;rowLO]*Z;singular=svd(K);witnesses=cell(2,2);
  for TDsign=1:2,for LOsign=1:2
   signs=[2*TDsign-3;2*LOsign-3];v=pinv(K)*signs;v=v/norm(v);values=K*v;
   witnesses{TDsign,LOsign}=struct('TD_H_first',signs(1)>0,'LO_H_first',signs(2)>0,'energy7_direction',v, ...
    'section_full_state_direction',B*Z*v,'first_order_pair_time_gaps',values,'strict_linearized_cone_witness',all(signs.*values>1e-8));
  end,end
  parent=null(C*B*Z);parentDefect=norm(C*products{1,1}*Z*parent,inf);energyDefect=norm(energyRow*LR8{1,1}-energyRow,inf);
  comparison={};
  if ~isempty(richRow)
   comparison=cell(2,2);for profile=1:2,for side=1:2
    old=richRow.side_preserved_extrapolated_grid{profile,2,side};comparison{profile,side}=struct('source',richardsonSource, ...
     'source_profile',profile,'source_side',2*side-3,'projected_matrix_difference',norm(normal{1,1}-old.matrix,inf), ...
     'raw13_action_difference',norm(rawSector{1,1}(2:14,:)-old.full13_actions,inf),'tracked_mode_difference',abs(tracked{1,1}.value-old.tracked.value));
   end,end
  end
  gates=struct('source_phase_reconstruction',all(cellfun(@(v)v.endpoint_reconstruction_error<1e-8,phaseAudits)), ...
   'all_guard_and_section_feature_gates',all(cellfun(@(v)v.numerical_isolation_gate,phaseAudits)), ...
   'all4_pair_selection_actions_match',spread<1e-8,'two_independent_global_cone_forms',numel(singular)==2&&singular(2)>1e-5, ...
   'all4_strict_energy_leaf_cones_witnessed',all(cellfun(@(v)v.strict_linearized_cone_witness,witnesses),'all'), ...
   'parent_kernel_invariance_numerical',size(parent,2)==3&&parentDefect<1e-6,'energy_covector_numerical',energyDefect<1e-6, ...
   'section_transverse',n*finalFlow<-.1);
  if o.RequireTrackedOddMode,gates.isolated_odd_mode=all(cellfun(@(v)v.qualified,tracked),'all');end
  if ~isempty(comparison)
   comparisonMatrix=max(cellfun(@(v)v.projected_matrix_difference,comparison),[],'all');comparisonRaw=max(cellfun(@(v)v.raw13_action_difference,comparison),[],'all');
   gates.saved_nonlinear_action_agreement_diagnostic=comparisonMatrix<1e-4&&comparisonRaw<1e-4;
  end
  record.status='diagnostic_selection_derivatives_computed';record.counts=counts;record.count_delta=counts;for key=fieldnames(counts).',record.count_delta.(key{1})=counts.(key{1})-beforeCounts.(key{1});end
  record.phase_audits=phaseAudits;record.flow_matrices=Phi;
  record.selection_full14_by8_actions=products;record.selection_LR8_matrices=LR8;record.selection_energy7_matrices=energy7;
  record.selection_full14_by4_sector_actions=rawSector;record.selection_projected4_matrices=normal;record.selected_modes=tracked;
  record.all_selection_action_spread=spread;record.energy7_global_cone_covectors=K;record.global_cone_singular_values=singular;record.global_cone_witnesses=witnesses;
  record.parent_kernel_invariance_defect=parentDefect;record.energy_covector_defect=energyDefect;record.saved_nonlinear_Richardson_comparisons=comparison;
  record.same_source_nonlinear_comparison_performed=~isempty(comparison);record.require_tracked_odd_mode=o.RequireTrackedOddMode;
  record.registered_numerical_gates=gates;record.all_registered_gates=all(structfun(@logical,gates));record.actual_energy=a.actual_energy;
  record.accepted_physical_point=false;record.common_C1_validated=false;record.C2_claimed=false;record.unrestricted_physical12_claimed=false;
  record.scope='Common first-action numerical application of the finite event-selected LR theorem, contingent on recorded numerical guard/root/geometry/memory reliability. No interval proof, C2, full-corank, stability or attachment theorem.';
  record.run_context=ctx.snapshot();record.method_epoch_unchanged=isequaln(epoch,methodEpoch());
  file=fullfile(o.OutputFolder,sprintf('analysis_%03d.mat',index));atomic(file,struct('record',record,'segments',{segments}));record.result_identity=identity(file);
  state.records{end+1}=record;state.queue(1)=[];attempts=attempts+1;store();
  fprintf('PK_VARIATIONAL CLOSED analysis%d lambda%.15g products%.9g conesigma%.9g gates%d\n',index,real(tracked{1,1}.value),spread,singular(end),record.all_registered_gates);
  assert(record.all_registered_gates,'PKVariational:NumericalGate','A declared source/cone/derivative gate failed; inspect the retained diagnostic.');
 catch err
  failure=struct('identifier',err.identifier,'message',err.message,'stack',err.stack,'counts',counts,'run_context',ctx.snapshot());
  failureFile=fullfile(o.OutputFolder,['failure_',char(java.util.UUID.randomUUID()),'.mat']);atomic(failureFile,struct('failure',failure,'segments',{segments},'partial_flow_matrices',{Phi}));
  state.failure=identity(failureFile);state.status='diagnostic_frontier_retained';store();fprintf('PK_VARIATIONAL FRONTIER %s\n',err.identifier);break;
 end
end
if isempty(state.queue),state.status='registered_selection_variational_analyses_closed';elseif ~strcmp(state.status,'diagnostic_frontier_retained'),state.status='analysis_limit_resumable';end
state.counts=counts;store();
 function f=native(time,stateVector,mode),ctx.check();counts.native_flow_point_evaluations=counts.native_flow_point_evaluations+1;f=flow.evaluate(time,stateVector,mode,p);end
 function dY=variational(vtime,vY,vmode,vsol,vfd)
  ctx.check();counts.variational_RHS_calls=counts.variational_RHS_calls+1;vx=deval(vsol,vtime);vJ=vfd.compute(@(trial)native(vtime,trial,vmode),vx);dY=reshape(vJ*reshape(vY,14,14),[],1);
 end
 function store(),state.last_run_context=ctx.snapshot();state.counts=counts;stage=[tempname(o.OutputFolder),'.mat'];save(stage,'state','-v7.3');movefile(stage,checkpoint,'f');end
end

function audit=guardAudit(sol,q,p,guards,native,ctx,phase)
T=sol.x(:);X=sol.y.';N=numel(T);D=zeros(N,4);G=D;A=zeros(N,1);
for j=1:N,if mod(j,128)==1,ctx.check();end;f=native(T(j),X(j,:).',q);G(j,:)=guards.legValues(X(j,:).',p).';D(j,:)=guards.legLieDerivatives(X(j,:).',f,p).';A(j)=f(4);end
signs=1-2*double(q(:));features={};properMinimum=Inf;
for leg=1:4
 hit=find(D(1:end-1,leg).*D(2:end,leg)<0);
 for j=hit(:).'
  tm=fzero(@slope,[T(j),T(j+1)],optimset('Display','off','TolX',1e-13));if tm-T(1)<1e-8||T(end)-tm<1e-8,continue;end
  x=deval(sol,tm);g=guards.legValues(x,p);minimum=signs(leg)*D(j,leg)<0&&signs(leg)*D(j+1,leg)>0;
  features{end+1}=struct('leg',leg,'time',tm,'proper_margin',signs(leg)*g(leg),'proper_minimum',minimum);if minimum,properMinimum=min(properMinimum,signs(leg)*g(leg));end %#ok<AGROW>
 end
end
sectionRoots={};hit=find(X(1:end-1,4).*X(2:end,4)<0);
for j=hit(:).',tm=fzero(@section,[T(j),T(j+1)],optimset('Display','off','TolX',1e-13));if tm-T(1)<1e-8||T(end)-tm<1e-8,continue;end;x=deval(sol,tm);f=native(tm,x,q);sectionRoots{end+1}=struct('time',tm,'acceleration',f(4));end %#ok<AGROW>
rootSlopes=cellfun(@(r)r.acceleration,sectionRoots);ordinaryInitial=phase>1;ordinaryFinal=phase<3;
boundaryMargin=Inf;if ~ordinaryInitial,boundaryMargin=min(boundaryMargin,min(signs.'.*G(1,:)));end;if ~ordinaryFinal,boundaryMargin=min(boundaryMargin,min(signs.'.*G(end,:)));end
theta=X(:,5)+X(:,[7 9 11 13]);cosine=Inf;if any(q),mask=repmat(q(:).',size(X,1),1);cosine=min(cos(theta(mask)));end
audit=struct('phase',phase,'stationary_guard_features',{features},'minimum_other_proper_stationary_margin',properMinimum, ...
 'nonincident_section_boundary_margin',boundaryMargin,'minimum_saved_proper_margin',min(G.*signs.',[],'all'), ...
 'minimum_saved_stance_cosine',cosine,'interior_section_crossings',{sectionRoots}, ...
 'numerical_isolation_gate',properMinimum>1e-4&&boundaryMargin>1e-4&&min(G.*signs.',[],'all')>-1e-8&&cosine>.1&&all(rootSlopes>.1), ...
 'all_root_exclusion_validated',false,'scope','Numerical native dense-flow stationary-feature/sign-crossing isolation. Incident TD/LO endpoints are excluded from positive margin tests; downward return apex is an explicit terminal projection.');
 function value=slope(time),ctx.check();x=deval(sol,time);f=native(time,x,q);d=guards.legLieDerivatives(x,f,p);value=d(leg);end
 function value=section(time),ctx.check();x=deval(sol,time);value=x(4);end
end
function out=track(M,reference)
[W,D]=eig(M);values=diag(D);score=zeros(4,1);for j=1:4,score(j)=abs(W(:,j)'*reference)/(norm(W(:,j))*norm(reference));end
[sorted,order]=sort(score,'descend');i=order(1);out=struct('all_values',values,'all_vectors',W,'selected_index',i,'value',values(i),'selected_vector',W(:,i), ...
 'odd_alignment',sorted(1),'alignment_gap',sorted(1)-sorted(2),'eigenvector_condition',cond(W), ...
 'qualified',sorted(1)>.99&&sorted(1)-sorted(2)>.1&&abs(imag(values(i)))<1e-8);
end
function epoch=methodEpoch(),names={'ContinuousDynamics_v3','GuardFunctions_v3','ResetMap_v3','QuadrupedPhysicalChart_v3','FiniteDifferenceJacobian_v3','QuadrupedEnergy_v3'};epoch=[{identity([mfilename('fullpath'),'.m'])},cellfun(@(n)identity(which(n)),names,'UniformOutput',false)];end
function atomic(f,p),assert(~isfile(f));stage=[tempname(fileparts(f)),'.mat'];save(stage,'-struct','p','-v7.3');movefile(stage,f);end
function verify(id),assert(strcmp(RoundSHA256_v3(id.path),id.sha256));end
function id=identity(f),id=struct('path',char(java.io.File(f).getCanonicalPath()),'sha256',RoundSHA256_v3(f));end
