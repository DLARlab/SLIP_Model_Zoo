function [freshOrbit,freshReport,evidence]=ValidatePeriodicContinuationSeed_v3(orbit,report,symmetry,limit,PointCheck,runContext)
%VALIDATEPERIODICCONTINUATIONSEED_V3 Fresh fixed-state continuation intake.
% Default: E0=energy(literal state,q,p), coupled [u;E], selector E-E0=0.
% Explicit literal-stored-independent9-v1 mode reuses the bound stored E9
% exactly as selector, never reconstructs it from H; defaults are unchanged.
% The shared PSS uses root-newton with at most one Newton iteration. A step
% that changes even one raw state/mode/parameter bit refuses the intake.
% Fresh T/stride are compared separately; no old P edge or exact identity is
% requalified. The caller owns prepared/returned custody. ContinuePeriodic-
% Branch calls with PointCheck=[] and persists the result before callbacks.
% LIMIT has deadline_unix_seconds, deadline_monotonic_ns and optionally
% IntegrationMaxStep (default .001). Failures RETURN actual diagnostics.
% Optional sixth argument RunContext (or LIMIT.RunContext) is inherited;
% otherwise one context is created from the existing clocks. A named
% PointCheck declaring a fourth argument receives that same context.
    if nargin<5,PointCheck=[];end
    if nargin<6,runContext=[];end
    freshOrbit=[];freshReport=struct();entered=tic;
    evidence=struct('schema','fixed-state-periodic-continuation-intake-v1', ...
        'accepted',false,'native_service_called',false,'native_service_returned',false, ...
        'root_solver_called',false,'root_solver_returned',false,'root_iterations',[], ...
        'raw_source_unchanged',false,'chart_roundtrip_exact',false, ...
        'candidate_raw_state_unchanged',false,'candidate_mode_unchanged',false, ...
        'candidate_parameter_unchanged',false,'all_nine',false, ...
        'policy_section_match',false,'period_stride_match',false,'point_check_pass',false, ...
        'timely',false,'failure',struct(),'elapsed_seconds',0, ...
        'old_physical_edge_requalified',false,'old_energy_authority_reconstructed',false, ...
        'scope','Fresh fixed-state intake only. Changed states refuse; historical admission and old P are not promoted. Fresh T/stride stay distinct from source values.');
    sourceBefore=[];
    try
        assert(isa(orbit,'HybridOrbit_v3')&&isscalar(orbit)&&isstruct(report)&&isscalar(report), ...
            'ContinuationSeed:Inputs','Use one native orbit and its saved scalar report.');
        assert(isstruct(limit)&&isscalar(limit)&&all(isfield(limit, ...
            {'deadline_unix_seconds','deadline_monotonic_ns'})), ...
            'ContinuationSeed:Clock','Use the caller''s explicit current-process absolute clocks.');
        for clockName={'deadline_unix_seconds','deadline_monotonic_ns'}
            validateattributes(limit.(clockName{1}),{'double'},{'real','scalar','finite'});
        end
        assert(isempty(runContext)||(isa(runContext,'NumericalRunContext_v3')&&isscalar(runContext)), ...
            'ContinuationSeed:RunContext','Use one existing NumericalRunContext_v3 or empty.');
        if isfield(limit,'RunContext')
            inherited=limit.RunContext;limit=rmfield(limit,'RunContext');
            if ~isempty(inherited)
                if isempty(runContext),runContext=inherited;
                else,assert(isa(inherited,'NumericalRunContext_v3')&&isscalar(inherited)&&runContext==inherited, ...
                    'ContinuationSeed:RunContextConflict','Different inherited deadline owners may not be replaced.');end
            end
        end
        created=isempty(runContext);
        if created
            guard(limit);
            runContext=NumericalRunContext_v3(['ValidatePeriodicContinuationSeed-',char(java.util.UUID.randomUUID())],double(secondsLeft(limit)));
        end
        assert(isa(runContext,'NumericalRunContext_v3')&&isscalar(runContext), ...
            'ContinuationSeed:RunContext','Use one existing NumericalRunContext_v3 or empty.');
        runContext.check();entry=runContext.snapshot();remaining=runContext.MaxWallSeconds-entry.elapsed_seconds;
        limit.deadline_unix_seconds=min(limit.deadline_unix_seconds,posixtime(datetime('now','TimeZone','UTC'))+remaining);
        limit.deadline_monotonic_ns=min(limit.deadline_monotonic_ns,double(java.lang.System.nanoTime)+remaining*1e9);
        evidence.run_context_entry=entry;evidence.run_context_ownership=struct('identity',runContext.Identity,'inherited',~created,'created_here',created,'deadline_reset',false,'handle_serialized',false);
        guard(limit);maxStep=.001;
        if isfield(limit,'IntegrationMaxStep'),maxStep=limit.IntegrationMaxStep;end
        validateattributes(maxStep,{'double'},{'real','scalar','finite','positive'});
        profileContract=[];replayOverrides=struct();
        if isfield(limit,'NumericalProfile')&&~isempty(limit.NumericalProfile)
            [profileContract,replayOverrides]=PeriodicContinuationNumericalProfile_v3(limit.NumericalProfile);
        end
        energyAuthority='fresh-derived-H0-v1';stored9=[];
        if isfield(limit,'SourceIntakeEnergyAuthority'),energyAuthority=limit.SourceIntakeEnergyAuthority;end
        assert(ischar(energyAuthority)&&isrow(energyAuthority)&&any(strcmp(energyAuthority, ...
            {'fresh-derived-H0-v1','literal-stored-independent9-v1'})), ...
            'ContinuationSeed:EnergyAuthority','Unknown source intake energy authority.');
        literalStored9=strcmp(energyAuthority,'literal-stored-independent9-v1');
        if literalStored9
            assert(~isempty(profileContract)&&numel(profileContract.MetricScale)==9&&strcmp(char(symmetry),'left-right')&& ...
                isfield(limit,'StoredIndependentCoordinates9')&&isfield(report,'continuation_coordinates'), ...
                'ContinuationSeed:Stored9Evidence','Require the explicit LR profile and actual literal source report9, never an inferred energy.');
            stored9=limit.StoredIndependentCoordinates9;
            validateattributes(stored9,{'double'},{'real','column','finite','numel',9});
            assert(exact(stored9,report.continuation_coordinates)&& ...
                isequal(stored9(1:8),orbit.initial_state([2,3,5,6,7,8,11,12])), ...
                'ContinuationSeed:Stored9Identity','Supplied coordinates and literal stored report/native state must agree exactly.');
            if isfield(report,'final_coordinates'),assert(exact(stored9,report.final_coordinates), ...
                'ContinuationSeed:Stored9FinalCoordinates','Preserve any retained literal final9, not a substituted energy.');end
            evidence.source_intake_energy_authority=energyAuthority;evidence.literal_source_coordinates9=stored9;
            evidence.literal_E9_used_as_selector=true;evidence.derived_H_used_as_selector=false;
            evidence.literal_returned_coordinates9_preserved=false;
            evidence.scope='Fresh fixed-state literal stored9 intake only; same stored E9 selector, exact state/q/p/independent9 required. New PSS and fine2, distinct new owner; no old edge or clock promotion.';
        else
            assert(~isfield(limit,'StoredIndependentCoordinates9'),'ContinuationSeed:MixedEnergyAuthority', ...
                'Stored9 must not be silently ignored under the default H0 selector.');
        end
        sourceBefore=literalRecord(orbit);evidence.source_record=sourceBefore;
        validateattributes(orbit.period,{'double'},{'real','scalar','finite','positive'});
        validateattributes(orbit.stride_displacement,{'double'},{'real','vector','numel',14,'finite'});
        schema=QuadrupedSchema_v3.shared();
        assert(exact(schema.validateState(orbit.initial_state),orbit.initial_state) ...
            &&exact(schema.validateMode(orbit.initial_mode),orbit.initial_mode) ...
            &&exact(schema.validateParameter(orbit.parameter),orbit.parameter), ...
            'ContinuationSeed:LiteralRepresentation','Source must already use the native double-column state/parameters and logical-column mode; no casting or projection is performed.');
        [~,recorded]=RecordedReturnPolicy_v3(report);
        assert(recorded.complete,'ContinuationSeed:Policy','A complete reconstructible actual return policy is required.');
        % Restore a separate handle; the source report''s policy is immutable.
        descriptor=struct('diagnostic_kind','runtime-object-descriptor', ...
            'source_class',recorded.configuration.source_class,'settings',recorded.configuration.settings);
        [policy,restored]=RecordedReturnPolicy_v3(struct('correction_return_policy',descriptor));
        assert(restored.complete&&exact(recorded.configuration,restored.configuration), ...
            'ContinuationSeed:Policy','The complete policy did not roundtrip.');
        profile=struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',maxStep, ...
            'ODEOptions',odeset('OutputFcn',@(~,~,~)double(secondsLeft(limit)<=0)));
        if ~isempty(profileContract)
            hookLimit=struct('deadline_unix_seconds',limit.deadline_unix_seconds,'deadline_monotonic_ns',limit.deadline_monotonic_ns);
            profile=profileContract.Integration;profile.ODEOptions=odeset('OutputFcn',NumericalRunContext_v3.absoluteBudgetOutputHook(runContext,hookLimit));
        end
        map=PoincareMap_v3(Quadrupedal_Dynamics_v3(), ...
            PoincareSection_v3.apex(schema.PhaseIndex),HybridSimulator_v3(profile),policy, ...
            struct('MaxReturnTime',30,'MaxCycleEvents',1000,'MaxSectionCrossings',64,'RunContext',runContext));
        family=EnergyFamilyResidual_v3(PeriodicOrbitResidual_v3(map,orbit.initial_state), ...
            orbit.initial_state,orbit.initial_mode,orbit.parameter,struct('Symmetry',char(symmetry)));
        u=family.packState(orbit.initial_state);
        evidence.chart_roundtrip_exact=exact(family.fullState(u),orbit.initial_state);
        assert(evidence.chart_roundtrip_exact,'ContinuationSeed:Chart','The selected chart must roundtrip the literal raw state exactly.');
        if literalStored9
            assert(isequal(stored9(1:end-1),u),'ContinuationSeed:Stored9Chart','Literal independent source coordinates must match this exact public chart.');
            E0=stored9(end);reference=stored9;
        else
            E0=QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter);
            reference=[u;E0];
        end
        normal=[zeros(numel(u),1);1];
        constraint=struct('reference',reference,'normal',normal,'target',0);
        residual=ConstrainedEnergyResidual_v3(family,1:numel(u),constraint,ones(numel(u)+1,1));
        evidence.new_target_energy=E0;evidence.constraint=constraint;
        evidence.coordinate_indices=family.CoordinateIndices;evidence.energy_pivot=family.EnergyPivot;
        evidence.integration_profile=rmfield(profile,'ODEOptions');
        seed=struct('state',orbit.initial_state,'mode',orbit.initial_mode, ...
            'parameter',orbit.parameter,'return_policy',policy, ...
            'provenance',struct('kind','new fixed-state continuation intake; historical E not reconstructed'));
        if literalStored9,seed.provenance.kind='new fixed-state intake; literal stored independent9 E selector';end
        solver=struct('Algorithm','root-newton','MaxIterations',1, ...
            'MaxFunctionEvaluations',3000,'FunctionTolerance',1e-11, ...
            'ResidualAcceptanceTolerance',1e-10,'StepTolerance',1e-13, ...
            'OptimalityTolerance',1e-18,'ReuseJacobian',false,'UseBroyden',false, ...
            'StateScale',ones(size(reference)), ...
            'Jacobian',FiniteDifferenceJacobian_v3(struct('Method','forward','RelativeStep',1e-5)),'RunContext',runContext);
        if ~isempty(profileContract)
            assert(numel(reference)==numel(profileContract.MetricScale),'ContinuationSeed:CoordinateDimension','The registered continuation invariant was refused.');
            solver=overlay(solver,profileContract.SeedSolverOptions);solver.EnableMapCache=false;
            solver.MaxWallSeconds=min(profileContract.MaximumRootSeconds,max(.001,secondsLeft(limit)));
            solver.Jacobian=ValidSidedFiniteDifferenceJacobian_v3(struct('RelativeStep',1e-8, ...
                'DeadlineUnixSeconds',limit.deadline_unix_seconds,'DeadlineMonotonicNs',limit.deadline_monotonic_ns));
            assert(solver.Jacobian.MaximumHalvings==profileContract.MaximumHalvings,'ContinuationSeed:FDProfile','The registered continuation invariant was refused.');
        end
        % Unit scaling keeps a zero-iteration intake bit-exact. Default
        % scale/unscale arithmetic can move a literal coordinate by one ULP.
        % A genuine Newton change still fails the exact-state checks below.
        settings=struct('Residual',residual,'Coordinates',reference, ...
            'AugmentedParameter',[orbit.parameter;E0],'SolverOptions',solver, ...
            'MaxWallSeconds',max(.001,secondsLeft(limit)),'TraceFailure',false,'RunContext',runContext);
        if ~isempty(profileContract),settings.ReplayIntegration=replayOverrides;end
        guard(limit);evidence.native_service_called=true;
        [freshOrbit,freshReport]=PeriodicSolutionSolver_v3(seed,settings);
        evidence.native_service_returned=true;
        % Capture the literal PSS return before any post-return observation.
        if isfield(limit,'ReturnCaptureFunction')&&~isempty(limit.ReturnCaptureFunction)
            [capturePassed,captureProof]=CapturePeriodicSolutionReturn_v3(limit.ReturnCaptureFunction, ...
                freshOrbit,freshReport,limit,runContext,limit.ReturnCaptureOptions);
            evidence.return_capture=captureProof;freshReport.literal_return_capture=captureProof;
            assert(capturePassed,'ContinuationSeed:ReturnCaptureFrontier','The literal return is retained; no next service is authorized.');
        end
        if ~isempty(profileContract)&&isa(freshOrbit,'HybridOrbit_v3')&&nine(freshReport)
            actual=freshReport.final_coordinates(:);
            assert(numel(actual)==numel(reference)&&isequal(actual(1:end-1),family.packState(freshOrbit.initial_state)), ...
                'ContinuationSeed:IndependentCoordinates','Retain literal returned independent E, never derived H.');
            freshReport.continuation_coordinates=actual;
            evidence.literal_returned_coordinates=actual;evidence.derived_H_substituted_for_solved_energy=false;
            if literalStored9
                evidence.literal_returned_coordinates9_preserved=exact(actual,stored9);
                assert(evidence.literal_returned_coordinates9_preserved,'ContinuationSeed:Stored9Changed', ...
                    'The literal PSS return was retained but changed a stored independent coordinate; no handoff or H fallback.');
            end
        end
        timing=value(freshReport,'phase_timing',struct());
        evidence.root_solver_called=value(timing,'root_solver_call_attempted',false);
        evidence.root_solver_returned=value(timing,'root_solver_call_returned',false);
        root=value(freshReport,'solver',struct());
        evidence.root_iterations=value(value(root,'output',struct()),'iterations',[]);
        evidence.all_nine=nine(freshReport)&&isequal(value(freshReport,'accepted',false),true);
        if ~isempty(profileContract)
            evidence.strict_profile_postcaps=freshReport.full_closure<=profileContract.StrictTolerance&& ...
                freshReport.final_physical_norm<=profileContract.StrictTolerance&&abs(freshReport.constraint_residual)<=profileContract.StrictTolerance;
        end
        evidence.raw_source_unchanged=exact(sourceBefore,literalRecord(orbit));
        assert(evidence.raw_source_unchanged,'ContinuationSeed:SourceMutation','The source record changed during intake.');
        if ~isa(freshOrbit,'HybridOrbit_v3')||~isscalar(freshOrbit)
            error('ContinuationSeed:NoAdmittedOrbit','The native fixed-state service did not return an admitted orbit.');
        end
        evidence.candidate_raw_state_unchanged=exact(freshOrbit.initial_state,orbit.initial_state);
        evidence.candidate_mode_unchanged=exact(freshOrbit.initial_mode,orbit.initial_mode);
        evidence.candidate_parameter_unchanged=exact(freshOrbit.parameter,orbit.parameter);
        evidence.fresh_period=freshOrbit.period;evidence.saved_period=orbit.period;
        evidence.fresh_stride=freshOrbit.stride_displacement;evidence.saved_stride=orbit.stride_displacement;
        evidence.period_scaled_error=abs(freshOrbit.period-orbit.period)/max(1,abs(orbit.period));
        evidence.stride_scaled_inf=norm((freshOrbit.stride_displacement(:)-orbit.stride_displacement(:)) ...
            ./max(ones(14,1),abs(orbit.stride_displacement(:))),Inf);
        evidence.period_tolerance=1e-8;evidence.stride_tolerance=1e-8;
        evidence.period_stride_match=isfinite(evidence.period_scaled_error)&&isfinite(evidence.stride_scaled_inf) ...
            &&evidence.period_scaled_error<=evidence.period_tolerance&&evidence.stride_scaled_inf<=evidence.stride_tolerance;
        if ~isempty(profileContract)
            evidence.period_absolute_error=abs(freshOrbit.period-orbit.period);
            evidence.stride_absolute_inf=norm(freshOrbit.stride_displacement(:)-orbit.stride_displacement(:),Inf);
            evidence.period_tolerance=profileContract.SeedPeriodAbsoluteTolerance;
            evidence.stride_tolerance=profileContract.SeedStrideAbsoluteTolerance;
            evidence.period_stride_match=evidence.period_absolute_error<=evidence.period_tolerance&& ...
                evidence.stride_absolute_inf<=evidence.stride_tolerance;
            evidence.period_stride_tolerance_scope='absolute; legacy scaled diagnostics retained separately';
        end
        section=MatchingReturnSection_v3(orbit,freshOrbit,{report,freshReport});
        evidence.policy_section_match=section.compatible;
        assert(evidence.candidate_raw_state_unchanged&&evidence.candidate_mode_unchanged ...
            &&evidence.candidate_parameter_unchanged,'ContinuationSeed:ChangedState', ...
            'A correction changed the source raw state, modes or parameters; it cannot replace this fixed-state initializer.');
        strictPassed=isempty(profileContract)||evidence.strict_profile_postcaps;
        assert(evidence.all_nine&&strictPassed&&evidence.period_stride_match&&evidence.policy_section_match, ...
            'ContinuationSeed:Admission','Require fresh all-nine, matching policy/section, and bounded saved T/stride differences.');
        evidence.point_check_pass=true;
        if ~isempty(PointCheck)
            assert((ischar(PointCheck)&&isrow(PointCheck))||(isstring(PointCheck)&&isscalar(PointCheck)), ...
                'ContinuationSeed:PointCheck','Use a named MATLAB file adapter, or empty.');
            checkName=char(PointCheck);checkFile=which(checkName);
            assert(~isempty(checkFile)&&endsWith(checkFile,'.m'),'ContinuationSeed:PointCheck','The named adapter must resolve to a MATLAB source file.');
            checkSHA=RoundSHA256_v3(checkFile);guard(limit);
            checkedBefore=literalRecord(freshOrbit);
            runContext.check();
            required=nargin(checkName);if required<0,required=-required-1;end
            if required>=4,[pass,proof]=feval(checkName,freshOrbit,freshReport,limit,runContext);
            else,[pass,proof]=feval(checkName,freshOrbit,freshReport,limit);end
            C1ScientificDigest_v3(proof); % Refuse runtime captures in saved proof.
            assert(islogical(pass)&&isscalar(pass),'ContinuationSeed:PointCheck','The adapter must return a scalar logical and a plain proof.');
            evidence.point_check_pass=pass;evidence.point_check_proof=proof;
            assert(exact(checkedBefore,literalRecord(freshOrbit)), ...
                'ContinuationSeed:PointCheckMutation','A source-check adapter must not edit the returned native record.');
            assert(strcmp(checkSHA,RoundSHA256_v3(checkFile)),'ContinuationSeed:PointCheckEpoch','PointCheck source changed during intake.');
            assert(pass,'ContinuationSeed:PointCheckRefused','The branch-specific source check refused the fresh orbit.');
        end
        guard(limit);evidence.timely=true;evidence.accepted=true;
    catch problem
        evidence.failure=struct('identifier',problem.identifier,'message',problem.message);
    end
    if ~isempty(sourceBefore)
        try
            evidence.raw_source_unchanged=exact(sourceBefore,literalRecord(orbit));
            if ~evidence.raw_source_unchanged,evidence.accepted=false;end
        catch problem
            evidence.accepted=false;
            evidence.failure=struct('identifier',problem.identifier,'message',problem.message);
        end
    end
    evidence.elapsed_seconds=toc(entered);
    if isa(runContext,'NumericalRunContext_v3')&&isscalar(runContext),evidence.run_context=runContext.snapshot();end
end

function r=literalRecord(o)
    r=struct('initial_state',o.initial_state,'initial_mode',o.initial_mode, ...
        'parameter',o.parameter,'period',o.period,'stride_displacement',o.stride_displacement, ...
        'section_chart',o.section_chart,'return_policy_name',o.return_policy_name, ...
        'return_multiplicity',o.return_multiplicity);
end
function yes=exact(a,b)
    yes=strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));
end
function yes=nine(r)
    fields={'full_closure','mode_closure','target_energy','trajectory_energy_variation', ...
        'unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'};
    g=value(r,'acceptance_gates',struct());yes=isstruct(g)&&isscalar(g)&&all(isfield(g,fields));
    if yes,yes=all(cellfun(@(f)isequal(g.(f),true),fields));end
end
function v=value(s,key,fallback)
    v=fallback;if isstruct(s)&&isscalar(s)&&isfield(s,key),v=s.(key);end
end
function left=secondsLeft(limit)
    left=min(limit.deadline_unix_seconds-posixtime(datetime('now','TimeZone','UTC')), ...
        (limit.deadline_monotonic_ns-double(java.lang.System.nanoTime()))/1e9);
end
function guard(limit)
    assert(secondsLeft(limit)>0,'ContinuationSeed:Clock','The caller''s fixed intake clock expired.');
end

function out=overlay(out,value)
for key=fieldnames(value).',out.(key{1})=value.(key{1});end
end
