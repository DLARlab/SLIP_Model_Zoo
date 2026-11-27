classdef FlightGuardConstrainedEnergyResidual_v3 < handle
    %FLIGHTGUARDCONSTRAINEDENERGYRESIDUAL_V3 Native family at a flight extremum.
    % For d section coordinates, w=[u(d);energy;tCritical] has d+2 entries.
    % p=[physical_p10;target_clearance] keeps all physical parameters fixed.
    % Rows are the existing d energy-family equations, g-target, and DgF.
    % FlightSelection defaults to the final positive post-event all-swing
    % interval. The explicit initial-all-swing chart instead starts at the
    % literal section state and ends at its actual first touchdown.
    % Contact times remain autonomous outputs. A zero-clearance root is a
    % diagnostic boundary candidate and deliberately cannot create an orbit.
    properties (SetAccess=private)
        Family
        Map
        PhysicalParameter
        ClosureTolerance
        LegIndex
        CriticalTimeWindow
        ExpectedEntryGuardID
        FlightSelection = 'last-post-event'
        Integration
        ResidualScale
    end
    methods
        function obj=FlightGuardConstrainedEnergyResidual_v3(family,leg,timeWindow,options)
            if nargin<4,options=struct();end
            assert(isa(family,'EnergyFamilyResidual_v3')&&isscalar(family), ...
                'FlightGuardFamily:Family','Use the existing physical energy-family chart.');
            validateattributes(leg,{'double'},{'scalar','integer','>=',1,'<=',4});
            validateattributes(timeWindow,{'double'},{'real','finite','vector','numel',2,'positive'});
            assert(timeWindow(2)>timeWindow(1),'FlightGuardFamily:Window','Critical time needs a fixed positive ordered window from the section.');
            n=numel(family.CoordinateIndices)+2;
            o=struct('ExpectedEntryGuardID',[],'FlightSelection','last-post-event','Integration',struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005), ...
                'ResidualScale',ones(n,1));
            assert(isstruct(options)&&isscalar(options));
            for key=fieldnames(options).'
                assert(isfield(o,key{1}),'FlightGuardFamily:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
            end
            assert(isequal(sort(fieldnames(o.Integration)),{'AbsTol';'MaxStep';'RelTol'}), ...
                'FlightGuardFamily:Integration','Supply exactly the three smooth-flight integration settings.');
            for key=fieldnames(o.Integration).',validateattributes(o.Integration.(key{1}),{'double'},{'scalar','real','finite','positive'});end
            if ~isempty(o.ExpectedEntryGuardID),validateattributes(o.ExpectedEntryGuardID,{'double'},{'scalar','integer','>=',1,'<=',8});end
            assert((ischar(o.FlightSelection)&&isrow(o.FlightSelection)) ...
                ||(isstring(o.FlightSelection)&&isscalar(o.FlightSelection)&&~ismissing(o.FlightSelection)), ...
                'FlightGuardFamily:FlightSelection','FlightSelection must be scalar text.');
            o.FlightSelection=char(o.FlightSelection);
            assert(any(strcmp(o.FlightSelection,{'last-post-event','initial-all-swing'})), ...
                'FlightGuardFamily:FlightSelection','Select last-post-event or initial-all-swing explicitly.');
            assert(~strcmp(o.FlightSelection,'initial-all-swing')||isempty(o.ExpectedEntryGuardID), ...
                'FlightGuardFamily:InitialEntryGuard','An initial-section flight has no physical entry guard ID.');
            validateattributes(o.ResidualScale,{'double'},{'real','finite','positive','vector','numel',n});
            obj.Family=family;obj.Map=family.Map;obj.PhysicalParameter=family.PhysicalParameter;
            obj.ClosureTolerance=family.ClosureTolerance;obj.LegIndex=leg;obj.CriticalTimeWindow=timeWindow(:);
            obj.ExpectedEntryGuardID=o.ExpectedEntryGuardID;obj.FlightSelection=o.FlightSelection;
            obj.Integration=o.Integration;obj.ResidualScale=o.ResidualScale(:);
        end

        function x=fullState(obj,w,varargin)
            obj.checkDimension(w);x=obj.Family.fullState(w(1:end-2));
        end

        function r=evaluate(obj,w,p,q)
            [r,~]=obj.evaluateWithInfo(w,p,q);
        end

        function [r,info]=evaluateWithInfo(obj,w,p,q,evaluationOptions)
            if nargin<5,evaluationOptions=struct();end
            w=w(:);p=p(:);
            obj.checkDimension(w);obj.checkParameter(p);
            context=obj.Map.RunContext;
            assert(isa(context,'NumericalRunContext_v3'),'FlightGuardFamily:Context','The map must inherit the existing invocation context.');context.check();
            time=w(end);energy=w(end-1);target=p(11);
            if strcmp(obj.FlightSelection,'initial-all-swing')
                assert((isnumeric(q)||islogical(q))&&isvector(q)&&numel(q)==4&&all(q(:)==0), ...
                    'FlightGuardFamily:InitialMode','The initial-flight chart requires an all-swing initial mode.');
            end
            assert(time>obj.CriticalTimeWindow(1)&&time<obj.CriticalTimeWindow(2), ...
                'FlightGuardFamily:TimeChart','Critical time left the declared stationary-point chart.');
            [base,info]=obj.Family.evaluateWithInfo(w(1:end-2),[p(1:10);energy],q,evaluationOptions);
            mapInfo=info.map_info;[entry,exitTime]=obj.lastFlight(mapInfo);
            absoluteTime=mapInfo.initial_time+time;
            assert(absoluteTime>entry.time&&absoluteTime<exitTime, ...
                'FlightGuardFamily:FlightChart','The critical point must lie strictly inside the selected all-swing interval.');
            if ~isempty(obj.ExpectedEntryGuardID)
                assert(entry.guard_id==obj.ExpectedEntryGuardID,'FlightGuardFamily:EntryChart','The selected flight-entry event identity changed.');
            end
            settings=obj.Integration;rhsCalls=0;
            odeOptions=odeset('RelTol',settings.RelTol,'AbsTol',settings.AbsTol,'MaxStep',settings.MaxStep, ...
                'OutputFcn',@(t,y,flag)context.odeCheck(t,y,flag));
            sol=ode45(@flow,[entry.time absoluteTime],entry.state_after,odeOptions);
            x=sol.y(:,end);dx=obj.Map.System.flow(absoluteTime,x,false(4,1),p(1:10));
            guards=obj.Map.System.GuardFunctionsComponent;
            values=guards.legValues(x,p(1:10));rates=guards.legLieDerivatives(x,dx,p(1:10));
            constraint=[values(obj.LegIndex)-target;rates(obj.LegIndex)];physical=[base(:);constraint];
            r=physical./obj.ResidualScale;
            assert(all(isfinite(r)),'FlightGuardFamily:Finite','Every square-system row must be finite.');
            info.physical_residual=physical;info.scaled_residual=r;info.residual_scale=obj.ResidualScale;
            info.requested_energy=energy;info.augmented_energy=energy;
            info.energy_is_free=true;info.energy_parameter_index=[];
            info.constraint_residual=norm(constraint,inf);info.constraint_residual_vector=constraint;
            info.family_parameter_name='interior_swing_guard_clearance';info.family_parameter_value=target;
            info.family_parameter_index=11;info.family_parameter_is_physical=false;
            info.critical_leg_index=obj.LegIndex;info.critical_time_from_section=time;
            info.critical_time_window=obj.CriticalTimeWindow;info.selected_flight_entry=entry;
            info.selected_flight_exit_time=exitTime;info.critical_state=x;
            info.selected_flight_selection=obj.FlightSelection;
            info.selected_flight_entry_is_physical_event=strcmp(obj.FlightSelection,'last-post-event');
            info.critical_guard_values=values;info.critical_guard_derivatives=rates;
            info.constraint_integration=settings;info.constraint_ODE_calls=1;info.constraint_ODE_rhs_calls=rhsCalls;
            info.constraint_context_identity=context.Identity;
            info.stationary_point_local_type_unchecked=true;
            info.stationary_point_is_global_minimum_claimed=false;
            info.zero_clearance_is_diagnostic_only=target==0;
            context.check();
            function dx=flow(t,state)
                context.check();rhsCalls=rhsCalls+1;dx=obj.Map.System.flow(t,state,false(4,1),p(1:10));
            end
        end

        function orbit=createOrbit(obj,w,p,q,info)
            w=w(:);p=p(:);
            obj.checkDimension(w);obj.checkParameter(p);
            assert(p(11)>0,'FlightGuardFamily:DiagnosticBoundary', ...
                'A zero-clearance root is an unadmitted diagnostic boundary candidate, not a periodic admission.');
            if nargin<5,[~,info]=obj.evaluateWithInfo(w,p,q);end
            orbit=obj.Family.createOrbit(w(1:end-2),[p(1:10);w(end-1)],q,info);
        end

        function [modes,details]=modeCandidates(obj,varargin)
            [modes,details]=obj.Family.modeCandidates(varargin{:});
        end
    end
    methods (Access=private)
        function checkDimension(obj,w)
            validateattributes(w,{'double'},{'real','finite','vector','numel',numel(obj.Family.CoordinateIndices)+2});
        end
        function checkParameter(obj,p)
            assert(isa(p,'double')&&isreal(p)&&numel(p)==11&&all(isfinite(p(:)))&& ...
                isequal(p(1:10),obj.PhysicalParameter)&&p(11)>=0, ...
                'FlightGuardFamily:Parameter','Use fixed physical p10 plus a finite nonnegative clearance target.');
        end
        function [entry,exitTime]=lastFlight(obj,info)
            history=info.event_history;history=history(~[history.is_stop]);
            if strcmp(obj.FlightSelection,'initial-all-swing')
                assert(isfield(info,'initial_mode')&&numel(info.initial_mode)==4&&all(info.initial_mode(:)==0), ...
                    'FlightGuardFamily:InitialMode','The native returned execution must start all-swing.');
                first=find(arrayfun(@(e)all(~e.mode_before)&&any(e.mode_after),history),1,'first');
                assert(~isempty(first),'FlightGuardFamily:NoInitialFlightExit', ...
                    'The native execution has no first touchdown bounding its initial flight.');
                exitTime=history(first).time;
                assert(isfinite(exitTime)&&exitTime>info.initial_time&&exitTime<=info.return_time, ...
                    'FlightGuardFamily:NoPositiveInitialFlight','The native initial flight must have positive duration.');
                entry=struct('time',info.initial_time,'state_after',info.initial_state(:), ...
                    'mode_after',info.initial_mode(:),'guard_id',[], ...
                    'entry_kind','initial-section','physical_event_entry',false);
                return
            end
            entries=find(arrayfun(@(e)all(~e.mode_after),history));
            assert(~isempty(entries),'FlightGuardFamily:NoFlight','The return has no post-event all-swing entry.');
            found=false;entry=struct();exitTime=NaN;
            for k=reshape(entries(end:-1:1),1,[])
                candidate=history(k);finish=info.return_time;
                for j=k+1:numel(history)
                    if any(history(j).mode_after),finish=history(j).time;break;end
                end
                if finish>candidate.time,entry=candidate;exitTime=finish;found=true;break;end
            end
            assert(found,'FlightGuardFamily:NoPositiveFlight','There is no positive-duration all-swing interval after a physical entry.');
        end
    end
end
