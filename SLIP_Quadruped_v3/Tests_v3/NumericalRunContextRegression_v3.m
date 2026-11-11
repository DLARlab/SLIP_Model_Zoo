function results=NumericalRunContextRegression_v3(runPhysical)
%NUMERICALRUNCONTEXTREGRESSION_V3 Shared deadlines, map counts and no leaks.
% The physical control also exercises BL lookahead and fresh PSS replays.
if nargin<1,runPhysical=true;end
context=NumericalRunContext_v3('context-regression',60);
map=oscillatorMap(false);map.RunContext=context;
[~,info]=map.evaluate([0;-1],false,1);
snapshot=context.snapshot();
assert(snapshot.map_attempts==1&&snapshot.map_completed==1&&snapshot.map_unfinished==0);
assert(~hasContext(info,0),'A public map report retained an ephemeral run context.');
assert(isempty(odeget(info.integration_overrides.ODEOptions,'OutputFcn',[])));
assert(info.shared_deadline_instrumentation.installed);
replacementRejected=false;
try,map.evaluate([0;-1],false,1,struct('RunContext',[]));
catch exception,replacementRejected=strcmp(exception.identifier,'PoincareMap_v3:RunContextReplacement');end
assert(replacementRejected,'Nested settings disabled an installed shared deadline.');
try
    map.evaluate([0;1],false,1);
    error('NumericalRunContextRegression_v3:ExpectedFailure','Invalid initial section was accepted.');
catch exception
    assert(strcmp(exception.identifier,'PoincareMap_v3:InvalidInitialSection'));
end
afterFailure=context.snapshot();
assert(afterFailure.map_attempts==2&&afterFailure.map_completed==1&&afterFailure.map_unfinished==0);
deadline=NumericalRunContext_v3('ode-deadline-regression',.15);
slow=oscillatorMap(true);slow.RunContext=deadline;
interrupted=false;
try,slow.evaluate([0;-1],false,1);
catch exception,interrupted=hasIdentifier(exception,'NumericalRunContext_v3:Deadline');end
assert(interrupted,'The shared deadline did not interrupt continuous propagation.');
deadlineSnapshot=deadline.snapshot();
assert(deadlineSnapshot.map_attempts==1&&deadlineSnapshot.map_completed==0&&deadlineSnapshot.map_unfinished==0);
results=struct('map',snapshot,'after_failure',afterFailure,'deadline',deadlineSnapshot, ...
    'passed',true,'physical_exercised',false);
expired=NumericalRunContext_v3('already-expired-regression',.001);pause(.01);
[~,expiredReport]=PeriodicSolutionSolver_v3(struct(),struct('RunContext',expired,'TraceFailure',false));
assert(strcmp(expiredReport.status,'budget_refusal')&&~expiredReport.accepted);
assert(~hasContext(expiredReport,0));
root=RootSolver_v3('RunContext',expired);
[~,expiredRoot]=root.solve(@(x)x-1,0,[],[]);
assert(strcmp(expiredRoot.status,'budget_refusal')&&~expiredRoot.converged);
if runPhysical
    v3=fileparts(fileparts(mfilename('fullpath')));
    file=fullfile(v3,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
        'Strict_Contact_Results','Validated_Generic_Principal_Points','B_Amplitude_06505','C1_B_10_20_2.mat');
    saved=load(file,'solutions');orbit=saved.solutions{1}.orbit;
    physical=NumericalRunContext_v3('principal-B-shared-context',180);
    opts=struct('RunContext',physical,'TraceFailure',false,'MaxWallSeconds',170,'Symmetry','left-right', ...
        'Integration',struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001), ...
        'ReplayIntegration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005), ...
        'SolverOptions',struct('MaxIterations',20));
    [solution,report]=PeriodicSolutionSolver_v3(orbit,opts);
    if ~report.accepted
        fprintf('Physical context control failed: %s; primary=%s; replay=%s; journal=%s\n', ...
            report.status,jsonencode(report.primary_failure),jsonencode(report.replay_failure),jsonencode(physical.snapshot()));
    end
    assert(report.accepted&&~isempty(solution),'The principal B control did not pass independent shared admission.');
    assert(~hasContext(report,0),'The shared admission report retained a run context.');
    physicalSnapshot=physical.snapshot();
    assert(physicalSnapshot.map_attempts>=12&&physicalSnapshot.map_completed>=12&&physicalSnapshot.map_unfinished==0, ...
        'BL lookahead, correction and independent replays must all enter the same map recorder.');
    assert(all(structfun(@logical,report.acceptance_gates)));
    checkpoint=[tempname,'.mat'];cleanup=onCleanup(@()deleteIfPresent(checkpoint)); %#ok<NASGU>
    save(checkpoint,'report','physicalSnapshot','-v7.3');
    loaded=load(checkpoint);
    assert(~hasContext(loaded,0),'Saved evidence retained a live deadline collaborator.');
    results.physical_exercised=true;results.physical=physicalSnapshot;
    results.physical_full_closure=report.full_closure;
    results.physical_full_closure_residual=report.full_closure_residual;
    results.physical_acceptance_gates=report.acceptance_gates;
    results.physical_effective_correction_ode=report.effective_correction_ode;
    results.physical_effective_replay_ode=report.effective_replay_ode;
    results.report_context_free=true;results.saved_report_context_free=true;
end
fprintf('NumericalRunContextRegression_v3: PASS (physical=%d)\n',runPhysical);
end

function map=oscillatorMap(slow)
if slow,flow=@slowFlow;else,flow=@normalFlow;end
system=HybridSystemBase_v3(struct('StateDimension',2,'ParameterDimension',1, ...
    'FlowFunction',flow,'ActiveGuardsFunction',@emptyGuards));
section=PoincareSection_v3(@(x,p)x(1),struct('Name','oscillator-zero', ...
    'DerivativeFunction',@(~,x,~,~,~)x(2),'ProjectionFunction',@(x,p)[0;x(2)],'Direction',-1));
map=PoincareMap_v3(system,section,HybridSimulator_v3(struct( ...
    'RelTol',1e-9,'AbsTol',1e-11,'MaxStep',.05)),FirstReturnPolicy_v3(),struct('MaxReturnTime',8));
end

function f=normalFlow(~,x,~,p),f=[x(2);-p(1)^2*x(1)];end
function f=slowFlow(t,x,q,p),pause(.01);f=normalFlow(t,x,q,p);end
function g=emptyGuards(~,~,~,~),g=struct([]);end
function yes=hasIdentifier(exception,id)
yes=strcmp(exception.identifier,id);
for k=1:numel(exception.cause),yes=yes||hasIdentifier(exception.cause{k},id);end
end
function yes=hasContext(value,depth)
assert(depth<80,'NumericalRunContextRegression_v3:Depth','Unexpected cyclic evidence graph.');
yes=isa(value,'NumericalRunContext_v3');if yes,return;end
if isstruct(value)
    names=fieldnames(value);
    for index=1:numel(value)
        for k=1:numel(names),if hasContext(value(index).(names{k}),depth+1),yes=true;return;end,end
    end
elseif iscell(value)
    for k=1:numel(value),if hasContext(value{k},depth+1),yes=true;return;end,end
elseif isa(value,'function_handle')
    details=functions(value);
    if isfield(details,'workspace'),yes=hasContext(details.workspace,depth+1);end
elseif istable(value)
    yes=hasContext(table2struct(value),depth+1);
elseif isobject(value)&&~isstring(value)&&~isdatetime(value)&&~isduration(value)&&~iscategorical(value)
    names=properties(class(value));
    for index=1:numel(value)
        for k=1:numel(names),if hasContext(value(index).(names{k}),depth+1),yes=true;return;end,end
    end
end
end
function deleteIfPresent(file),if isfile(file),delete(file);end,end
