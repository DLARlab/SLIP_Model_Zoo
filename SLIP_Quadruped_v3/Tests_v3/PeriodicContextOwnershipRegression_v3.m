function results=PeriodicContextOwnershipRegression_v3(runTrace)
%PERIODICCONTEXTOWNERSHIPREGRESSION_V3 One inherited owner through admission.
% Synthetic refusal cases perform no physical return map. The optional short
% B diagnostic checks ODE interruption and plain callback/context evidence.
    if nargin<1,runTrace=false;end
    root=fileparts(fileparts(mfilename('fullpath')));
    file=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
        'Strict_Contact_Results','Validated_Generic_Principal_Points','B_Amplitude_06505','C1_B_10_20_2.mat');
    saved=load(file,'solutions');orbit=saved.solutions{1}.orbit;
    seed=struct('state',orbit.initial_state,'mode',orbit.initial_mode,'parameter',orbit.parameter, ...
        'return_policy',BLMarkedApexReturnPolicy_v3(),'occurrence',1);
    a=NumericalRunContext_v3('service-owner-A',60);b=NumericalRunContext_v3('service-owner-B',60);
    map=makeMap(orbit);map.RunContext=a;residual=struct('Map',map);
    ownershipFixture=BudgetAfterFiniteResidual_v3(map,orbit.initial_state);
    [~,conflict]=PeriodicSolutionSolver_v3(seed,struct('Residual',ownershipFixture,'Coordinates',1, ...
        'AugmentedParameter',orbit.parameter,'RunContext',b,'TraceFailure',false));
    assert(strcmp(conflict.primary_failure.identifier,'PeriodicSolutionSolver_v3:RunContextConflict'));
    assert(map.RunContext==a&&a.MapAttempts==0&&b.MapAttempts==0);
    [~,solverConflict]=PeriodicSolutionSolver_v3(struct(),struct('RunContext',a, ...
        'SolverOptions',struct('RunContext',b),'TraceFailure',false));
    assert(strcmp(solverConflict.primary_failure.identifier,'PeriodicSolutionSolver_v3:RunContextConflict'));
    expired=NumericalRunContext_v3('inherited-expired-owner',.001);pause(.01);
    [~,fromSolver]=PeriodicSolutionSolver_v3(struct(),struct('SolverOptions',struct('RunContext',expired),'TraceFailure',true));
    assert(strcmp(fromSolver.status,'budget_refusal')&&strcmp(fromSolver.run_context.identity,expired.Identity));
    map.RunContext=expired;
    [~,fromMap]=PeriodicSolutionSolver_v3(struct(),struct('Residual',residual,'TraceFailure',true));
    assert(strcmp(fromMap.status,'budget_refusal')&&strcmp(fromMap.run_context.identity,expired.Identity));
    assert(map.RunContext==expired&&expired.MapAttempts==0);
    [~,identical]=PeriodicSolutionSolver_v3(struct(),struct('Residual',residual,'RunContext',expired, ...
        'SolverOptions',struct('RunContext',expired),'TraceFailure',true));
    assert(strcmp(identical.status,'budget_refusal'));
    assert(~hasContext(conflict,0)&&~hasContext(solverConflict,0)&&~hasContext(fromSolver,0)&&~hasContext(fromMap,0)&&~hasContext(identical,0));
    live=NumericalRunContext_v3('finite-base-budget-refusal',60);map=makeMap(orbit);map.RunContext=live;
    fixture=BudgetAfterFiniteResidual_v3(map,orbit.initial_state);
    seed=struct('state',orbit.initial_state,'mode',orbit.initial_mode,'parameter',orbit.parameter, ...
        'return_policy',map.ReturnPolicy,'occurrence',1);
    [~,budget]=PeriodicSolutionSolver_v3(seed,struct('Residual',fixture,'Coordinates',1, ...
        'AugmentedParameter',orbit.parameter,'RunContext',live,'MaxReturnTime',.002, ...
        'TraceFailure',true,'SolverOptions',struct('Algorithm','newton','MaxIterations',1)));
    assert(strcmp(budget.status,'budget_refusal')&&fixture.Evaluations>=2);
    assert(~isfield(budget.partial_evidence,'failure_trace')&&isfield(budget.partial_evidence,'failure_trace_skipped'));
    assert(~hasContext(budget,0));
    refused=false;
    try,SourceTrialTrace_v3(seed,struct('Horizon',.002,'RunContext',expired));
    catch exception,refused=strcmp(exception.identifier,'NumericalRunContext_v3:Deadline');end
    assert(refused,'An expired direct diagnostic trace started physical propagation.');
    results=struct('passed',true,'conflicting_map_owner_rejected',true, ...
        'conflicting_solver_owner_rejected',true,'solver_owner_inherited',true, ...
        'map_owner_inherited',true,'identical_owners_accepted',true, ...
        'budget_diagnostic_skipped',true,'direct_expired_trace_refused',true,'trace_exercised',false);
    sources={which('PeriodicSolutionSolver_v3'),which('SourceTrialTrace_v3'), ...
        which('NumericalRunContext_v3'),mfilename('fullpath'),which('BudgetAfterFiniteResidual_v3')};
    if ~endsWith(sources{4},'.m'),sources{4}=[sources{4},'.m'];end
    results.source_identities=cellfun(@(f)struct('path',f,'sha256',RoundSHA256_v3(f)),sources,'UniformOutput',false);
    if runTrace
        SourceTrialTrace_v3(seed,struct('Horizon',1e-4)); % Warm native code before the short deadline.
        short=NumericalRunContext_v3('short-B-diagnostic-owner',.4);
        trace=SourceTrialTrace_v3(seed,struct('Horizon',.1,'RunContext',short, ...
            'Integration',struct('MaxStep',.001,'RelTol',1e-10,'AbsTol',1e-12,'ODEOptions',odeset('OutputFcn',@slowOutput))));
        assert(~trace.execution.success&&strcmp(trace.execution.failure.stage,'continuous-integration'));
        assert(strcmp(trace.diagnostic_status,'budget_interrupted')&& ...
            strcmp(trace.diagnostic_interruption.identifier,'NumericalRunContext_v3:Deadline'));
        assert(trace.execution.final_time<trace.horizon&&trace.run_context.elapsed_seconds>=trace.run_context.max_wall_seconds);
        assert(strcmp(trace.run_context.identity,short.Identity)&&~hasContext(trace,0));
        assert(isequal(odeget(trace.effective_integration_settings.ODEOptions,'OutputFcn',[]),@slowOutput));
        destination=[tempname,'.mat'];clean=onCleanup(@()removeFile(destination)); %#ok<NASGU>
        save(destination,'trace','-v7.3');readback=load(destination);assert(~hasContext(readback,0));
        results.trace_exercised=true;results.trace_context=trace.run_context;
        results.trace_failure_identifier=trace.execution.failure.identifier;
        results.trace_context_free=true;results.saved_trace_context_free=true;
    end
    fprintf('PeriodicContextOwnershipRegression_v3: PASS (short_trace=%d)\n',runTrace);
end
function map=makeMap(orbit)
    map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
        HybridSimulator_v3(),BLMarkedApexReturnPolicy_v3());
end
function stop=slowOutput(~,~,~),pause(.02);stop=0;end
function removeFile(file),if isfile(file),delete(file);end,end
function yes=hasContext(value,depth)
    assert(depth<80);yes=isa(value,'NumericalRunContext_v3');if yes,return;end
    if isstruct(value)
        fields=fieldnames(value);for j=1:numel(value),for k=1:numel(fields),if hasContext(value(j).(fields{k}),depth+1),yes=true;return;end,end,end
    elseif iscell(value)
        for j=1:numel(value),if hasContext(value{j},depth+1),yes=true;return;end,end
    elseif isa(value,'function_handle')
        f=functions(value);if isfield(f,'workspace'),yes=hasContext(f.workspace,depth+1);end
    elseif isobject(value)&&~isstring(value)&&~isdatetime(value)&&~isduration(value)&&~iscategorical(value)
        fields=properties(value);for j=1:numel(value),for k=1:numel(fields),if hasContext(value(j).(fields{k}),depth+1),yes=true;return;end,end,end
    end
end
