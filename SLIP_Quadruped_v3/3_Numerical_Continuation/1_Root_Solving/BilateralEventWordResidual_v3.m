classdef BilateralEventWordResidual_v3 < handle
    %BILATERALEVENTWORDRESIDUAL_V3 Diagnostic coupled event-time shooting.
    % z=[u8;mechanicalEnergy;all positive phase durations], dimension N+10.
    % Native smooth flows/resets are composed for a DECLARED bilateral word.
    % This is not an autonomous return and exposes no Map/createOrbit API.
    % Every candidate needs a separate autonomous return and shared admission.
    properties (SetAccess=private)
        Schema
        PhysicalParameter
        InitialState
        InitialMode
        Family
        Cohorts
        PhaseModes
        Context
        Integration
        SelectorKind
        SelectorTarget
        SourceIdentity
        InitialCoordinates
        CoordinateScale
        ResidualScale
        MaximumScaledDistance
        Flow
        Guards
        Reset
        EvaluationCount=0
        ODESegmentAttempts=0
        ODESegmentCompleted=0
        RHSCount=0
        SegmentJournal={}
        LastSegments={}
    end
    methods
        function obj=BilateralEventWordResidual_v3(state,p,cohorts,durations,context,options)
            if nargin<6,options=struct();end
            o=struct('Integration',struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.002), ...
                'SelectorKind','apex-velocity','SelectorTarget',NaN,'MaximumScaledDistance',.5, ...
                'SourceIdentity',struct());
            for key=fieldnames(options).',assert(isfield(o,key{1}),'BilateralWord:Option','Unknown option.');o.(key{1})=options.(key{1});end
            assert(isa(context,'NumericalRunContext_v3'));context.check();obj.Context=context;
            obj.Schema=QuadrupedSchema_v3.shared();s=obj.Schema;obj.PhysicalParameter=s.validateParameter(p);
            obj.InitialState=s.validateState(state);obj.InitialMode=false(4,1);x=obj.InitialState;
            assert(isequal(obj.PhysicalParameter,[10;10;20;20;1;1;0;0;2;.5]),'BilateralWord:Parameter','This declared chart is principal-parameter only.');
            assert(x(1)==0&&x(4)==0&&x(3)>0&&max(abs(x([7 8 11 12])-x([9 10 13 14])))<=1e-12, ...
                'BilateralWord:Section','Supply a bilateral all-flight apex with horizontal gauge fixed.');
            assert(iscell(cohorts)&&isvector(cohorts)&&~isempty(cohorts));cohorts=cohorts(:).';n=numel(cohorts);
            obj.Flow=ContinuousDynamics_v3(s);obj.Guards=GuardFunctions_v3(s);obj.Reset=ResetMap_v3(s);
            transition=ModeTransition_v3(s);q=obj.InitialMode;obj.PhaseModes=cell(1,n+1);obj.PhaseModes{1}=q;
            for k=1:n
                ids=sort(cohorts{k}(:).');assert(numel(ids)==2&&all(ids>=1&ids<=8)&&numel(unique(ids))==2);
                legs=s.Event.LegIndices(ids);assert(isequal(sort(legs(:).'),[1 2])||isequal(sort(legs(:).'),[3 4]));
                % A cohort is a complete bilateral TD or complete bilateral LO.
                assert(all(s.Event.IsTouchdown(ids))||all(~s.Event.IsTouchdown(ids)),'BilateralWord:Cohort','Mixed TD/LO cohort is invalid.');
                q=transition.applyBatch(ids,q);obj.PhaseModes{k+1}=q;cohorts{k}=ids;
            end
            assert(isequal(q,obj.InitialMode),'BilateralWord:ModeClosure','The declared word must close its contact mode.');obj.Cohorts=cohorts;
            durations=durations(:);assert(numel(durations)==n+1&&all(isfinite(durations))&&all(durations>1e-5)&&sum(durations)<30);
            assert(any(strcmp(o.SelectorKind,{'apex-velocity','angle-contrast','mechanical-energy'}))&&isfinite(o.SelectorTarget));
            validateattributes(o.MaximumScaledDistance,{'numeric'},{'real','scalar','positive','finite'});
            obj.Integration=o.Integration;obj.SelectorKind=o.SelectorKind;obj.SelectorTarget=o.SelectorTarget;
            obj.MaximumScaledDistance=o.MaximumScaledDistance;obj.SourceIdentity=o.SourceIdentity;
            map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4),HybridSimulator_v3(o.Integration), ...
                BLMarkedApexReturnPolicy_v3(),struct('RunContext',context));
            obj.Family=EnergyFamilyResidual_v3(PeriodicOrbitResidual_v3(map,x),x,obj.InitialMode,obj.PhysicalParameter,struct('Symmetry','left-right'));
            assert(isequal(obj.Family.CoordinateIndices(:),[2;3;5;6;7;8;11;12]));
            E=QuadrupedEnergy_v3.evaluate(x,obj.InitialMode,obj.PhysicalParameter);
            obj.InitialCoordinates=[obj.Family.packState(x);E;durations];
            obj.CoordinateScale=[max(1,abs(obj.InitialCoordinates(1:9)));max(.1,durations)];
            obj.ResidualScale=ones(n+10,1);obj.ResidualScale(8)=max(1,abs(E));
            if ~strcmp(obj.SelectorKind,'angle-contrast'),obj.ResidualScale(end)=max(1,abs(obj.SelectorTarget));end
        end

        function d=definition(obj)
            d=struct('schema','bilateral-declared-event-word-coupled-shooting-v1', ...
                'source_identity',obj.SourceIdentity,'initial_state',obj.InitialState,'physical_parameter',obj.PhysicalParameter, ...
                'initial_mode',obj.InitialMode,'cohorts',{obj.Cohorts},'phase_modes',{obj.PhaseModes}, ...
                'initial_coordinates',obj.InitialCoordinates,'coordinate_scale',obj.CoordinateScale,'residual_scale',obj.ResidualScale, ...
                'coordinate_indices',obj.Family.CoordinateIndices,'closure_indices',obj.Family.ClosureIndices, ...
                'selector_kind',obj.SelectorKind,'selector_target',obj.SelectorTarget,'integration',obj.Integration, ...
                'maximum_scaled_distance',obj.MaximumScaledDistance,'unknown_count',numel(obj.InitialCoordinates), ...
                'equation_count',numel(obj.InitialCoordinates),'autonomous_return',false,'admission_claimed',false, ...
                'scope','All section coordinates, mechanical energy and phase durations are solved together. The declared word is an acquisition hypothesis; earlier guards, orientation, stance domains and primitive identity require actual autonomous execution.');
        end
        function x=fullState(obj,z,varargin),x=obj.Family.fullState(z(1:8));end
        function r=evaluate(obj,z,p,q),[r,~]=obj.evaluateWithInfo(z,p,q);end
        function [r,info]=evaluateWithInfo(obj,z,p,q,varargin) %#ok<INUSD>
            obj.Context.check();obj.EvaluationCount=obj.EvaluationCount+1;z=z(:);n=numel(obj.Cohorts);
            assert(numel(z)==n+10&&all(isfinite(z))&&isequal(p(:),obj.PhysicalParameter)&&isequal(logical(q(:)),obj.InitialMode));
            assert(norm((z-obj.InitialCoordinates)./obj.CoordinateScale)<=obj.MaximumScaledDistance,'BilateralWord:Locality','Trial leaves the registered acquisition frame.');
            durations=z(10:end);assert(all(durations>1e-5)&&sum(durations)<30,'BilateralWord:Durations','All phase durations must remain positive and inside the declared operational cap.');
            x0=obj.fullState(z);assert(x0(3)>0);x=x0;t=0;guards=zeros(n,1);slopes=guards;pairErrors=guards;resetRecords=cell(1,n);obj.LastSegments={};
            for k=1:n+1
                mode=obj.PhaseModes{k};[last,segment]=obj.integrate(x,mode,t,t+durations(k));obj.LastSegments{k}=segment;t=t+durations(k);
                if k<=n
                    ids=obj.Cohorts{k};legs=obj.Schema.Event.LegIndices(ids);g=obj.Guards.legValues(last,p);
                    flow=obj.Flow.evaluate(t,last,mode,p);dg=obj.Guards.legLieDerivatives(last,flow,p);
                    guards(k)=g(legs(1));slopes(k)=dg(legs(1));pairErrors(k)=max(abs(g(legs)-guards(k)));
                    x=obj.Reset.applyBatch(ids,t,last,mode,p);
                    resetRecords{k}=struct('ids',ids,'time',t,'state_before',last,'state_after',x, ...
                        'mode_before',mode,'mode_after',obj.PhaseModes{k+1});
                else,x=last;end
            end
            delta=x(obj.Family.CoordinateIndices)-x0(obj.Family.CoordinateIndices);H=QuadrupedEnergy_v3.evaluate(x0,obj.InitialMode,p);
            switch obj.SelectorKind
                case 'apex-velocity',selector=x0(2)-obj.SelectorTarget;
                case 'angle-contrast',selector=x0(7)-x0(11)-obj.SelectorTarget;
                case 'mechanical-energy',selector=z(9)-obj.SelectorTarget;
            end
            raw=[delta(obj.Family.ClosureIndices);H-z(9);guards;x(4);selector];r=raw./obj.ResidualScale;
            full=x-x0;full(1)=0;flow=obj.Flow.evaluate(t,x,obj.InitialMode,p);
            info=struct('acquisition_evaluation_completed',true,'physical_residual',raw,'scaled_residual',r, ...
                'initial_state',x0,'next_state',x,'full13_delta',full(2:14),'full13_norm',norm(full(2:14),inf), ...
                'actual_initial_energy',H,'energy_unknown',z(9),'period_guess',t,'phase_durations',durations, ...
                'guard_rows',guards,'guard_slopes',slopes,'bilateral_guard_errors',pairErrors,'native_reset_records',{resetRecords}, ...
                'terminal_apex_acceleration',flow(4),'selector_residual',selector,'counts',obj.counts(), ...
                'forced_word_trial',true,'autonomous_return_claimed',false,'native_admission_claimed',false);
            obj.Context.check();
        end
        function out=counts(obj)
            out=struct('mathematical_residual_evaluations',obj.EvaluationCount,'smooth_ODE_segment_attempts',obj.ODESegmentAttempts, ...
                'smooth_ODE_segment_completed',obj.ODESegmentCompleted,'native_flow_RHS_calls',obj.RHSCount, ...
                'Poincare_maps_invoked_by_this_residual',0,'scope','RHS calls cover integrated smooth phases only; other native energy/guard/point calls are not included or asserted zero.');
        end
        function [modes,details]=modeCandidates(obj,varargin) %#ok<INUSD>
            modes={obj.InitialMode};details=struct('mode',obj.InitialMode,'source','declared-word-diagnostic','reason','No autonomous mode search or admission.');
        end
    end
    methods (Access=private)
        function [last,segment]=integrate(obj,x,q,t0,t1)
            obj.Context.check();obj.ODESegmentAttempts=obj.ODESegmentAttempts+1;slot=numel(obj.SegmentJournal)+1;
            obj.SegmentJournal{slot}=struct('start_time',t0,'end_time',t1,'mode',q,'completed',false,'failure',struct());
            opts=odeset('RelTol',obj.Integration.RelTol,'AbsTol',obj.Integration.AbsTol,'MaxStep',obj.Integration.MaxStep, ...
                'OutputFcn',@(t,y,flag)NumericalRunContext_v3.outputCheck(obj.Context,[],t,y,flag));
            try
                sol=ode45(@rhs,[t0 t1],x,opts);obj.Context.check();
                assert(abs(sol.x(end)-t1)<=32*eps(max(1,abs(t1)))&&all(isfinite(sol.y),'all'));
                last=sol.y(:,end);obj.ODESegmentCompleted=obj.ODESegmentCompleted+1;obj.SegmentJournal{slot}.completed=true;
                segment=struct('time',sol.x(:),'state',sol.y.','mode',q,'time_interval',[t0 t1], ...
                    'mathematical_mode_phase',true,'physical_admission',false);
            catch err
                obj.SegmentJournal{slot}.failure=struct('identifier',err.identifier,'message',err.message);rethrow(err)
            end
            function dx=rhs(t,y),obj.Context.check();obj.RHSCount=obj.RHSCount+1;dx=obj.Flow.evaluate(t,y,q,obj.PhysicalParameter);end
        end
    end
end
